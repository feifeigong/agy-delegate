# agy-delegate：在 Codex 里把活交给 Antigravity（Gemini）

一个 Codex 技能。Codex 负责拆任务、写交接单和验收，把适合 Gemini 的活通过 Google Antigravity 的命令行 `agy` 交出去：

- 前端页面、样式、动效（有设计稿或截图可以一起给）
- 改完的代码让 Gemini 再审一遍
- 额度紧张时：批量补单元测试、按固定模式批量改代码、通读大仓库出摘要

Google 在 2026 年 12 月 1 日更新了 Antigravity 条款，允许在 Codex、Claude Code 等工具里调用官方的 agy。

## 需要

- Codex（桌面端、CLI 或 IDE 插件）
- Antigravity 命令行 `agy`，已登录（Google AI Pro / Ultra 等订阅）
- macOS 或 Linux。Windows 建议在 WSL 里用，原生 Windows 下 `agy -p` 可能卡住

## 安装

```bash
mkdir -p ~/.codex/skills
cp -R agy-delegate ~/.codex/skills/
```

重启 Codex，输入 `/skills`，看到 `agy-delegate` 就装好了。

第一次用之前：

1. 在终端运行一次 `agy` 登录，再运行 `agy models` 看看能用哪些模型。
2. 在 `~/.gemini/antigravity-cli/settings.json` 里放行要干活的项目。agy 在后台运行时没人点批准，没放行的改动会被直接跳过，任务照样显示成功：

```json
{
  "permissions": {
    "allow": [
      "write_file(/path/to/your/project/)",
      "command(npm test)",
      "command(git status)",
      "command(git diff)"
    ],
    "deny": [
      "command(rm -rf)",
      "command(sudo)",
      "command(git push)",
      "write_file(.git/)"
    ]
  }
}
```

3. 建议在项目的 `.gitignore` 里加一行 `.agy/`。

## 用法

直接跟 Codex 说，比如：

- “首页照这张设计稿重做，交给 Gemini”
- “给 utils 补单元测试，交给 Antigravity 干”

Codex 会写好交接单（`.agy/task.md`），调用 agy。agy 要联网，Codex 默认的沙盒不让命令联网，第一次会请你批准在沙盒外运行。跑完后，Codex 会看改动、自己跑一遍测试，再向你汇报。

模型建议：做页面、审代码用 Neon 或 Carbon；体力活用 Hydrogen。名字以 `agy models` 列出的为准。

## 文件

- `SKILL.md`：技能说明，Codex 读的就是它
- `scripts/agy_run.sh`：调用 agy 的脚本，检查环境、只打印精简结果、列出被拦下的操作和改动概览

## 红线

- 只调用官方的 agy，不改它，不套转发层
- 不读取、不转交 agy 的登录凭据
- 不用 `--dangerously-skip-permissions`
- 交给 agy 的代码会发到 Google，公司代码先确认规定

本项目与 Google、OpenAI 无关。用之前请自己看一遍 Antigravity 和 OpenAI 的服务条款。
