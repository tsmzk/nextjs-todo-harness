# リファクタリングルール

## リファクタの定義

**外部から観測可能な挙動を変えずに、内部構造を改善する**。
テストは一切変更せず、テストが全て Green のまま各ステップを完了する。

## いつやるか

TDD ワークフローの **Step 9 (Green 確認後、make verify 前)**。
Green 前にやってはいけない (何が原因で Green になったか分からなくなる)。

## 許可される変更

### rename

```typescript
// before
const x = getTodos();

// after
const todos = getTodos();
```

### 関数抽出

```typescript
// before
function sortTodos(todos: Todo[]) {
  return todos.sort((a, b) => {
    if (a.dueDate === null) return 1;
    if (b.dueDate === null) return -1;
    return a.dueDate.getTime() - b.dueDate.getTime();
  });
}

// after
function compareByDueDate(a: Todo, b: Todo): number {
  if (a.dueDate === null) return 1;
  if (b.dueDate === null) return -1;
  return a.dueDate.getTime() - b.dueDate.getTime();
}

function sortTodos(todos: Todo[]) {
  return [...todos].sort(compareByDueDate);
}
```

### early return

```typescript
// before
function foo(x: number) {
  if (x > 0) {
    if (x < 10) {
      return 'small';
    } else {
      return 'large';
    }
  }
  return 'negative';
}

// after
function foo(x: number) {
  if (x <= 0) return 'negative';
  if (x < 10) return 'small';
  return 'large';
}
```

### 重複の除去

```typescript
// before
const pendingSorted = pending.sort(compareByDueDate);
const completedSorted = completed.sort(compareByDueDate);

// after
const byDueDate = (list: Todo[]) => [...list].sort(compareByDueDate);
const pendingSorted = byDueDate(pending);
const completedSorted = byDueDate(completed);
```

### マジックナンバー抽出

```typescript
// before
if (todos.length > 100) { ... }

// after
const MAX_VISIBLE_TODOS = 100;
if (todos.length > MAX_VISIBLE_TODOS) { ... }
```

## 禁止される変更

| 変更 | なぜ禁止か |
|---|---|
| 新機能の追加 | リファクタではない。別機能として spec + TDD からやり直す |
| API 変更 (関数シグネチャの変更) | 外部挙動が変わる。関連テストの再承認が必要 |
| テストの変更 | 人間承認を経ていない変更になる。セルフグレード問題 |
| 不関連コードの修正 | 「ついでに」が混ざるとレビューしにくい。別コミットで |
| パフォーマンス最適化で挙動が微妙に変わる | 順序保証が変わる等。別 Issue で扱う |

## リファクタ後の確認

各ステップ後に:

```bash
pnpm exec vitest run <test-file>
```

を実行し、全て Green のままであることを確認する。
Red になった時点で即座に直前のステップを revert する。

全リファクタ完了後:

```bash
make verify
```

を実行。biome / tsc / vitest / escape-fix 全て pass すること。

## スコープの判断

「ここまでリファクタしていいか」の判断基準:

- **同じ関数内**: 原則 OK
- **同じファイル内**: OK
- **同じ層の別ファイル**: 今回の Issue で触っているなら OK、そうでないなら別 Issue
- **別の層**: 別 Issue にする

迷ったら狭くする。リファクタの範囲を広げると、このコミットが何を解決したのか読めなくなる。

## 「コードが既にきれい」なら Skip

リファクタは必須ではない。以下の場合はスキップしてよい:

- 関数が短い (10 行未満)
- 変数名が既に十分に説明的
- 条件分岐が 1-2 段階以内
- 重複がない

無理にリファクタすると「リファクタのためのリファクタ」になる。
