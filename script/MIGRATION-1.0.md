# MoonBit 1.0 迁移记录

- 日期：2026-12-11
- 分支：`migrate/moonbit-1.0`（基线 `master@bd002b7`）
- 工具链：moon 0.1.20261207 / moonc v1.0.0-rc2 / moonrun 0.1.20261207

## 结论

迁移完成：静态检查 0 error、0 编号告警；164 个测试在 js 与 wasm-gc 两个后端全部通过；js / wasm / wasm-gc 三后端 release 构建成功；对外导出符号集合与迁移前一致。

## 方法

1. 分支隔离 —— 新开 `migrate/moonbit-1.0`，master 保持可回退。
2. `moon fix --diff` 预览 —— 先看编译器准备改什么，确认没有结构性改动。
3. `moon fix` 应用 —— 只应用「自带补丁」的诊断（93 处 / 24 文件）。
4. `moon fmt` —— 迁移语法形态（如 `derive(...)` → `#derive(...)`）。
5. 手工收尾 —— `moon fix` 只提示不给补丁的项：`Array::new()`、空 Map 字面量、包清单。
6. 验证 —— `moon check` / `moon test`（js、wasm-gc）/ 三后端 release 构建 / 导出符号对比。

## 具体变更

| 类别 | 变更 | 数量 |
| --- | --- | --- |
| 废弃 API | `Array::new()` → `Array(capacity=0)` | 103 |
| 废弃 API | `StringBuilder::new()` → `StringBuilder::StringBuilder()` | 48 |
| 废弃 API | `BytesView::view(...)` → `exact_view(...)` | 43 |
| 歧义字面量 | `let m : Map[..] = {}` → `Map([])` | 2 |
| 包清单 | `core` 声明 `pkgtype(kind: "foreign_library")`，删除 2 个未使用导入 | 2 |

此外包含 `moon fmt` 触发的格式化重排、`Int` → `Int32` 的显示名统一，以及 `.mbti` 接口文件按新编译器重新生成。

## 验证结果

| 项目 | 结果 |
| --- | --- |
| `moon check` | 0 error，0 编号告警 |
| `moon test`（js） | 164/164 通过，2.9s |
| `moon test`（wasm-gc） | 164/164 通过 |
| `moon build --release`（js / wasm / wasm-gc） | 全部成功 |
| core js 导出符号 | 声明 58 个，缺 5 个 `bench_*`；master 基线同样缺失，属既有问题 |
| worker js 导出符号 | 12/12 全部存在 |
| wasm 产物体积 | 218,763 B → 218,709 B（-0.02%） |
| wasm-gc 产物体积 | 149,328 B → 149,172 B（-0.1%），导出符号 4/4 一致 |

## 已知差异与遗留

1. ~~wasm-gc 产物体积 +6.2%~~ —— **已更正，属测量口径错误**。此前按「release 目录下最大的 `.wasm`」取产物，误把 `test/confidential` 的 `confidential.wasm`（158,599 B）当成 `core.wasm`。严格对比（同一个 `core.wasm`，只切换 `pkgtype` 声明）：两种写法均为 149,172 B，字节数完全一致；导出表也完全相同（4 个符号）。结论：`pkgtype(kind: "foreign_library")` 对产物体积零影响，无需为体积放弃该声明。
   对比方法：`moon build --release --target wasm-gc --target-dir <独立目录>` 各构建一次，只比较 `.../build/core/core.wasm`，并用 `_build/migration-logs/wasm-exports.mjs` 解析导出段核对符号。
2. **`link.*.exports` 已废弃**，官方建议改用源码中的 `#export_name` 属性。本项目共 70 项导出，需逐个在函数上标注并用产物核对，建议单独一轮完成。
3. **`test/confidential` 是 main 包却放了 `_test.mbt`**，未来版本不再为其生成黑盒测试；该目录已在 `.gitignore` 中，属本地测试夹具。
4. 仓库缺 `.gitattributes`，`core.autocrlf=true` 导致每次构建刷 LF/CRLF 警告，建议加 `* text=auto eol=lf`。

## 复现命令

```powershell
git switch migrate/moonbit-1.0
moon fix --diff --target js   # 只看不改
moon fix --target js
moon fmt
moon check
moon test
moon build --release --target js
moon build --release --target wasm
moon build --release --target wasm-gc
```

过程日志：`_build/migration-logs/`
