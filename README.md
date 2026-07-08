# claude-statusline

一个 Claude Code 的自定义状态栏（statusline）脚本，模仿 oh-my-zsh 的 "agnoster" powerline 风格，
在终端底部用彩色分段显示：

```
[user@host]  ~/path  ⎇ branch ✔  Ctx 45%  1.2k tok  $1.23  5h 32% 7d 58%
```

## 显示内容（按顺序）

| 分段 | 内容 | 显示条件 |
|---|---|---|
| host | `user@hostname` | 仅在 SSH 连接时显示 |
| path | 当前工作目录（`$HOME` 会缩写为 `~`） | 始终显示 |
| git | 当前分支 + 状态（✔ 干净 / ✗ 有改动） | 仅在 git 仓库内显示 |
| Ctx | 当前上下文窗口占用百分比 | 数据存在时 |
| tok | 当前上下文中的 input+output token 数（超过 1000 显示为 `1.2k`） | token 数 > 0 时 |
| cost | 当前 session 花费（美元） | 数据存在时 |
| rate limits | `5h` 会话用量 % / `7d` 周用量 % | 仅订阅账户、且首次收到 API 响应后才有该字段 |

## 依赖

- `bash`
- `jq`（用于解析 Claude Code 传入的 JSON）
- `git`（可选，用于 git 分段；非 git 目录下会自动跳过）

## 安装（在新终端 / 新机器上复用）

```bash
git clone https://github.com/muou55555/claude-statusline.git ~/workspace/projects/claude-statusline
cd ~/workspace/projects/claude-statusline
./install.sh
```

`install.sh` 会做两件事：

1. 把 `statusline-command.sh` 拷贝到 `~/.claude/statusline-command.sh` 并加上可执行权限。
2. 用 `jq` 把以下配置合并进 `~/.claude/settings.json`（不会覆盖你已有的其他配置）：

```json
{
  "statusLine": {
    "type": "command",
    "command": "bash ~/.claude/statusline-command.sh"
  }
}
```

安装完成后重启 Claude Code（或开启新 session）即可看到新状态栏。

## 更新脚本

改完 `statusline-command.sh` 后，重新执行 `./install.sh` 即可同步到 `~/.claude/`。

## 自定义

- 想改配色 / 分段顺序：直接编辑 `statusline-command.sh` 里的 `segments+=(...)` 部分，
  每个 segment 格式为 `"背景色|前景色|文本"`（256 色 ANSI 编号）。
- 想去掉某个分段：删掉对应的 `if` 块即可。
