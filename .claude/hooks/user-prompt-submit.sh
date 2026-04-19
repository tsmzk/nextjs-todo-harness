#!/usr/bin/env bash
# ============================================================================
# UserPromptSubmit フック
# ----------------------------------------------------------------------------
# 役割: ユーザーがプロンプトを送信するたびに、現在の git 状態を Claude の
#       コンテキストに注入する。これにより Claude が常にブランチ名と
#       未コミット数を把握した上で応答できる。
#
# トリガ: ユーザーがプロンプト送信した直後 (毎ターン)
# 入力:   stdin から JSON (本フックでは未使用)
# 出力:   JSON (hookSpecificOutput.additionalContext のみ)
# 終了:   常に 0
#
# 注意: ここで重い処理を入れると毎ターン遅延が発生するので git コマンド
#       2 本だけに限定している。timeout は settings.json で 5 秒に設定。
# ============================================================================
set -euo pipefail

branch=$(git symbolic-ref --short HEAD 2>/dev/null || echo "(detached)")
status_count=$(git status --porcelain 2>/dev/null | wc -l | tr -d ' ')

jq -n --arg branch "$branch" --arg count "$status_count" '{
  hookSpecificOutput: {
    hookEventName: "UserPromptSubmit",
    additionalContext: "git: branch=\($branch), uncommitted=\($count) file(s)"
  }
}'
