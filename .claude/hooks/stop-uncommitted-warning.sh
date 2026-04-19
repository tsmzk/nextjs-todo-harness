#!/usr/bin/env bash
# ============================================================================
# Stop フック
# ----------------------------------------------------------------------------
# 役割: Claude のターンが終わる時に未コミット差分が残っていれば警告する。
#       「作業しっぱなしで会話を閉じる」を防ぐリマインダー。
#
# トリガ: Claude が応答を終えるタイミング (`/clear` `/compact` 含む)
# 入力:   stdin から JSON (本フックでは未使用)
# 出力:   未コミットがある時のみ systemMessage を返す。なければ無出力。
# 終了:   常に 0
#
# 注意: ここでは止めない (continue:false にしない)。単なる警告にとどめる。
#       理由: 作業中の中間状態で commit を強制すると逆に履歴が汚れるため。
# ============================================================================
set -euo pipefail

status_count=$(git status --porcelain 2>/dev/null | wc -l | tr -d ' ')

if [ "$status_count" != "0" ]; then
  jq -n --arg count "$status_count" '{
    systemMessage: "\($count) uncommitted file(s) remain. Consider running `make verify` and committing before ending the session."
  }'
fi

exit 0
