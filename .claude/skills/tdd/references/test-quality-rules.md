# テスト品質ルール

## テスト設計の原則

### 1. describe/it は日本語 + R-X 対応

```typescript
describe('sortAndGroupTodos', () => {
  it('R-1: 完了済み TODO は completed 配列に分離される', () => { ... });
  it('R-2: 未完了 TODO は期日の近い順に並ぶ', () => { ... });
  it('R-2: 期日なし TODO は未完了グループの末尾に配置される', () => { ... });
});
```

- ファイル内の最初のテストは R-X を必ず含める
- 同じ R-X を複数テストで扱うときは R-X をそのまま複数回書く (番号で分けない)
- R-X は **テストの describe/it にだけ**書く。実装コードのコメントには書かない

### 2. assertion は具体的な期待値

**良い例:**

```typescript
expect(result.pending).toHaveLength(3);
expect(result.pending[0].id).toBe('a');
expect(result.completed[0].completedAt).toEqual(new Date('2026-04-17'));
```

**悪い例 (全部 escape-fix で FAIL 判定):**

```typescript
expect(result).toBeDefined();      // 何も保証していない
expect(result).toBeTruthy();       // 同上
expect(result.pending.length).toBeGreaterThan(0);  // 境界が曖昧すぎる
```

### 3. 1 テスト 1 検証

1 つの `it()` で複数の別概念を検証しない。失敗したときに原因が分かりにくい。

**良い例:**

```typescript
it('R-2: 未完了 TODO は期日の近い順に並ぶ', () => {
  const result = sortAndGroupTodos([todoC, todoA, todoB]);
  expect(result.pending.map(t => t.id)).toEqual(['a', 'b', 'c']);
});

it('R-2: 期日なし TODO は未完了グループの末尾に配置される', () => {
  const result = sortAndGroupTodos([todoNoDate, todoA]);
  expect(result.pending.map(t => t.id)).toEqual(['a', 'no-date']);
});
```

**悪い例:**

```typescript
it('R-2: 並び順が正しい', () => {
  // 期日順と期日なしの挙動を 1 テストで混ぜる → どちらで落ちたか分からない
  const result = sortAndGroupTodos([todoC, todoA, todoNoDate, todoB]);
  expect(result.pending.map(t => t.id)).toEqual(['a', 'b', 'c', 'no-date']);
});
```

### 4. エッジケースを明示的にテスト

```typescript
it('TODO が 0 件のとき pending と completed は空配列になる', () => { ... });
it('全て完了済みのとき pending は空配列になる', () => { ... });
it('期日が同じ TODO が複数あるとき id 昇順で安定ソートされる', () => { ... });
```

### 5. テストデータは `arrange` で整える

ファイル先頭や describe 冒頭でデータを準備する:

```typescript
describe('sortAndGroupTodos', () => {
  const todoA: Todo = { id: 'a', title: 'A', dueDate: new Date('2026-04-20'), completed: false, completedAt: null };
  const todoB: Todo = { id: 'b', title: 'B', dueDate: new Date('2026-04-21'), completed: false, completedAt: null };
  const todoC: Todo = { id: 'c', title: 'C', dueDate: new Date('2026-04-22'), completed: false, completedAt: null };

  it('R-2: 期日の近い順に並ぶ', () => {
    const result = sortAndGroupTodos([todoC, todoA, todoB]);
    expect(result.pending.map(t => t.id)).toEqual(['a', 'b', 'c']);
  });
});
```

テストの中で毎回オブジェクトを組み立てる必要はない。ただし、**特定のテストだけ違う条件**にしたい場合はそのテスト内で定義してよい。

## 禁止パターン

以下は Red Review Gate で人間がレビューするが、明らかな違反は `check-escape-fixes.sh` で検知する:

| パターン | 理由 |
|---|---|
| `expect(x).toBeDefined()` のみ | 存在するだけ確認 = 何も保証していない |
| `expect(x).toBeTruthy()` のみ | 同上 |
| `expect(x.length).toBeGreaterThan(0)` のみ | 境界が曖昧 |
| 実装ロジックを再計算して expected とする | 実装と同じ式を書いたら同じ値になるのは当たり前 |
| `it.skip` / `test.skip` | テストを通さないことは品質低下 |
| `.only` | コミット時に残ってたら他のテストが実行されない |
| `it.todo` | 実装できてないなら spec で "スコープ外" にすべき |
| `any` / `as unknown` の多用 | 型安全性を損なう |
| テストファイルの削除 | 通らなくなったテストを消すのはセルフグレード |

## 「実装ロジックを再計算」の具体例

**悪い例:**

```typescript
it('R-1: 完了 TODO を分離する', () => {
  const todos = [todoA, todoB_completed, todoC];

  const expected = {
    pending: todos.filter(t => !t.completed),   // ← 実装ロジックと同じ filter
    completed: todos.filter(t => t.completed),
  };

  expect(sortAndGroupTodos(todos)).toEqual(expected);
});
```

テストと実装が同じコードを書いているので、実装にバグがあっても検出できない。

**良い例:**

```typescript
it('R-1: 完了 TODO を分離する', () => {
  const todos = [todoA, todoB_completed, todoC];
  const result = sortAndGroupTodos(todos);

  // 期待値をベタ書きする (テストが仕様書を兼ねる)
  expect(result.pending.map(t => t.id)).toEqual(['a', 'c']);
  expect(result.completed.map(t => t.id)).toEqual(['b']);
});
```

## テスト配置のルール

- `lib/xxx.ts` のテスト → `lib/xxx.test.ts` (同ディレクトリ)
- `components/Xxx.tsx` のテスト → `components/Xxx.test.tsx`
- `app/todos/actions.ts` のテスト → `app/todos/actions.test.ts`
- 複数モジュールにまたがる統合テスト → `tests/integration/xxx.test.ts`

## React コンポーネントテストの注意

- `@testing-library/react` を使う
- `screen.getByRole` を優先 (アクセシビリティも同時に担保)
- `data-testid` は最後の手段
- Client Component (`'use client'`) のテストは通常通り。RSC はそのまま Vitest では動かないので統合テスト側で扱う

```typescript
import { render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { TodoToggleButton } from './TodoToggleButton';

describe('TodoToggleButton', () => {
  it('R-4: クリックで toggleTodo Server Action が呼ばれる', async () => {
    const onToggle = vi.fn();
    render(<TodoToggleButton todoId="a" completed={false} onToggle={onToggle} />);

    await userEvent.click(screen.getByRole('button', { name: '完了' }));

    expect(onToggle).toHaveBeenCalledWith({ todoId: 'a' });
  });
});
```

## Server Action テストの注意

- Server Action は通常の TypeScript 関数として直接呼び出してテストできる
- `revalidatePath` のモックが必要な場合は `vi.mock('next/cache', ...)` で上書き
- Next.js の request context が必要な処理は基本的に `lib/` に抽出してテスト可能にする

```typescript
import { vi } from 'vitest';

vi.mock('next/cache', () => ({
  revalidatePath: vi.fn(),
}));

describe('toggleTodo', () => {
  it('R-4: 完了状態を切り替えて完了時刻を保存する', async () => {
    // ...
  });
});
```
