# 02-backend.md 作成ルール

## このファイルの役割

**どのファイルに何を追加・変更するか**を tree 形式でリストする。
**コード詳細は書かない** — それはコードレビューで見る。

## このプロジェクトでの「バックエンド」の定義

Next.js App Router 構成なので、以下が「バックエンド」扱い:

- `app/**/actions.ts` — Server Action (更新処理の入口)
- `app/**/route.ts` — Route Handler (外部 API 提供する場合)
- `lib/**` — ビジネスロジック、データアクセス、純粋関数

「フロントエンド」との境界:
- `app/**/page.tsx` (RSC) はフロントエンド扱い (03-frontend.md)
- `app/**/page.tsx` の中でデータを fetch するロジックが複雑なら `lib/` に抽出

## frontmatter

```markdown
---
status: in-review
date: 2026-04-18
related_requirements:
  - R-1
  - R-2
  - R-3
---
```

`related_requirements` に対応する R-X を列挙する。

## 書く内容の構造

1. **新規 / 変更ファイル一覧** (tree 形式)
2. **各ファイルの役割** (1-2 行ずつ)
3. **データフロー** (文章または箇条書き)
4. **ADR** (必要時のみ)
5. **テスト対象の層** (どこにテストを書くか)

## tree 形式の書き方

```markdown
## 新規 / 変更ファイル

\`\`\`
lib/
├── todo-sort.ts          [NEW]   完了/未完了でグループ化し期日順にソートする純粋関数
├── todo-store.ts         [EDIT]  既存の getAllTodos() の並び順を todo-sort 経由に変更
app/
└── todos/
    └── actions.ts        [EDIT]  既存の toggleTodo Server Action に完了時刻を記録する処理を追加
\`\`\`
```

- `[NEW]` / `[EDIT]` / `[DELETE]` マーカーでファイルの扱いを明示
- 説明は 1 ファイル 1 行、最大 50 文字

## データフローの書き方

```markdown
## データフロー

1. `app/todos/page.tsx` (RSC) が `lib/todo-store.ts` の `getAllTodos()` を呼ぶ
2. `getAllTodos()` は内部で `lib/todo-sort.ts` の `sortAndGroupTodos()` を適用して返す
3. 描画時は未完了グループ → 完了グループの順に並ぶ
```

- 矢印 (`→`) や連番で順序を示す
- どのファイルがどのファイルを呼ぶかが分かればよい

## ADR (Architecture Decision Record) の書き方

複数の実装方針がありうるとき、**1 つでも選定理由を残すべき判断**があれば ADR として書く。

### ADR を書くべき条件 (いずれか)

- 複数の方針が技術的に妥当で、後の人が判断を追体験したくなる
- デフォルト選択と違う方針を採る (慣習からの逸脱)
- 要件の解釈に複数通りあり、どれを採用したか残す必要がある

### ADR を書かなくてよい場合

- 規約で一本化されている (RORO パターンを使う、等)
- 実装詳細レベルの選択 (関数名・引数名、等)
- 2 択のうち明らかに片方が劣る場合

### フォーマット

```markdown
## ADR: 並び順ロジックの配置場所

### 選択肢

- A: `lib/todo-sort.ts` に純粋関数として抽出
- B: `todo-store.ts` 内に private 関数として実装

### 決定

A を採用。

### 理由

- 並び順ロジックは純粋関数でテストが書きやすい
- 将来、表示側 (page.tsx) で別の並び順を使うケースが出る可能性がある
- 1 行シグネチャ: `sortAndGroupTodos(todos: Todo[]): { pending: Todo[]; completed: Todo[] }`
```

ADR は 1 spec につき **0-2 個**が目安。多すぎたら本当に必要か見直す。

## テスト対象の層

```markdown
## テスト対象

- `lib/todo-sort.ts` — 純粋関数のユニットテスト (R-1, R-2, R-3 に対応)
- `app/todos/actions.ts` — Server Action の統合テスト (R-4 に対応、完了時刻が保存されるか)
```

## 禁止事項

- TypeScript / Zod / SQL コードブロックを書かない
  - 例外: ADR 内で選択肢を示すための 1-2 行のシグネチャのみ可
- 実装手順を詳細に書かない (Phase 1: xxx, Phase 2: yyy 等) — ADR 内での言及のみ可
- 全体アーキテクチャ図を描かない (ファイル tree で十分)
- コーディング規約を繰り返さない (coding-rules skill が常に注入される)

## "No implement." パターン

その R-X がバックエンド実装を一切必要としない場合:

```markdown
## R-5: TODO が 1 件もないときのメッセージ表示

No implement. これはフロントエンド側のみで完結する (03-frontend.md 参照)。
```

## 完成例

```markdown
---
status: in-review
date: 2026-04-18
related_requirements:
  - R-1
  - R-2
  - R-3
  - R-4
  - R-5
---

# 02-backend: 完了 TODO のグループ化

## 新規 / 変更ファイル

\`\`\`
lib/
├── todo-sort.ts          [NEW]   完了/未完了でグループ化し期日順にソートする純粋関数
└── todo-store.ts         [EDIT]  getAllTodos() の戻り値を { pending, completed } に変更
app/
└── todos/
    └── actions.ts        [EDIT]  toggleTodo に完了時刻 completedAt の更新を追加
\`\`\`

## データフロー

1. `app/todos/page.tsx` (RSC) が `getAllTodos()` を呼ぶ
2. `getAllTodos()` は内部で `sortAndGroupTodos()` を適用
3. 戻り値 `{ pending: Todo[]; completed: Todo[] }` を page.tsx が 2 グループに分けて描画

## ADR: Todo 型への completedAt 追加

### 選択肢

- A: `Todo` 型に `completedAt: Date | null` を追加
- B: 別テーブル `TodoCompletion` を作る

### 決定

A を採用。

### 理由

TODO 1 件に対して完了時刻は高々 1 つしか持たない。別テーブル化する理由がない。
`completed: true` かつ `completedAt: null` は不整合状態。型ガードで防ぐ。

## テスト対象

- `lib/todo-sort.ts` — 純粋関数ユニットテスト (R-1, R-2, R-3)
- `app/todos/actions.ts` — Server Action 統合テスト (R-4: 完了時刻が記録される)

## R-5: TODO が 1 件もないときのメッセージ

No implement. これはフロントエンド側のみで完結する (03-frontend.md 参照)。
```
