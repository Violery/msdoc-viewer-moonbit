# 维护脚本

放不进 `core/`、`demo/`、`test/`、`worker/` 的一次性/辅助工具，统一收在这里，避免散落在根目录（根目录受 pre-commit 白名单限制）。

## repair-mojibake.mjs

修复被有损编码破坏的文本文件。这类损坏的典型特征是文件里出现 `U+FFFD`（显示为 `�`），通常由“UTF-8 → 某本地编码 → UTF-8”的往返转换造成，emoji、箭头、制表符最容易丢失。

做法是拿一份干净的历史版本做参照，按字符级 LCS 对齐，只替换含 `�` 的片段，其余内容保持原样——所以参照版本之后产生的真实内容更新不会被回退。

```bash
# 1. 导出干净版本作为参照
git show 0afa349:README.md > clean.md

# 2. 先预览（不写文件）
node script/tools/repair-mojibake.mjs README.md clean.md

# 3. 确认后写回
node script/tools/repair-mojibake.mjs README.md clean.md --apply
```

匹配不到参照行的会跳过并逐行打印，需要手工处理。写回时保留原文件的行尾风格与 BOM 状态。

已用该脚本修复 `README.md` 的 68 个损坏字符（2026-12-11，见提交 `32ca728`）。
