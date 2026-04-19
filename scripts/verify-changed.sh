#!/usr/bin/env bash
# ============================================================================
# 差分ベース高速検証スクリプト (Next.js 単一リポ版)
# ----------------------------------------------------------------------------
# 役割: 変更ファイルに対してだけ biome / tsc / vitest / escape-fix を実行し、
#       全体フルチェック (make check-all) より数倍速く検証する。
#
# 使い方:
#   ./scripts/verify-changed.sh --uncommitted     (既定: 未コミット + 未追跡)
#   ./scripts/verify-changed.sh --branch          (現ブランチ vs main)
#   ./scripts/verify-changed.sh --verbose         (詳細ログ)
#
# 終了コード:
#   0: 全チェック成功、または "No changes detected"
#   1: いずれかのチェックが失敗
#   2: 引数エラーまたは前提不足 (main が無い等)
# ============================================================================
set -uo pipefail

MODE="uncommitted"
VERBOSE=0

while [ $# -gt 0 ]; do
  case "$1" in
    --uncommitted) MODE="uncommitted"; shift ;;
    --branch)      MODE="branch"; shift ;;
    --verbose|-v)  VERBOSE=1; shift ;;
    --help|-h)
      sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      echo "Unknown arg: $1" >&2
      exit 2
      ;;
  esac
done

log()  { [ "$VERBOSE" -eq 1 ] && echo "[verify] $*" >&2; return 0; }
info() { echo "$*"; }
err()  { echo "$*" >&2; }

# -- 変更ファイル一覧を取得 --
if [ "$MODE" = "uncommitted" ]; then
  # 未コミット (staged + unstaged) + 未追跡
  changed=$(git diff --name-only HEAD 2>/dev/null; git ls-files --others --exclude-standard 2>/dev/null)
elif [ "$MODE" = "branch" ]; then
  # main とのマージベースからの差分
  if ! git rev-parse --verify main >/dev/null 2>&1; then
    err "main branch not found. Run `git fetch origin main:main`."
    exit 2
  fi
  base=$(git merge-base HEAD main)
  changed=$(git diff --name-only "$base" HEAD 2>/dev/null; git diff --name-only 2>/dev/null; git ls-files --others --exclude-standard 2>/dev/null)
fi

# 重複を除き、存在するファイルのみに絞る
changed=$(echo "$changed" | sort -u | while IFS= read -r f; do [ -n "$f" ] && [ -e "$f" ] && echo "$f"; done)

if [ -z "$changed" ]; then
  info "No changes detected."
  exit 0
fi

log "Changed files:"
echo "$changed" | while read -r f; do log "  $f"; done

# -- 変更ファイルを分類 --
ts_files=$(echo "$changed" | grep -E '\.(ts|tsx|js|jsx|mjs|cjs)$' || true)
test_files=$(echo "$ts_files" | grep -E '\.(test|spec)\.(ts|tsx)$' || true)
biome_files=$(echo "$changed" | grep -E '\.(ts|tsx|js|jsx|json|jsonc)$' || true)

info "📋 Changed: $(echo "$changed" | wc -l | tr -d ' ') file(s), TypeScript: $(echo "$ts_files" | grep -c . || true), Tests: $(echo "$test_files" | grep -c . || true)"

exit_code=0

# -- 1) biome (lint + format) --
if [ -n "$biome_files" ]; then
  info ""
  info "🔍 biome check"
  # xargs で引数に渡す。biome check --write で整形も同時にやる。
  if ! echo "$biome_files" | xargs pnpm exec biome check --write; then
    err "❌ biome failed."
    exit_code=1
  else
    info "✅ biome OK"
  fi
fi

# -- 2) tsc (型チェック、差分ではなく全体を --noEmit でチェック。高速) --
if [ -n "$ts_files" ]; then
  info ""
  info "🔍 tsc --noEmit"
  if ! pnpm exec tsc --noEmit; then
    err "❌ tsc failed."
    exit_code=1
  else
    info "✅ tsc OK"
  fi
fi

# -- 3) vitest (関連テストのみ) --
if [ -n "$ts_files" ]; then
  info ""
  info "🧪 vitest related --run"
  # "related" で変更ファイルに関連するテストだけを走らせる。
  # 変更がテストファイル自身の場合も、該当テストが実行される。
  if ! echo "$ts_files" | xargs pnpm exec vitest related --run; then
    err "❌ vitest failed."
    exit_code=1
  else
    info "✅ vitest OK"
  fi
fi

# -- 4) escape-fix 検知 --
info ""
info "🔍 escape-fix check"
if ! ./scripts/check-escape-fixes.sh $changed; then
  err "❌ escape-fix detected. See output above. Do NOT take shortcuts — fix properly."
  exit_code=1
else
  info "✅ escape-fix OK"
fi

info ""
if [ "$exit_code" -eq 0 ]; then
  info "✅ All checks passed."
else
  info "❌ Some checks failed. See output above."
fi

exit "$exit_code"
