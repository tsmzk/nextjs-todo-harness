#!/usr/bin/env bash
# ============================================================================
# 逃げ修正 (escape-fix) 検知スクリプト
# ----------------------------------------------------------------------------
# 役割: AI が "verify を通すための逃げ" に走る典型パターンを検知して拒否する。
#       テストをスキップする、`as any` を使う、try-catch で握りつぶす、等。
#
# 使い方:
#   ./scripts/check-escape-fixes.sh <file1> <file2> ...
#   検査対象ファイルは引数で受け取る (verify-changed.sh から渡される)。
#
# 終了コード:
#   0: 何も検出されなかった
#   1: 1 つ以上のパターンを検出した (ブロッキング)
#
# 設計: パターンを足すときは PATTERNS 配列に追加する。
#       誤検知しがちなパターンはコメントで理由を明記する。
# ============================================================================
set -uo pipefail

if [ $# -eq 0 ]; then
  exit 0
fi

violations=0

# ---- ヘルパー: 該当行を grep して違反として報告する ------------------------
# $1: 対象ファイル, $2: 説明, $3以降: grep -E パターン
check_pattern() {
  local file="$1"; shift
  local desc="$1"; shift
  local pattern="$1"
  if grep -nE "$pattern" "$file" >/dev/null 2>&1; then
    echo "❌ [$file] $desc"
    grep -nE "$pattern" "$file" | sed 's/^/     /'
    violations=$((violations + 1))
  fi
}

for file in "$@"; do
  [ -f "$file" ] || continue

  # テストファイルか通常ソースかを判定
  is_test=0
  case "$file" in
    *.test.ts|*.test.tsx|*.spec.ts|tests/*) is_test=1 ;;
  esac

  # ---------------- テストファイル向けチェック ----------------
  if [ "$is_test" -eq 1 ]; then
    # skip / only / todo は禁止 (テストを通すために無効化する逃げ)
    check_pattern "$file" "it.skip / test.skip / describe.skip を使用している" \
      '(^|[^a-zA-Z0-9_])(it|test|describe)\.skip\b'
    check_pattern "$file" ".only を使用している (commit 禁止)" \
      '(^|[^a-zA-Z0-9_])(it|test|describe)\.only\b'
    check_pattern "$file" "it.todo / test.todo を使用している" \
      '(^|[^a-zA-Z0-9_])(it|test)\.todo\b'
    continue
  fi

  # ---------------- 通常ソース向けチェック ----------------

  # TypeScript / TSX だけを対象にする
  case "$file" in
    *.ts|*.tsx) ;;
    *) continue ;;
  esac

  # `as any` / `as unknown` は型を諦めたサイン。禁止。
  check_pattern "$file" "'as any' / 'as unknown' を使用している" \
    '\bas +(any|unknown)\b'

  # @ts-ignore / @ts-expect-error はコンパイラを黙らせる逃げ。禁止。
  check_pattern "$file" "@ts-ignore / @ts-expect-error を使用している" \
    '@ts-(ignore|expect-error)'

  # lib/ と app/**/actions.ts では try-catch を原則禁止。
  # エラーを握りつぶすのを避け、呼び出し側 (Server Component / Route Handler) に伝播させる方針。
  case "$file" in
    lib/*|app/*/actions.ts|app/*/*/actions.ts|app/*/*/*/actions.ts)
      check_pattern "$file" "lib/ または actions.ts で try-catch を使用している (エラーは呼び出し元に伝播させる)" \
        '^\s*try\s*\{'
      ;;
  esac

  # non-null assertion (`!`) も規約で禁止しているが Biome が検知するので重複は避ける。
  # ここでは Biome で検知できない複合ケースのみ扱う。
done

if [ "$violations" -gt 0 ]; then
  echo ""
  echo "Detected $violations escape-fix violation(s)."
  echo "See `.claude/skills/tdd/references/red-review-gate.md` for guidance on fixing properly."
  exit 1
fi

exit 0
