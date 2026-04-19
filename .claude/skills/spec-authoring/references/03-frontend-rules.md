# 03-frontend.md 作成ルール

## このファイルの役割

**画面に何を描き、どのようなインタラクションがあるか**を記述する。
**JSX / CSS を書かない** — それはコードレビューで見る。

## このプロジェクトでの「フロントエンド」の定義

- `app/**/page.tsx` (RSC) — サーバ描画の画面
- `app/**/layout.tsx` (RSC) — レイアウト
- `components/**` — React コンポーネント (Client / Server の両方)
- `app/**/*.client.tsx` or `'use client'` を付けたファイル — Client Component

Server Action (`actions.ts`) は 02-backend.md の担当。
画面から Server Action を**どう呼ぶか**だけ 03 で扱う。

## frontmatter

```markdown
---
status: in-review
date: 2026-04-18
related_requirements:
  - R-1
  - R-2
  - R-5
---
```

## 書く内容の構造

1. **新規 / 変更ファイル一覧** (tree 形式)
2. **RSC / Client Component の境界**
3. **状態管理の方針**
4. **画面の構造** (文章、必要なら ASCII スケッチ)
5. **インタラクション** (ユーザー操作 → 画面の反応)
6. **ADR** (必要時のみ)
7. **テスト対象の層**

## RSC / Client Component の境界

App Router で最も重要な設計判断なので必ず明示する:

```markdown
## RSC / Client Component 境界

- `app/todos/page.tsx` → **RSC**。getAllTodos() でデータ取得し、2 つのリストに分けて描画。
- `components/TodoItem.tsx` → **RSC**。onClick など無いので Server で描画可。
- `components/TodoToggleButton.tsx` → **Client** (`'use client'`)。onClick で Server Action を呼ぶ。
```

原則:
- **デフォルトは RSC**。`'use client'` はイベントハンドラや useState が必要な時だけ付ける
- Client Component は葉に近いほど良い。page.tsx 全体を Client にしない

## 状態管理の方針

```markdown
## 状態管理

- TODO 一覧の状態は Server 側で保持 (`lib/todo-store.ts`)
- Client Component は useState で「ボタンの disabled 状態」のみ管理
- 更新後は `revalidatePath('/todos')` で RSC を再フェッチ
```

## 画面の構造

必要に応じて ASCII スケッチを入れてよい (1 個まで):

```markdown
## 画面構造

\`\`\`
┌─────────────────────────────────┐
│ TODO 一覧                        │
├─────────────────────────────────┤
│ 未完了 (3)                       │
│  □ 牛乳を買う          [完了]    │
│  □ メール返信          [完了]    │
│  □ 明日の準備          [完了]    │
├─────────────────────────────────┤
│ 完了済み (2)                     │
│  ☑ 掃除                [戻す]    │
│  ☑ 洗濯                [戻す]    │
└─────────────────────────────────┘
\`\`\`
```

## インタラクション

```markdown
## インタラクション

| 操作 | 反応 |
|---|---|
| 未完了 TODO の [完了] ボタンを押す | サーバに送信 → 一覧が更新され、完了グループに移動 |
| 完了 TODO の [戻す] ボタンを押す | サーバに送信 → 未完了グループに移動、並び順は期日順 |
| TODO が 0 件 | 「まだ TODO がありません」と表示、追加フォームは通常通り表示 |
```

## 禁止事項

- JSX コードブロックを書かない
- CSS / Tailwind のクラス名一覧を書かない
- コンポーネント props の型定義を書かない
- 実装手順を詳細に書かない

## "No implement." パターン

その R-X がフロントエンド実装を一切必要としない場合:

```markdown
## R-6: データ整合性の担保

No implement. これはバックエンド側のみで完結する (02-backend.md 参照)。
```

## テスト対象の層

```markdown
## テスト対象

- `app/todos/page.tsx` — RSC 統合テスト (描画結果に未完了/完了グループが分かれて表示されるか)
- `components/TodoToggleButton.tsx` — Client コンポーネントテスト (クリック → Server Action 呼び出し)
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

# 03-frontend: 完了 TODO のグループ化

## 新規 / 変更ファイル

\`\`\`
app/
└── todos/
    └── page.tsx                  [EDIT]   2 グループ描画に変更
components/
├── TodoGroup.tsx                 [NEW]    グループ見出し + TODO リスト描画
├── TodoItem.tsx                  [EDIT]   表示のみ (ボタンは子に分離)
└── TodoToggleButton.tsx          [NEW]    Client 化。完了/未完了の切り替え
\`\`\`

## RSC / Client Component 境界

- `page.tsx` → RSC。getAllTodos() を呼び、pending / completed を TodoGroup に渡す。
- `TodoGroup.tsx` → RSC。見出しとリスト描画のみ。
- `TodoItem.tsx` → RSC。タイトル・期日の表示。
- `TodoToggleButton.tsx` → **Client**。`'use client'`。useFormStatus + Server Action。

## 状態管理

- 一覧の状態はサーバ側。`revalidatePath('/todos')` で再フェッチ。
- Client 側の独自状態は TodoToggleButton の pending 表示のみ。

## 画面構造

\`\`\`
未完了 (3)
  □ 牛乳を買う     [完了]
  □ メール返信     [完了]
完了済み (2)
  ☑ 掃除           [戻す]
\`\`\`

## インタラクション

| 操作 | 反応 |
|---|---|
| [完了] を押す | Server Action 実行 → 完了グループに移動 |
| [戻す] を押す | Server Action 実行 → 未完了グループに移動 |
| 0 件のとき | 「まだ TODO がありません」メッセージ |

## テスト対象

- `app/todos/page.tsx` — RSC 統合テスト (R-1, R-5)
- `components/TodoToggleButton.tsx` — Client テスト (R-4)
```
