# 評価レポートテンプレート

Evaluator が出力するレポートの必須フォーマット。

## レポート構造

以下のセクション構成で出力する。**すべてのセクションを省略しない**。

````markdown
## Evaluator Report

### 入力
- **スペック**: <spec ファイルパス>
- **テストファイル**: <テストファイルパス>
- **実装ファイル**: <実装ファイルパス>

### Per-AC Evaluation

| # | 受け入れ基準 | テスト有無 | テスト品質 | 実装整合 | 判定 |
|---|---|---|---|---|---|
| R-1 | 完了 TODO を一覧下部にまとめる | YES | OK | OK | PASS |
| R-2 | 未完了は期日順に並ぶ | YES | OK | OK | PASS |
| R-3 | 完了は完了時刻の新しい順 | YES | NG | - | **FAIL** |
| R-4 | 完了→未完了に戻す操作 | NO | - | - | **FAIL** |
| R-5 | 0 件のときメッセージ | YES | OK | OK | PASS |

### Failed AC Details

#### R-3: 完了 TODO は完了時刻の新しい順に並ぶ

- **チェック失敗箇所**: E-2 (Test Quality)
- **テスト**: `lib/todo-sort.test.ts` の「完了 TODO の並び順」 — 存在するが assertion が `expect(result.completed.length).toBeGreaterThan(0)` のみ
- **問題**: 並び順を検証していない (長さだけ)
- **修正方針**: `expect(result.completed.map(t => t.id)).toEqual(['newer-id', 'older-id'])` のように順序を明示的に検証する

#### R-4: 完了 TODO を未完了に戻す操作

- **チェック失敗箇所**: E-1 (Coverage)
- **テスト**: 該当テスト不在
- **問題**: `toggleTodo` の「completed → not completed」方向のテストが書かれていない
- **修正方針**: `app/todos/actions.test.ts` に「完了状態を未完了に戻すと completedAt が null になる」テストを追加する

### Verdict: FAIL (3/5 AC passed)

Iteration: 1 / 3

次のアクション: Generator に上記 feedback を渡して再実装を依頼する。
````

## 各列の記入ルール

### 「受け入れ基準」列

- R-X の要件文を**簡潔に要約**する (フルテキストは長すぎるので主要語だけ)
- 元の R-X を忠実に表現すること。言い換えで意味がずれないよう注意

### 「テスト有無」列 (E-1)

- `YES`: AC に対応するテストが 1 つ以上ある
- `NO`: 対応テストが無い

### 「テスト品質」列 (E-2)

- `OK`: 具体的な assertion がある
- `NG`: `toBeDefined()` のみ、`toBeTruthy()` のみ、等
- `-`: 前段 (E-1) が NO のため未評価

### 「実装整合」列 (E-3)

- `OK`: AC の意図を実装が満たしている
- `NG`: 実装が AC を満たしていない
- `-`: 前段 (E-1 or E-2) が NO のため未評価

### 「判定」列

- `PASS`: E-1/E-2/E-3 すべて OK
- `FAIL`: いずれかが NG

## Failed AC Details セクション

### 構造

各 FAIL AC について、以下の 4 つを**必ず**書く:

1. **チェック失敗箇所**: E-1 / E-2 / E-3 のどれで落ちたか
2. **テスト**: 対応テストのファイルパスと状態
3. **問題**: 何が間違っているか (具体的に)
4. **修正方針**: Generator に何をさせればよいか (具体的で actionable)

### 悪い例 (禁止)

```
#### R-3: 完了 TODO の並び順

- チェック失敗箇所: E-2
- 問題: テストが弱い
- 修正方針: もっと良いテストにする
```

→ 「もっと良いテスト」では Generator が何をすればいいか分からない。FAIL と specific feedback はセット。

### 良い例

```
#### R-3: 完了 TODO は完了時刻の新しい順に並ぶ

- チェック失敗箇所: E-2 (Test Quality)
- テスト: `lib/todo-sort.test.ts` L45 — 「完了 TODO の並び順」
- 問題: `expect(result.completed.length).toBeGreaterThan(0)` のみで並び順を検証していない
- 修正方針:
  - テストデータに completedAt の異なる 2 件以上を用意
  - `expect(result.completed.map(t => t.id)).toEqual(['newer-id', 'older-id'])` で順序を明示的に検証
```

## エスカレーション形式

3 回目 FAIL、または収束しそうにない場合:

```markdown
## ⚠ Evaluator Escalation

### 状況

- slug: completed-todo-grouping
- Evaluator iterations: 3 (max)
- 繰り返し FAIL している AC: R-3 (3 回連続 E-2 FAIL)

### 試したこと

| iteration | Generator の修正 | 評価結果 |
|---|---|---|
| 1 | assertion を `toHaveLength(2)` に変更 | R-3 は E-2 NG (並び順未検証) |
| 2 | assertion を `toEqual([...])` に変更 | R-3 は E-3 NG (実装が updatedAt を使っている) |
| 3 | 実装を `completedAt` 基準に変更 | R-3 は E-2 NG (テストデータの completedAt が未設定) |

### Evaluator の仮説

テストデータの準備が不十分で、R-3 の並び順を正しく検証できていない。
テスト側で `completedAt` を明示的に設定する必要があるが、Generator の修正が
テスト側と実装側で振動している状態。

### 判断を仰ぐ

- A: テストデータを人間がレビューし、正しい形を指示する
- B: R-3 の AC を見直す (要件としての粒度が細かすぎる可能性)
- C: 別アプローチで実装し直す (e.g., 完了時刻を保持する別の型にする)

ユーザーの判断を待っています。Generator / Evaluator はここで停止します。
```

## 禁止事項

- 全 AC を PASS にしてお茶を濁す (false positive)
- FAIL AC の詳細を省略する
- 修正方針なしに FAIL だけ報告する
- Per-AC Evaluation テーブルを省略する
- Verdict セクションを省略する
