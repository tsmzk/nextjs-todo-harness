# 開発ワークフロー

このプロジェクトは Claude Code を活用した **AI 駆動開発ハーネス** を導入している。
**Planner / Generator / Evaluator** の 3 エージェント構成で、新機能追加・バグ修正・リファクタを行う。

## 前提条件

- Node.js 20 以上
- pnpm 9.15.3 以上
- Claude Code CLI インストール済み
- ルートで `pnpm install` 済み

## 日常の開発フロー

### 1. ブランチを切る

```bash
git fetch origin main
git checkout -b feature/<機能名> origin/main
```

**main / master / release ブランチでは編集できない**。hooks が自動で拒否する。

### 2. 機能を実装する

Claude Code 上で:

```
/implement <やりたいこと>
```

例:
```
/implement 完了した TODO を一覧の下にまとめて表示
/implement 42                  ← GitHub issue 番号
/implement 並び順を改善したい   ← 曖昧でも OK (壁打ちから始まる)
```

`/implement` は 3 エージェントを順に実行する:

```
┌─────────────────────────────────────────────────────────────┐
│ Phase A: Planner Agent (spec-authoring skill)               │
│   (必要に応じて壁打ち) → 要件起案                            │
│   → ★ Gate 1a: あなたが要件を承認 ★                          │
│   → バックエンド/フロントエンド設計                           │
│   → ★ Gate 1c: あなたが設計を承認 ★                          │
├─────────────────────────────────────────────────────────────┤
│ Phase B: Generator Agent (tdd skill)                        │
│   テスト作成 → Red 確認                                      │
│   → ★ Gate 2: あなたがテストを評価 (Red Review Gate) ★       │
│   → 実装 → Green 確認                                        │
├─────────────────────────────────────────────────────────────┤
│ Phase C: Evaluator Agent (evaluator skill)                  │
│   受入基準を AI が自動評価 (E-1/E-2/E-3, max 3 iter)          │
├─────────────────────────────────────────────────────────────┤
│ Phase E: Finalize                                           │
│   Refactor → make verify → レポート → commit                 │
└─────────────────────────────────────────────────────────────┘
```

**あなたが判断する箇所は 3 つだけ**:
1. **Gate 1a** — AI が書いた要件は正しいか?
2. **Gate 1c** — AI が設計した方針は妥当か?
3. **Gate 2** — AI が書いたテストは要件を正しく検証しているか?

それ以外(実装・評価・検証)はすべて AI が自律的に進める。

### 3. 検証する

実装後は AI が自動で `make verify` を実行する。手動確認する場合:

```bash
make verify           # 変更ファイルだけを高速チェック (数秒)
make verify-branch    # ブランチ全体をチェック (PR 前に推奨)
make check-all        # 全ファイルフルチェック
```

`make verify` は以下を実行する:
- **biome** — lint + format (自動整形してからチェック)
- **tsc** — 型チェック
- **vitest** — 変更に関連するテストのみ
- **escape-fix** — 逃げ修正の検知

### 4. コミットする

AI に「コミットして」と伝えるか、手動で commit する。AI は自律 commit しない。

### 5. PR を作成する

```bash
gh pr create --draft
```

または AI に「PR も作って」と伝える。

## 仕様書 (Spec) について

新機能は `docs/specs/` に仕様書が生成される:

```
docs/specs/<YYYY-MM-DD>-<slug>/
├── 01-requirements.md   ← ビジネス要件 (技術用語なし)
├── 02-backend.md        ← サーバ側設計 (Route Handler / Server Actions / データ層)
└── 03-frontend.md       ← フロントエンド設計 (RSC / Client Component / 状態管理)
```

- `01-requirements.md` はビジネス側が読める言葉で書かれる
- `02-*.md` と `03-*.md` にコード詳細は書かない (コードレビューで見る)
- テンプレートは `docs/specs/_templates/` にある

## テストについて

### TDD (テスト駆動開発)

AI は必ず **テストを先に書いてから実装** する (TDD)。
**describe / it の説明は日本語で書く**。

フロー:
1. テストを書く
2. テスト実行 → 失敗を確認 (Red)
3. **あなたがテストを評価** (Red Review Gate / Gate 2)
4. 最小限の実装
5. テスト実行 → 成功を確認 (Green)
6. **Evaluator が受入基準を自動評価**
7. リファクタリング

### Evaluator Agent

Green 確認後、AI が受入基準に対して 3 つのチェックを自動実行する:

| チェック | 内容 |
|---|---|
| E-1 | 各受入基準に対応するテストがあるか |
| E-2 | テストが意味のある検証をしているか (`toBeDefined()` のみ等は FAIL) |
| E-3 | 実装が受入基準のビジネス意図を満たしているか |

不合格なら AI が自動で修正を試みる (最大 3 回)。

### 逃げ修正の禁止 (escape-fix)

以下のパターンはツールが自動検知して拒否する:

| パターン | 対象 |
|---|---|
| `it.skip` / `test.skip` / `.only` | テストファイル |
| `it.todo` / `test.todo` | テストファイル |
| テストファイルの削除 | 全般 |
| `as any` / `as unknown` | ソースファイル (テストファイルは除外) |
| `@ts-ignore` / `@ts-expect-error` | ソースファイル |
| `try-catch` でエラーを握りつぶす | `lib/`, `app/**/actions.ts` |

詳細: `scripts/check-escape-fixes.sh`

## コマンド一覧

| コマンド | 用途 |
|---|---|
| `/implement <args>` | 機能実装の全パイプライン |
| `/verify` | 差分ベース高速検証 |
| `/create-worktree <issue#>` | issue 用の worktree 作成 |
| `/clean-branches` | マージ済みブランチの掃除 |
| `make verify` | 差分検証 (シェルから直接) |
| `make verify-branch` | ブランチ全体の検証 |
| `make check-all` | 全ファイルフルチェック |

## アーキテクチャの概要

```
Request → Next.js App Router
        → (RSC) app/**/page.tsx — データ取得 + 描画
        → (Server Action) app/**/actions.ts — 更新処理
        → lib/ — ビジネスロジック + データアクセス
```

- **RSC (page.tsx)** — サーバで描画。フェッチ呼び出しとプレゼンテーション
- **Server Action (actions.ts)** — 更新系の入口。Zod で入力検証
- **lib/** — ビジネスロジック。`as any` 禁止、純粋関数を基本

詳細は `.claude/skills/coding-rules/` と `.claude/skills/spec-authoring/references/` を参照。

## 注意事項

- `new Date()` ではなく `dayjs()` を使う (規約)
- `switch-case` / `if-else` より early return を優先
- `let` より `const` を優先
- 実装コードのコメントにスペック番号 (R-1 等) を書かない。R-X は spec とテストの describe/it にだけ書く
- `git add -A` を使わない。関連ファイルだけを stage する

## 困ったら

- Claude Code に聞く — 規約とアーキテクチャを理解している
- `.claude/skills/` を読む — 各 skill に詳細ルールと例がある
- `.claude/HARNESS-PORTABLE.md` — ハーネスを他プロジェクトに持ち込むときの手順
