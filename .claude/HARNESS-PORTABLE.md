# Claude Code Harness — 新規プロジェクト導入ガイド

このドキュメントは、このリポジトリの Planner / Generator / Evaluator ハーネスを別プロジェクトに持ち込む手順を説明する。

## 概要

このハーネスは以下の AI 駆動開発基盤を提供する:

```
Phase A: Planner Agent   — 壁打ち → 要件起案 → 設計
Phase B: Generator Agent — TDD (テスト → 実装 → Green)
Phase C: Evaluator Agent — 受入基準の意味的評価
Phase E: Finalize        — Refactor → verify → commit
```

人間の承認関門は 3 つ: **Gate 1a (要件承認)**・**Gate 1c (設計レビュー)**・**Gate 2 (Red Review Gate)**。

## ファイル分類

### 汎用ファイル (そのままコピー)

プロジェクト非依存。新規プロジェクトにそのままコピーして動作する。

```
.claude/
├── commands/
│   ├── implement.md            # 統合パイプライン
│   ├── verify.md               # 差分ベース検証
│   ├── create-worktree.md      # Issue 用 worktree 作成
│   └── clean-branches.md       # マージ済みブランチ掃除
├── hooks/
│   ├── protect-main-branch.sh  # 保護ブランチ編集拒否
│   ├── session-start.sh        # セッション開始時の情報表示
│   ├── user-prompt-submit.sh   # プロンプト送信時のコンテキスト付与
│   └── stop-uncommitted-warning.sh
├── skills/
│   ├── spec-authoring/         # 壁打ち + 仕様書
│   ├── tdd/                    # TDD ワークフロー
│   └── evaluator/              # 受入基準評価
└── settings.json               # permissions + hooks 設定 (※要カスタマイズ)

docs/specs/_templates/          # 仕様書テンプレート (01-03)

WORKFLOW.md                     # 開発ワークフロー説明 (※要カスタマイズ)
Makefile                        # verify ターゲット (※要追加)
```

### プロジェクト固有ファイル (作り直し)

以下はこのプロジェクト専用。新規プロジェクトでは独自に作成する必要がある。

```
.claude/skills/
└── coding-rules/         # ← プロジェクトのコーディング規約に合わせて新規作成
                            (このリポジトリのものは Next.js 向け)

scripts/
├── verify-changed.sh     # ← プロジェクト構造に合わせてスコープ判定をカスタマイズ
└── check-escape-fixes.sh # ← 禁止パターンをプロジェクト規約に合わせて追加

CLAUDE.md                 # ← プロジェクト固有の commands / constraints を記載
```

## セットアップ手順

### Step 1: 汎用ファイルをコピー

```bash
# 新規プロジェクトのルートで実行
SOURCE=/path/to/nextjs-todo-harness

# ディレクトリ構造を作成
mkdir -p .claude/{commands,hooks,skills,logs}
mkdir -p docs/specs/_templates
mkdir -p scripts

# 汎用 skills をコピー
cp -r "$SOURCE/.claude/skills/spec-authoring" .claude/skills/
cp -r "$SOURCE/.claude/skills/tdd" .claude/skills/
cp -r "$SOURCE/.claude/skills/evaluator" .claude/skills/

# commands をコピー
cp "$SOURCE/.claude/commands/implement.md" .claude/commands/
cp "$SOURCE/.claude/commands/verify.md" .claude/commands/
cp "$SOURCE/.claude/commands/create-worktree.md" .claude/commands/
cp "$SOURCE/.claude/commands/clean-branches.md" .claude/commands/

# hooks をコピー
cp "$SOURCE/.claude/hooks/"*.sh .claude/hooks/
chmod +x .claude/hooks/*.sh

# テンプレートをコピー
cp "$SOURCE/docs/specs/_templates/"*.md docs/specs/_templates/

# settings.json をコピー (あとでカスタマイズ)
cp "$SOURCE/.claude/settings.json" .claude/

# WORKFLOW.md をコピー (あとでカスタマイズ)
cp "$SOURCE/WORKFLOW.md" .
```

### Step 2: settings.json をカスタマイズ

`permissions.deny` / `permissions.ask` をプロジェクトに合わせて調整する。

**そのまま使える deny ルール** (汎用):

```json
{
  "permissions": {
    "deny": [
      "Bash(rm -rf:*)",
      "Bash(git push --force:*)",
      "Bash(git push -f:*)",
      "Bash(git reset --hard:*)",
      "Write(.env)",
      "Write(.env.*)",
      "Edit(.env)",
      "Edit(.env.*)",
      "Write(.git/**)",
      "Edit(.git/**)"
    ]
  }
}
```

**プロジェクトに応じて追加する deny**:

- ORM のマイグレーションリセット (Prisma / TypeORM / Drizzle 等)
- ロックファイル (`pnpm-lock.yaml`, `package-lock.json`, `yarn.lock`)
- マイグレーションファイルの直接編集
- 開発サーバ起動系 (`pnpm dev`, `next dev`, `rails server` 等)

**hooks セクションはそのままコピー可**。

### Step 3: verify-changed.sh をカスタマイズ

このスクリプトはプロジェクトのビルドツール依存なので、調整が必要:

- **lint コマンド**: biome / eslint / prettier
- **型チェック**: tsc / flow / pyright
- **テスト**: vitest / jest / pytest
- **スコープ判定**: 単一リポか monorepo か

本リポジトリの `scripts/verify-changed.sh` は Next.js 単一リポ向け。
monorepo (api/ と web/) の場合は `niconico-earnings` の実装を参考にする。

