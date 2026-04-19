# Gate 1c: 設計レビュー関門

## なぜこの関門があるか

実装を始めると設計変更のコストが急増する。
02-backend.md / 03-frontend.md に小さなズレがあっても、実装フェーズに入ってしまうとテスト・実装・レビュー全体のやり直しが必要になる。

この関門は「正しいものを作っているか」を実装前に確認する最後のチェックポイント。
AI が生成した設計をユーザーが確認し、方向性のズレを最小コストで修正できる場所。

## いつ来るか

spec-authoring ワークフローの **Step 4 (03-frontend.md 生成) 直後**、
実装フェーズ (Phase B / tdd skill) **直前**。

`/implement` パイプラインでは Step 7 で来る。

## 関門でやること

### 1. 設計ドキュメントを Read する

02-backend.md と 03-frontend.md を必ず Read して、最新の内容を把握する。
`No implement.` パターンの場合はその旨を明示する。

### 2. ユーザーに提示する

以下の **必須フォーマット** で提示する:

---

```markdown
## 🟢 Gate 1c: 設計レビュー

### 生成ファイル

- `docs/specs/2026-04-18-<slug>/02-backend.md`
- `docs/specs/2026-04-18-<slug>/03-frontend.md`

### 02-backend.md 概要

- 新規ファイル: `lib/todo-sort.ts`, `app/todos/actions.ts`
- 変更ファイル: `lib/todo-store.ts`
- ADR: Todo 型への `completedAt` 追加 (代替案: 別テーブル化、不採用理由: 1対1で冗長)
- テスト対象: `lib/todo-sort.ts` のユニット, `actions.ts` の統合

### 03-frontend.md 概要

- 新規ファイル: `components/TodoGroup.tsx`, `components/TodoToggleButton.tsx`
- 変更ファイル: `app/todos/page.tsx`
- RSC/Client 境界: TodoToggleButton のみ Client、他は RSC
- 状態管理: サーバ側保持 + `revalidatePath` 再フェッチ

### R-X カバレッジ

| R-X | 02-backend | 03-frontend |
|---|---|---|
| R-1 (完了グループ化) | ✓ | ✓ |
| R-2 (期日順) | ✓ | - |
| R-3 (完了時刻順) | ✓ | - |
| R-4 (未完了に戻す) | ✓ | ✓ |
| R-5 (0 件メッセージ) | No implement. | ✓ |

### 確認事項

- 設計に問題なければ「OK」と返してください
- 修正が必要な箇所があれば指摘してください (軽微なら直接、大幅な変更なら Planner 再実行)

Phase B (Generator Agent による TDD) に進んでよろしいですか?
```

---

### 3. 明示的承認を待つ

以下のいずれかの返答を待つ:

- 「OK」「承認」「approved」「進めて」「proceed」
- 修正指示 (「R-2 の期日順は降順 (遠い順) に変えて」等)

**AI は絶対に自動承認しない**。ユーザーの応答なしに Phase B に進むのは禁止。

### 4. 修正対応

修正要求があった場合:

- **軽微な修正** (1 行追加、文言修正、優先順位変更) → オーケストレーターが直接ファイルを編集し、再提示
- **大幅な修正** (設計方針変更、ファイル構成変更) → Planner Agent を再起動して再生成
- 修正サイクルに上限はない (品質優先)

## 禁止事項

- 提示を省略して「設計できたので次に進みます」とだけ言う (必須フォーマット省略禁止)
- 02-backend / 03-frontend の片方だけを提示する (両方読んで両方提示する)
- R-X カバレッジテーブルを省略する (どの要件がどこに配置されたか一覧するのが目的)
- ユーザーの「OK」なしに次フェーズへ進む

## 承認後の動き

ユーザーが「OK」と返したら:

1. 02-backend.md / 03-frontend.md の frontmatter `status` を `approved` に更新
2. 01-requirements.md も `approved` に更新 (まだ `in-review` なら)
3. Phase B (Generator Agent による TDD) に進む
