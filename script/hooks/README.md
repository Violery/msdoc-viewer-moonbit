# Git hooks

本目录存放项目使用的 Git 钩子模板，钩子本身不随仓库生效，克隆后需手动安装一次。

## pre-commit：提交白名单

只允许以下路径进入提交，其余一律拒绝：

- 目录：`core/`、`demo/`、`test/`、`worker/`、`script/`、`.github/`
- 根文件：`.gitignore`、`.gitattributes`、`build.bat`、`LICENSE`、`package.json`、`moon.mod`、`moon.mod.json`、`NOTICE`、`README.md`、`serve.json`、`proposal.md`
- 目录内命中 `confidential|private|secret|sensitive|internal` 的文件同样被拒绝
- 删除操作（`D`）始终放行

目的是防止敏感文档、临时导出文件、构建产物被误提交到远端。

## 安装

Windows（PowerShell）：

```powershell
Copy-Item script/hooks/pre-commit .git/hooks/pre-commit -Force
```

macOS / Linux：

```bash
cp script/hooks/pre-commit .git/hooks/pre-commit && chmod +x .git/hooks/pre-commit
```

## 已知边界

- 钩子只在本机生效，`git clone` 不会带上 `.git/hooks`，需要重新安装。
- 只拦截 `git commit`，`git commit --no-verify` 可以绕过。
- 不检查已经进入历史的文件；若敏感文件已提交过，需要额外清理历史。
- 不拦截 `git push`。若要在推送环节再加一道检查，需要另配 `pre-push` 钩子。
