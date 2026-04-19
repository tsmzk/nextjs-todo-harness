# データ型・日付ルール

## 日付は dayjs を使う

### 禁止

```typescript
new Date();
new Date('2026-04-18');
Date.now();
```

### 推奨

```typescript
import dayjs from 'dayjs';

dayjs();                          // 現在時刻
dayjs('2026-04-18');              // パース
dayjs().valueOf();                // UNIX ms
dayjs().toDate();                 // JavaScript Date (相互運用が必要な時)
dayjs(d).isBefore(dayjs(other));  // 比較
dayjs(d).format('YYYY-MM-DD');    // フォーマット
```

理由:
- タイムゾーン扱いが一貫
- immutable で安心
- `new Date()` は呼び出し時刻に依存するためテストしにくい

## 例外: `z.coerce.date()`

Zod で date を扱うときは `z.coerce.date()` で `Date` が返る。
その Date は **すぐ dayjs に包む** か、**関数境界を越えないうちに dayjs に変換する**。

```typescript
const parsed = CreateTodoInput.safeParse({
  title: formData.get('title'),
  dueDate: formData.get('dueDate'),  // string → z.coerce.date() で Date
});
if (!parsed.success) return { ok: false, error: '入力不正' };

// すぐ dayjs に変換
const due = dayjs(parsed.data.dueDate);
```

## 日付保存フォーマット

- 永続化するときは **ISO 8601 string** で保存 (`'2026-04-18T09:00:00.000Z'`)
- または UNIX ms で保存 (`dayjs.valueOf()`)
- タイムゾーン情報が必要なら必ず UTC に正規化してから保存

```typescript
const todoRecord = {
  id: '...',
  title: '...',
  dueDate: dueDate.toISOString(),         // ISO string
  createdAt: dayjs().toISOString(),
};
```

## Zod スキーマは型のソース

### 推奨

```typescript
const TodoSchema = z.object({
  id: z.string(),
  title: z.string().min(1).max(200),
  completed: z.boolean(),
  dueDate: z.date().nullable(),
  completedAt: z.date().nullable(),
});

type Todo = z.infer<typeof TodoSchema>;
```

### 禁止

```typescript
// ✗ 型を手で書いて、Zod スキーマを別に書く (不一致の原因)
interface Todo {
  id: string;
  title: string;
  // ...
}
const TodoSchema = z.object({ ... });
```

## 番号 ID と UUID

- DB 由来の ID は string を想定 (UUID, ULID, nanoid 等)
- 自動インクリメントの整数 ID は避ける (分散環境で衝突しやすい)
- 本プロジェクトのインメモリストアでは `crypto.randomUUID()` を使う

```typescript
import { randomUUID } from 'node:crypto';

const id = randomUUID();  // UUID v4
```

## readonly の活用

可能な限り readonly で宣言する。うっかり破壊的変更を防ぐ。

```typescript
// ✓
type Todo = {
  readonly id: string;
  readonly title: string;
  readonly completed: boolean;
};

// 関数の戻り値も readonly で
function getAllTodos(): readonly Todo[] {
  // ...
}
```

## 列挙

TypeScript の `enum` は使わない。string literal union を使う。

```typescript
// ✓
type TodoStatus = 'pending' | 'completed' | 'archived';

// ✗
enum TodoStatus {
  Pending = 'pending',
  Completed = 'completed',
  Archived = 'archived',
}
```

理由:
- `enum` は余分な JS 生成がある
- 型として扱いにくい
- const assertion + literal union の方がシンプル

const assertion で列挙値一覧を持ちたい場合:

```typescript
export const TODO_STATUSES = ['pending', 'completed', 'archived'] as const;
export type TodoStatus = typeof TODO_STATUSES[number];
```

## タイムゾーン

- UI 表示: JST を想定 (ユーザーの環境を信じる場合は `Intl` API で書式化)
- 保存・計算: UTC に正規化
- dayjs で `.utc()` / `.tz('Asia/Tokyo')` を使うには `timezone` plugin が必要

現時点では UTC/JST の厳密な切り替えは不要。`dayjs()` のローカルタイム扱いで開始し、必要になったら plugin を追加する。

## 型の付け忘れ検出

- `any` / `unknown` はレビューで厳しくチェック
- `biome` の lint で `noExplicitAny: error`
- `tsc --noEmit` で `noUncheckedIndexedAccess: true` を有効にしている (配列アクセスは `T | undefined` になる)

### `noUncheckedIndexedAccess` の例

```typescript
const todos: Todo[] = [];
const first = todos[0];          // Todo | undefined
if (first === undefined) return;
// ここから first は Todo として扱える
```
