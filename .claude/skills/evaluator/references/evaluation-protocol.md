# 評価プロトコル

## 評価の進め方

各 AC (受入基準、このプロジェクトでは R-X) について、E-1 → E-2 → E-3 の順に検査する。
前段が FAIL なら後段はスキップ (FAIL 確定)。

## E-1: AC → Test Coverage

### 目的

AC に対応するテストが存在するかを確認する。
「テストを書き忘れた AC」を検出する。

### 判定方法

1. テストファイルから `describe` / `it` 名を全て抽出する
2. 各 AC (R-X) について、対応するテストがあるか照合する
3. **テスト名に R-X が明示されている**か、**テスト名が AC の意図を日本語で表現している**なら PASS

### 良い対応例

AC: `R-2: 未完了 TODO は期日の近い順に並ぶ`
テスト: `it('R-2: 未完了 TODO は期日の近い順に並ぶ', ...)` → **PASS**

別の書き方でも PASS:
テスト: `it('期日の近い TODO が先頭に来る', ...)` → PASS (R-2 番号は無いが意図が一致)

### FAIL 例

AC: `R-3: 完了 TODO は完了時刻の新しい順に並ぶ`
テスト一覧に該当するものなし → **FAIL** (テスト未作成)

### 境界ケース

- **1 テストが複数 AC をカバー**: テスト名の中で複数の R-X に言及していれば各 AC について PASS
- **1 AC に複数テスト**: 問題なし、どれか 1 つでも意図が合っていれば PASS
- **テスト名が曖昧 (例: "works correctly")**: FAIL 相当。Generator に「AC に対応するテスト名を明確化せよ」とフィードバック

## E-2: Test Quality

### 目的

テストが意味のある検証をしているかを確認する。
「通るだけのテスト」を検出する。

### 判定方法

以下のいずれかに該当したら FAIL:

| パターン | 判定理由 |
|---|---|
| `expect()` が 0 個 | 何も検証していない |
| `expect(x).toBeDefined()` のみ | 存在確認だけ |
| `expect(x).toBeTruthy()` / `toBeFalsy()` のみ | 真偽確認だけ |
| `expect(x.length).toBeGreaterThan(0)` のみ | 境界が曖昧 |
| expected 値が実装ロジックの再計算 | 同じロジックなので検出能力なし |
| `it.skip` / `test.skip` が付いている | 実行されていない |
| `it.todo` / `test.todo` | 未実装 |

### PASS 例

```typescript
expect(result.pending.map(t => t.id)).toEqual(['a', 'b', 'c']);  // 具体的な順序確認
expect(result.completed).toHaveLength(2);                         // 具体的な数
expect(result.pending[0].id).toBe('a');                           // 具体的な先頭要素
```

### FAIL 例

```typescript
expect(result).toBeDefined();                                    // ← 存在確認のみ
expect(sortAndGroupTodos([todoA, todoB])).toEqual(              // ← 実装ロジック再計算
  expectedFromSameAlgorithm([todoA, todoB])
);
```

### 境界ケース

- **エラーパスのテストで `toThrow()` のみ**: エラーの種類 or メッセージを検証していれば PASS、ただ throw するだけ確認なら基本 PASS (void な例外なので assertion の選択肢が狭い)
- **`toMatchObject` で一部プロパティのみ検証**: AC の意図を満たすプロパティをチェックしていれば PASS
- **スナップショットテスト**: UI の構造確認としては OK。ただし AC の核心が「値の計算」なら別途 `expect(x).toBe(...)` が必要

## E-3: Implementation Alignment

### 目的

実装コードが AC のビジネス意図を満たしているかを確認する。
「テストは通るが AC の本質を外している実装」を検出する。

### 判定方法

1. 実装ファイルを Read する
2. AC の条件を分解する (主語・述語・修飾語)
3. コードパスを辿り、各条件が実装に反映されているかを確認する
4. 特にエッジケース AC ("もし X なら Y になる" 型) は、その分岐がコードに存在するか確認する

### 疑わしい場合は FAIL

false negative (本当は PASS だが FAIL と判定) は修正 1 ループで済むコスト。
false positive (本当は FAIL だが PASS と判定) は後の工程で品質事故になる。
**迷ったら FAIL**。

### 典型 FAIL パターン

- AC: `期日なしは末尾に` → 実装: `sort((a,b) => a.dueDate - b.dueDate)` のみ。null ハンドリングなし → FAIL
- AC: `0 件のときメッセージを表示` → 実装: `map` するだけで空配列分岐なし → FAIL (ただし UI の空表示が別のデフォルトメッセージになるなら PASS もあり得る)
- AC: `完了時刻の新しい順` → 実装: `completedAt` を使わず `updatedAt` を使っている → FAIL
- AC: `完了/未完了を分離` → 実装: 分離しているが戻り値のキー名が spec (`pending`/`completed`) と違う → FAIL (呼び出し側で吸収していればギリ PASS)

## 評価ループ (max 3)

1 回目評価 → FAIL ありなら Generator に feedback → 修正 → 2 回目評価
2 回目評価 → まだ FAIL → Generator に追加 feedback → 修正 → 3 回目評価
3 回目評価 → まだ FAIL → エスカレーション (人間に判断を戻す)

### 再評価時の最適化

- **前回 PASS した AC は再評価しない** (差分評価)
- **例外: ファイル構成が大きく変わった場合**は全 AC を再評価
- 再評価時、Generator への feedback は **前回の feedback と今回の FAIL 差分** を含める

## エスカレーション条件

以下のいずれかで即エスカレーション (人間の判断を仰ぐ):

- 3 回目でも FAIL
- 同じ AC が 3 回連続で FAIL する (修正しても直らない)
- Evaluator が「この AC は実装可能か判断できない」状態になった
- 実装とテストの関係が循環参照 (テストも実装ロジックも変えないと解決しない)
