# 制御フロー・変数ルール

## early return を使う

`if-else` のネストや `switch-case` は使わず、early return で浅く書く。

### 悪い例

```typescript
function classifyAge(age: number) {
  if (age >= 0) {
    if (age < 13) {
      return 'child';
    } else if (age < 20) {
      return 'teen';
    } else if (age < 65) {
      return 'adult';
    } else {
      return 'senior';
    }
  } else {
    throw new Error('age must be non-negative');
  }
}
```

### 良い例

```typescript
function classifyAge(age: number) {
  if (age < 0) throw new Error('age must be non-negative');
  if (age < 13) return 'child';
  if (age < 20) return 'teen';
  if (age < 65) return 'adult';
  return 'senior';
}
```

## switch-case は使わない

union 型による分岐は `if-return` で書く。

### 悪い例

```typescript
type Status = 'pending' | 'completed' | 'archived';

function labelFor(status: Status): string {
  switch (status) {
    case 'pending': return '未完了';
    case 'completed': return '完了';
    case 'archived': return 'アーカイブ';
  }
}
```

### 良い例

```typescript
function labelFor(status: Status): string {
  if (status === 'pending') return '未完了';
  if (status === 'completed') return '完了';
  if (status === 'archived') return 'アーカイブ';
  return status satisfies never;  // 網羅性チェック
}
```

### もっと良い例 (マップで表現)

```typescript
const STATUS_LABELS: Record<Status, string> = {
  pending: '未完了',
  completed: '完了',
  archived: 'アーカイブ',
};

function labelFor(status: Status): string {
  return STATUS_LABELS[status];
}
```

## `let` より `const`

再代入が本当に必要な場合を除き `const`。

### 悪い例

```typescript
let result = [];
for (const item of items) {
  result.push(transform(item));
}
```

### 良い例

```typescript
const result = items.map(transform);
```

## 配列型の記法

`T[]` を使う。`Array<T>` は禁止。

```typescript
// ✓
const todos: Todo[] = [];

// ✗
const todos: Array<Todo> = [];
```

ただし、ジェネリクスの階層が深いときのみ `Array<T>` を許容:

```typescript
// OK: 階層が深く T[] だと見にくい
type Complex = ReadonlyArray<Map<string, Todo[]>>;
```

## 三項演算子 (`? :`) は浅くだけ

1 段までは OK。2 段以上はネストすると読めない。

### OK

```typescript
const label = completed ? '完了' : '未完了';
```

### NG

```typescript
const label = completed ? '完了' : overdue ? '期限切れ' : pending ? '未完了' : '不明';
```

→ early return で書き直す:

```typescript
function getLabel(todo: Todo): string {
  if (todo.completed) return '完了';
  if (todo.overdue) return '期限切れ';
  if (todo.pending) return '未完了';
  return '不明';
}
```

## null / undefined の扱い

- DB / 外部 API から来る「値が無いかも」は `null`
- 関数の optional 引数は `undefined` (シグネチャに `?` をつける)
- `null | undefined` を混ぜない。`undefined` を `null` に正規化するか、逆方向で統一する

```typescript
// ✓ DB 由来のオプショナルフィールド
interface Todo {
  id: string;
  title: string;
  dueDate: Date | null;  // 期日なしの可能性
}

// ✓ 関数の optional 引数
function createTodo(title: string, dueDate?: Date) { ... }
```

## null チェック

`!` 非 null assertion は使わない。代わりに型ガードで narrowing する。

### 悪い例

```typescript
const todo = findById(id);
return todo!.title;  // ✗ null のとき実行時エラー
```

### 良い例

```typescript
const todo = findById(id);
if (todo === null) return '';  // early return で narrowing
return todo.title;
```

## 関数の長さ

- 1 関数は 30 行以内が目安
- 超える場合は純粋関数を抽出する
- `lib/` の関数は「1 つのことをする」を徹底
