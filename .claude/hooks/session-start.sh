#!/usr/bin/env bash
# ============================================================================
# SessionStart フック
# ----------------------------------------------------------------------------
# 役割: Claude Code セッション開始時に現在の git 状態を Claude に通知する。
#       保護ブランチ (main/master/release) にいる場合は警告を出し、
#       Edit/Write が deny されることを Claude 自身に意識させる。
#
# トリガ: Claude Code 起動時、または `/clear` `/resume` `/compact` の後
# 入力:   stdin から JSON (本フックでは未使用)
# 出力:   JSON (systemMessage と hookSpecificOutput.additionalContext)
# 終了:   常に 0 (失敗しても起動を妨げない)
# ============================================================================
set -euo pipefail

branch=$(git symbolic-ref --short HEAD 2>/dev/null || echo "(detached)")
status_count=$(git status --porcelain 2>/dev/null | wc -l | tr -d ' ')

is_protected=0
case "$branch" in
  main|master|release) is_protected=1 ;;
esac

if [ "$is_protected" -eq 1 ]; then
  msg="WARNING: On protected branch '${branch}'. Edit/Write will be denied. Uncommitted: ${status_count} file(s)."
else
  msg="git: branch=${branch}, uncommitted=${status_count} file(s)."
fi

jq -n --arg msg "$msg" '{
  systemMessage: $msg,
  hookSpecificOutput: {
    hookEventName: "SessionStart",
    additionalContext: $msg
  }
}'
