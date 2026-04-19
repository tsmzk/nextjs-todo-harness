# CLAUDE.md

Respond in **Japanese**. Use UTF-8.

Next.js 15 (App Router) TODO アプリ。このリポジトリは **AI 駆動開発ハーネス** の土台としても機能する。
実プロジェクトに持ち込む際は `.claude/HARNESS-PORTABLE.md` を参照すること。

## Commands

| Command | Purpose |
|---|---|
| `make verify` | 差分ベース高速チェック (biome + tsc + vitest + escape-fix)。変更のたびに実行する。 |
| `make verify-branch` | ブランチ単位の差分チェック。PR 前に実行する。 |
| `make check-all` | 全ファイルフルチェック(最遅)。 |
| `pnpm dev` | 開発サーバ起動 (:3000)。**AI は起動しない** — ユーザーが起動する。 |
| `pnpm test` | 全テスト実行。 |

## Hard Constraints

- **サーバやバックグラウンドプロセスを起動しない**。`pnpm dev`、`npm run dev`、`next dev` など一切禁止。静的解析とビルドチェックのみ。ランタイム確認はユーザーの担当。
- **`main` ブランチ上で編集しない**。`protect-main-branch.sh` hook が機械的に拒否する。先に feature branch を切ること。
- **テストファイルを勝手に変更しない**。Red Review Gate で人間が承認したテストを AI が後から改変すると、セルフグレード問題が発生する (詳細: `.claude/skills/tdd/references/red-review-gate.md`)。

## Development Workflow

`/implement <機能説明 or issue 番号>` でフルパイプラインを実行する:

```
Planner → Gate 1a (要件承認) → Gate 1c (設計レビュー)
→ Generator TDD → Gate 2 (Red Review — 人間がテストを承認)
→ Evaluator (受入基準の意味的評価) → Finalize → make verify → commit
```

人間の承認関門は **Gate 1a / 1c / 2 の3つだけ**。それ以外は AI が自律実行する。

詳細は `WORKFLOW.md` を参照。

## Skills

`.claude/skills/` 配下に自動ロードされる:

| Skill | 内容 |
|---|---|
| `coding-rules` | TypeScript/React 規約: `as any` 禁止、`dayjs` 優先、early return、RSC/Client の境界 |
| `spec-authoring` | 仕様書作成 (01-requirements / 02-backend / 03-frontend) + Gate 1a/1c 運用 |
| `tdd` | TDD ワークフロー + Red Review Gate (Gate 2) |
| `evaluator` | Green 後の受入基準意味的評価 (E-1/E-2/E-3) |

各 skill の `SKILL.md` は英語、`references/*.md` は日本語で書く (理由: `.claude/HARNESS-PORTABLE.md` の「SKILL.md ファイルの言語規約」)。

## Non-Obvious Notes

- TODO アプリのデータ層は最初はインメモリ (`lib/todo-store.ts`)。DB 導入時に Repository パターンに差し替える前提で設計している。
- `npm` ではなく `pnpm` を使う。
- コミット時は関連ファイルのみを `git add` する。`git add -A` 禁止。
