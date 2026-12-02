#!/usr/bin/env bash
# agy_run.sh —— 供 Codex 技能 agy-delegate 调用：把任务交给官方 Antigravity CLI（agy）跑完，
# 只把精简结果打印出来，完整回复存进 .agy/ 目录。
#
# 用法：
#   agy_run.sh --check
#   agy_run.sh --task-file .agy/task.md [--model 模型名] [--timeout 20m] [--mode auto] [--continue]
#
# 只调用官方 agy 本身，不修改它、不读取它的登录凭据。

set -uo pipefail

TASK_FILE=""
MODEL=""
TIMEOUT="20m"
MODE="${AGY_MODE:-}"
CONTINUE=0
CHECK=0

while [ $# -gt 0 ]; do
  case "$1" in
    --check) CHECK=1; shift ;;
    --task-file) TASK_FILE="${2:-}"; shift 2 ;;
    --model) MODEL="${2:-}"; shift 2 ;;
    --timeout) TIMEOUT="${2:-20m}"; shift 2 ;;
    --mode) MODE="${2:-}"; shift 2 ;;
    --continue) CONTINUE=1; shift ;;
    -h|--help) sed -n '2,10p' "$0"; exit 0 ;;
    *) echo "未知参数：$1" >&2; exit 64 ;;
  esac
done

if ! command -v agy >/dev/null 2>&1; then
  echo "AGY_MISSING：没找到 agy 命令。请让用户安装 Antigravity 命令行工具，装好后在终端运行一次 agy 登录。"
  exit 10
fi

# 解析 JSON 用 python3，没有就退回原样输出
have_py=0; command -v python3 >/dev/null 2>&1 && have_py=1

if [ "$CHECK" = 1 ]; then
  echo "agy 版本：$(agy --version 2>&1 | head -n 1)"
  out="$(agy models 2>&1)"; code=$?
  if echo "$out" | grep -qi "authentication required\|not logged in\|sign in"; then
    echo "AGY_AUTH：agy 还没登录。请让用户在终端里自己运行一次 agy 完成登录。"
    exit 11
  fi
  if [ $code -ne 0 ]; then
    echo "AGY_CHECK_FAILED（退出码 $code）："; echo "$out" | head -n 20
    echo "如果像是连不上网，需要在 Codex 里申请沙盒外运行这条命令。"
    exit 12
  fi
  echo "可用模型："; echo "$out" | head -n 40
  exit 0
fi

if [ -z "$TASK_FILE" ] || [ ! -f "$TASK_FILE" ]; then
  echo "缺少任务文件：用 --task-file 指定，比如 .agy/task.md" >&2
  exit 64
fi

ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
TASK_ABS="$(cd "$(dirname "$TASK_FILE")" && pwd)/$(basename "$TASK_FILE")"
cd "$ROOT" || exit 1
mkdir -p .agy
STAMP="$(date +%Y%m%d-%H%M%S)"
OUT=".agy/result-$STAMP.json"
ERR=".agy/stderr-$STAMP.log"

PROMPT="$(cat "$TASK_ABS")"

args=(--output-format json --print-timeout "$TIMEOUT")
[ -n "$MODEL" ] && args+=(--model "$MODEL")
[ -n "$MODE" ] && args+=(--mode "$MODE")
[ "$CONTINUE" = 1 ] && args+=(--continue)

echo "交给 agy：$(head -n 3 "$TASK_ABS" | tr '\n' ' ' | cut -c1-120)"
echo "目录：$ROOT  模型：${MODEL:-默认}  上限：$TIMEOUT"
START=$(date +%s)
# -p 放最后；不给 agy 留标准输入，免得它卡住等输入
agy "${args[@]}" -p "$PROMPT" < /dev/null > "$OUT" 2> "$ERR"
CODE=$?
END=$(date +%s)
echo "退出码：$CODE  实际用时：$((END-START)) 秒"

if [ "$have_py" = 1 ] && [ -s "$OUT" ]; then
  python3 - "$OUT" <<'PY'
import json, sys
p = sys.argv[1]
raw = open(p, encoding="utf-8", errors="replace").read().strip()
try:
    d = json.loads(raw)
except Exception:
    # 有的版本会多打几行，取最后一个完整的 JSON 对象
    d = None
    for line in reversed(raw.splitlines()):
        line = line.strip()
        if line.startswith("{"):
            try:
                d = json.loads(line); break
            except Exception:
                pass
if not isinstance(d, dict):
    print("（回复不是 JSON，原文前 1500 字：）")
    print(raw[:1500]); sys.exit(0)
print("状态：", d.get("status"), " 轮数：", d.get("num_turns"), " agy 记录的耗时（秒）：", d.get("duration_seconds"))
if d.get("usage") is not None:
    print("用量：", json.dumps(d.get("usage"), ensure_ascii=False))
if d.get("error"):
    print("错误：", d.get("error"))
resp = (d.get("response") or "").strip()
print("—— agy 的回复（最多 2000 字，完整内容见", p, "）——")
print(resp[:2000] + ("……" if len(resp) > 2000 else ""))
PY
else
  echo "—— agy 的输出（前 1500 字）——"; head -c 1500 "$OUT"; echo
fi

if [ -s "$ERR" ]; then
  denied="$(grep -iE "denied|not allowed|approval|permission" "$ERR" | head -n 10)"
  if [ -n "$denied" ]; then
    echo "—— 被拒绝或需要批准的操作（没有执行）——"; echo "$denied"
    echo "如需放行，让用户在 ~/.gemini/antigravity-cli/settings.json 的 permissions.allow 里加规则。"
  fi
  if grep -qi "authentication required" "$ERR"; then
    echo "AGY_AUTH：agy 没登录，让用户在终端运行一次 agy。"
  fi
fi

echo "—— 改动概览 ——"
git diff --stat 2>/dev/null | tail -n 25
git status --porcelain 2>/dev/null | grep '^??' | grep -v '^?? .agy/' | head -n 15 | sed 's/^?? /新文件：/'

exit $CODE
