#!/usr/bin/env bash
# ============================================================================
# PreToolUse フック (Edit|Write|MultiEdit|NotebookEdit 用)
# ----------------------------------------------------------------------------
# 役割: 保護ブランチ (main/master/release) 上での編集系ツール呼び出しを
#       強制的に拒否する。Claude が誤って main で直接編集を始める事故を
#       機械的に防ぐ Phase 0 の中核。
#
# トリガ: Claude が Edit/Write/MultiEdit/NotebookEdit を呼ぶ直前
# 入力:   stdin から JSON (tool_name, tool_input.file_path 等)
# 出力:   保護ブランチなら deny JSON、それ以外は何も出力しない (= 通過)
# 終了:   常に 0 (deny の意思は出力 JSON で伝える)
#
# permissionDecision の意味:
#   - allow: 確認なしで実行
#   - deny:  ツール実行を拒否し Claude にエラーを返す
#   - ask:   ユーザーに都度確認する
#
# 設計判断: 編集対象ファイルのパスからブランチを判定する。
#           これにより worktree 内の編集でも正しいブランチを検出できる。
#           パス単位の制御は permissions.deny / ask に任せ、
#           本フックは「ブランチ」という横断的な状態を見る役割に集中する。
# ============================================================================
set -euo pipefail

# stdin から JSON を読み取り、編集対象ファイルのパスを取得する
input=$(cat)
file_path=$(echo "$input" | jq -r '.tool_input.file_path // empty' 2>/dev/null || echo "")

# 編集対象ファイルのディレクトリからブランチを判定する (worktree 対応)
# file_path が取れない場合はカレントディレクトリで判定する (フォールバック)
if [ -n "$file_path" ] && [ -d "$(dirname "$file_path")" ]; then
  branch=$(git -C "$(dirname "$file_path")" symbolic-ref --short HEAD 2>/dev/null || echo "")
else
  branch=$(git symbolic-ref --short HEAD 2>/dev/null || echo "")
fi

# 保護ブランチに該当する場合のみ deny を返す
case "$branch" in
  main|master|release)
    jq -n --arg branch "$branch" '{
      hookSpecificOutput: {
        hookEventName: "PreToolUse",
        permissionDecision: "deny",
        permissionDecisionReason: "Editing files on protected branch \"\($branch)\" is forbidden. Create a feature branch first (e.g. git checkout -b feature/<name>)."
      }
    }'
    exit 0
    ;;
esac

# 保護ブランチでない場合は何も出力せずに終了する
exit 0
