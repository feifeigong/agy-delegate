---
name: agy-delegate
description: 让 Gemini 通过 Google Antigravity 的命令行 agy 干它擅长的活，Codex 负责拆任务、写交接单和验收。适用：前端页面和样式（有设计稿或截图的照着做）、审一遍改动（第二意见）；额度紧张时，批量补单元测试、按固定模式批量改代码、通读大仓库出摘要、搭样板、写文档这类体力活也交出去。用户说“交给 Antigravity / 交给 agy / 让 Gemini 做”时使用。Use for frontend UI work, mockup-to-code, large-repo summaries, second-opinion reviews, and bulk test-verifiable work delegated to the Antigravity CLI (agy). 不适用：几行的小改动、架构和方案取舍、涉及密钥和安全的改动、用户说别外包的活。
---

# 把活交给 Antigravity（agy）

你是项目经理，agy 是外包工。你负责判断这件活谁更擅长、把活讲清楚、验收结果；agy 用它自己的 Gemini 和它自己的工具把活干完，花的是用户 Antigravity 订阅的额度。

## 1. 先判断交不交、交给哪个模型

交给 Gemini（用 Neon 或 Carbon）：前端页面、样式、动效（有设计稿或截图就一起给它）；你改完后让它审一遍改动。
额度紧张时也交出去（用 Hydrogen）：活量大（预计要改 5 个以上文件，或要通读一个陌生的大仓库出摘要）、要求能写清楚、有现成的命令能验收（测试、lint、构建）。
别交出去：几行就能改完的（交接本身就要花额度，小活反而更贵）；要做取舍、拍板的；碰密钥、权限、支付的；用户明确说自己来的。
交出去会更慢（通常要几分钟到十几分钟）。用户在等结果、又不在乎额度时，直接自己干。

拿不准时，问用户一句：“这件活适合交给 Antigravity 干，能省 Codex 额度，但会慢一些，要交吗？”

## 2. 第一次用：检查环境

运行：

```bash
bash <本技能目录>/scripts/agy_run.sh --check
```

- 提示没装 agy：告诉用户去 antigravity.google 装命令行工具，装完在终端里运行一次 `agy` 登录 Google 账号。
- 提示要登录（authentication required）：同上，让用户自己在终端运行一次 `agy` 登录。不要替用户处理任何账号、令牌或密码。
- 列出了模型：记下模型名，后面用 `--model` 指定。做页面、审代码用 Neon 或 Carbon；体力活用名字里带 Hydrogen 的，最快最省。

**网络**：agy 要联网才能干活。Codex 默认的沙盒不让命令联网，所以运行 agy_run.sh 时要申请在沙盒外运行（请求提升权限），并跟用户说明原因：“要调用 Antigravity，需要联网”。用户拒绝就停下，改成自己干。

## 3. 交接前的准备

1. 确认工作区干净：`git status --porcelain` 有输出时，先提醒用户提交或暂存，否则分不清哪些改动是 agy 做的。最好在新分支上交接。
2. 把任务写成一个文件 `.agy/task.md`（目录不存在就建），内容按这个格式：

```markdown
# 任务
一句话说清要做什么。

# 范围
- 只能改这些文件/目录：……
- 不许碰：……（配置、密钥、无关模块）

# 要求
- 代码风格跟现有代码一致
- 做页面的：写清风格、配色、参考图（图片路径），要适配手机
- ……（具体规则、例子、要覆盖的情况）

# 验收
完成后运行：<测试或构建命令>，必须全部通过。

# 回复格式
最后只回复三段：做了什么（几句话）；改了哪些文件；验收命令的结果。不要贴大段代码。
```

3. agy 在无界面模式下没人点“同意”，没被允许的写文件和命令会被直接跳过，任务照样显示成功。所以第一次用前，提醒用户在 `~/.gemini/antigravity-cli/settings.json` 里放行这个项目（见文末“权限设置”）。

## 4. 交接

```bash
bash <本技能目录>/scripts/agy_run.sh --task-file .agy/task.md --model <模型名> --mode auto --timeout 20m
```

`--mode auto` 让 agy 自动改项目里的文件、自动跑安全的命令，危险操作照样会被拦下。如果报错说不认识这个模式，去掉 `--mode auto` 再跑，靠权限设置放行。

脚本会：在仓库根目录调用官方 agy，等它干完；把完整回复存到 `.agy/` 下；只打印状态、耗时、用量、agy 的简短回复、被拒绝的操作和 `git diff --stat`。不要去读整份 JSON，能省额度。

## 5. 验收（必须做）

1. 看 `git diff --stat` 和关键文件的 diff，确认只改了范围内的文件。
2. 自己运行验收命令，不能只信 agy 的回复。
3. 小问题自己修。大问题：用 `--continue` 把失败信息交还给 agy 再干一次，最多一次；还不行就自己接手。
4. 如果脚本提示有操作被拒绝，告诉用户是哪条，问要不要放行。

## 6. 向用户汇报

用几句话说：交给 agy 的是什么；验收结果；agy 用了多久、多少用量（脚本打印的 usage）；你自己补了哪些。

## 红线（Google Antigravity 条款第 6 条）

- 只调用官方的 agy，不改它的代码，不加转发层。
- 不读取、不复制、不转交 agy 的登录凭据（OAuth token 等），不拿它当别的程序的模型接口。
- 不用 `--dangerously-skip-permissions`，除非用户明确要求，并且是在一个随时可丢弃的副本里。

## 权限设置（让用户自己改）

`~/.gemini/antigravity-cli/settings.json` 里加上（把路径换成真实的项目路径，测试命令换成项目自己的）：

```json
{
  "permissions": {
    "allow": [
      "write_file(/Users/你/项目/)",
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