### Step 4: check-escape-fixes.sh をカスタマイズ

逃げ修正の禁止パターンはプロジェクトによって違う:

- **言語特有**: `as any` (TS), `# type: ignore` (Python)
- **フレームワーク特有**: `try-catch in service/repo` (バックエンド層) など
- **テスト**: `it.skip` / `test.skip` / `.only` は共通

本リポジトリの `scripts/check-escape-fixes.sh` の構造をコピーし、
対象パスと禁止パターンを書き換える。

### Step 5: coding-rules skill を新規作成

`.claude/skills/coding-rules/` をプロジェクトに合わせて書く。
本リポジトリのものを参考にしつつ、言語・フレームワーク・規約を反映する。

最低限必要な構成:

```
coding-rules/
├── SKILL.md              # 規約のサマリ (英語必須)
├── references/
│   ├── control-flow-rules.md    # 制御フロー
│   ├── error-handling-policy.md # エラーハンドリング
│   └── (project-specific.md)    # フレームワーク固有
└── examples/
    └── good-*.ts / .py / .rb    # 模範コード
```

### Step 6: SKILL.md の言語規約

| ファイル | 言語 | 理由 |
|---|---|---|
| `skills/*/SKILL.md` | **英語必須** | Claude Code が auto-activation の判定に使う。英語の方がトークン効率が高く、LLM の理解精度が安定する |
| `skills/*/references/*.md` | 日本語可 | プロジェクト固有の詳細。ユーザーも直接読む |
| `commands/*.md` | 日本語可 | オーケストレーター指示書 |
| `HARNESS-*.md` | 日本語可 | 人間向けの解説 |

**違反例 (NG)**:

```markdown
## テスト関連のルール          ← SKILL.md 内に日本語の見出し
新規フィーチャー実装時に...   ← SKILL.md 内に日本語の本文
```

**正しい例 (OK)**:

```markdown
## Testing Rules               ← SKILL.md 内は英語
When implementing a new feature, run...
```

### Step 7: Makefile にターゲットを追加

```makefile
verify:
	./scripts/verify-changed.sh --uncommitted

verify-branch:
	./scripts/verify-changed.sh --branch
```

### Step 8: WORKFLOW.md をカスタマイズ

- アーキテクチャ概要をプロジェクトのものに差し替え
- コマンド一覧を確認
- 注意事項をプロジェクト規約に合わせる

### Step 9: CLAUDE.md を新規作成

プロジェクトルートに CLAUDE.md を置く:

```markdown
# CLAUDE.md

Respond in **Japanese**. Use UTF-8.

<アーキテクチャ一行>

## Commands

| Command | Purpose |
|---|---|
| `make verify` | 差分ベース検証 |
| ... | ... |

## Hard Constraints

- 開発サーバを起動しない
- main ブランチで編集しない
- ... (プロジェクト固有)

## Skills

| Skill | 内容 |
|---|---|
| `coding-rules` | プロジェクト規約 |
| `spec-authoring` | 仕様書作成 |
| `tdd` | TDD ワークフロー |
| `evaluator` | 受入基準評価 |
```

## 動作確認

セットアップ後、以下で動作確認:

```bash
# 1. ブランチを切る
git checkout -b test/harness-setup

# 2. hooks が動作するか確認 (SessionStart)
# → Claude Code セッション開始時にブランチ情報が表示される

# 3. main ブランチ保護の確認
git checkout main
# → Claude で Edit を試みると deny される

# 4. verify が動作するか確認
git checkout test/harness-setup
make verify
# → "No changes detected" または正常終了

# 5. /implement で小さい機能を試す
# Claude Code 上で: /implement hello world を表示するページを追加
# → Planner → Generator → Evaluator → Finalize が一通り動く

# 6. テスト後にクリーンアップ
git checkout main
git branch -d test/harness-setup
```

## トラブルシューティング

| 問題 | 原因 | 対処 |
|---|---|---|
| hooks が動かない | 実行権限がない | `chmod +x .claude/hooks/*.sh` |
| `jq: command not found` | jq 未インストール | `brew install jq` / `apt install jq` |
| verify が scope not found | スコープ判定がプロジェクト構造と合わない | `verify-changed.sh` のスコープ判定を修正 |
| escape-fix が誤検知 | 検知パスがプロジェクトと合わない | `check-escape-fixes.sh` のパス設定を修正 |
| Evaluator が AC を見つけられない | 01-requirements.md がない | `/implement` で仕様書を生成してから実装する |

## 更新・メンテナンス

- ハーネスの汎用部分に改善があれば、ソースリポからファイルを再コピーする
- プロジェクト固有 skills (coding-rules) は独自にメンテナンスする
- 新しい逃げ修正パターンを発見したら `check-escape-fixes.sh` に追加する
- テスト品質ルールに不足があれば `tdd/references/test-quality-rules.md` に追記する

## 参考

このハーネスは以下を参考にしている:

- `niconico-earnings` プロジェクトの `.claude/` 構成 (モノレポ + Fastify + tRPC + Prisma 版)
  - 本リポジトリは単一 Next.js 向けに簡略化したもの
- Claude Code 公式ドキュメントの Agent Skills 機構

Issue 分解 (04-issues.md), Auto-Fix Loop, Evaluator Calibration, `/stats` コマンド等、
本リポジトリで省略されている要素は、より大規模なプロジェクトでは有用。
必要になった時点で `niconico-earnings` 側を参照して移植するとよい。
