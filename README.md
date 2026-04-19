# Next.js TODO Harness

Next.js 15 (App Router) の TODO アプリと、その上に載った **AI 駆動開発ハーネス**。
自分専用の爆速プロトタイピング環境として使う。

## このリポジトリの正体

**2 つの層が 1 つのリポジトリに同居している:**

1. **TODO アプリ本体** — Next.js + Vitest + Biome の最小構成のサンプル
2. **AI 開発ハーネス** — `.claude/` 配下のスキル・コマンド・hooks 群

TODO アプリはハーネスの「ドッグフーディング対象」。ハーネスが何をするのかを、見慣れた TODO という題材で体感できるようにしている。

## クイックスタート

```bash
# 1. 依存をインストール
pnpm install

# 2. ブランチを切る (main では編集できない。hooks が拒否する)
git checkout -b feature/my-first-feature

# 3. Claude Code で機能実装
claude
> /implement 完了した TODO を一覧の下にまとめて表示

# 4. AI が Planner → Generator → Evaluator を順に回す。
#    人間が判断するのは 3 箇所だけ (Gate 1a / 1c / 2)。

# 5. 完成したら commit
git add <files>
git commit -m "feat: 完了 TODO を下にグループ化"
```

開発サーバ (`pnpm dev`) を立ち上げて動作確認するのはユーザーの担当。AI は起動しない。

## ハーネスが提供するもの

```
/implement <機能説明>  ← 要件 → 設計 → TDD → 評価 → verify → commit を一気通貫
/verify                ← 差分ベースの高速検証 (biome + tsc + vitest + escape-fix)
/create-worktree <N>   ← GitHub issue N の worktree を作成
/clean-branches        ← マージ済みブランチの掃除
```

### 3 つの承認関門 (人間が判断するのはここだけ)

1. **Gate 1a**: 要件定義 (01-requirements.md) の承認
2. **Gate 1c**: 設計 (02-backend.md / 03-frontend.md) の承認
3. **Gate 2** (Red Review Gate): AI が書いたテストの承認

それ以外 (実装・評価・検証) は AI が自律的に進める。

### エージェント分離

```
Orchestrator (Claude 本体)
 ├─→ Planner Agent    ... 要件・設計の構造化
 ├─→ Generator Agent  ... テスト作成 + 実装
 └─→ Evaluator Agent  ... 受入基準の意味的評価 (自分の実装は自分で評価しない)
```

セルフグレード問題を**構造で**防ぐ。

### 逃げ修正の検知

`scripts/check-escape-fixes.sh` が以下を検知して拒否する:

- `it.skip` / `test.skip` / `.only` / `it.todo`
- `as any` / `as unknown` / `@ts-ignore` / `@ts-expect-error`
- `lib/` や `actions.ts` 内の `try-catch`

「verify を通すための逃げ」を機械的に防ぐ。

## ディレクトリ構造

```
nextjs-todo-harness/
├── CLAUDE.md                   # プロジェクトのエントリポイント
├── WORKFLOW.md                 # 人間向け開発フロー
├── Makefile                    # make verify / make check-all
├── package.json
├── tsconfig.json
├── biome.json
├── vitest.config.ts
├── next.config.ts
│
├── .claude/                    # ← ハーネス本体
│   ├── HARNESS-PORTABLE.md     # 他プロジェクトへ持ち込む手順
│   ├── settings.json           # permissions + hooks
│   ├── commands/               # スラッシュコマンド (implement, verify, ...)
│   ├── hooks/                  # git 状態監視 + 保護ブランチ防御
│   ├── skills/
│   │   ├── spec-authoring/     # 仕様書作成 (汎用)
│   │   ├── tdd/                # TDD + Red Review Gate (汎用)
│   │   ├── evaluator/          # 受入基準評価 (汎用)
│   │   └── coding-rules/       # TypeScript/Next.js 規約 (このプロジェクト固有)
│   └── logs/
│       └── implement-log.jsonl # (optional) パイプライン実行ログ
│
├── scripts/
│   ├── verify-changed.sh       # 差分ベース検証 (Next.js 版)
│   └── check-escape-fixes.sh   # 逃げ修正検知
│
├── docs/
│   └── specs/
│       ├── _templates/         # 01-requirements / 02-backend / 03-frontend
│       └── <YYYY-MM-DD>-<slug>/  # 実際の spec (pipeline が生成)
│
├── app/                        # ← TODO アプリ本体 (Next.js App Router)
│   ├── layout.tsx
│   ├── page.tsx                # /todos にリダイレクト
│   ├── globals.css
│   └── todos/
│       ├── page.tsx            # RSC: TODO 一覧描画
│       └── actions.ts          # Server Actions (create / toggle / remove)
│
├── components/                 # ← Client Components
│   ├── NewTodoForm.tsx
│   └── TodoActions.tsx
│
├── lib/                        # ← ビジネスロジック・データアクセス
│   ├── todo-store.ts           # インメモリストア
│   └── todo-store.test.ts      # サンプルテスト
│
└── tests/
    └── setup.ts                # jest-dom を vitest に登録
```

## コマンド

```bash
make verify         # 差分ベース高速検証 (通常これ)
make verify-branch  # ブランチ全体を main との差分で検証 (PR 前)
make check-all      # 全ファイルフルチェック (一番重い)

pnpm test           # 全テスト
pnpm test:watch     # ウォッチモード
pnpm typecheck      # tsc --noEmit のみ
pnpm lint           # biome check
pnpm lint:fix       # biome check --write
```

## ハーネスを別プロジェクトに持ち込む

`.claude/HARNESS-PORTABLE.md` を参照。以下を切り分けてコピーする:

- **汎用** (そのままコピー): `spec-authoring`, `tdd`, `evaluator`, hooks, commands, specs/\_templates
- **固有** (書き直し): `coding-rules`, `scripts/verify-changed.sh`, `scripts/check-escape-fixes.sh`, `CLAUDE.md`

## 設計思想

- **自分専用なので「完璧な汎用化」は目指さない** — 2〜3 プロジェクトで使って枯らしてから公開を検討
- **ハーネスは使いながら育てる** — 足りないものが出たら `.claude/` に足す

## ライセンス

自分用なので未指定。公開する場合は適宜追加。
