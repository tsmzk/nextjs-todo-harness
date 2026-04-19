# Server Action ルール

## 前提

Server Action は `'use server'` ディレクティブが付いた関数で、Client Component の `<form action={...}>` や `onClick` から呼び出せる。
本プロジェクトでは `app/**/actions.ts` に集約する。

## 必須パターン

### 1. `'use server'` ディレクティブ

ファイル冒頭または関数冒頭に必ず付ける。通常はファイル冒頭で OK。

```typescript
'use server';

import { z } from 'zod';
import { revalidatePath } from 'next/cache';
// ...
```

### 2. Zod による入力検証

FormData や直接渡される引数は **必ず Zod で検証する**。

```typescript
const ToggleInput = z.object({
  todoId: z.string().min(1),
});
```

### 3. 戻り値は discriminated union

```typescript
type Result =
  | { ok: true; data?: T }
  | { ok: false; error: string };
```

成功時は `{ ok: true }` または `{ ok: true, data: T }`、失敗時は `{ ok: false, error: string }`。

### 4. `revalidatePath` による再検証

mutation を伴う Server Action は、影響するルートを `revalidatePath` で再検証する。

```typescript
revalidatePath('/todos');
```

### 5. try-catch は使わない

業務エラーは `{ ok: false }` で返す。想定外エラーは throw しっぱなし (Next.js の error.tsx が受ける)。

## 典型的な Server Action のテンプレート

```typescript
'use server';

import { z } from 'zod';
import { revalidatePath } from 'next/cache';
import { findTodoById, toggleTodoInStore } from '@/lib/todo-store';

const ToggleInput = z.object({
  todoId: z.string().min(1),
});

type ToggleResult =
  | { ok: true }
  | { ok: false; error: string };

export async function toggleTodo(formData: FormData): Promise<ToggleResult> {
  const parsed = ToggleInput.safeParse({
    todoId: formData.get('todoId'),
  });
  if (!parsed.success) {
    return { ok: false, error: '入力が不正です' };
  }

  const todo = findTodoById(parsed.data.todoId);
  if (todo === null) {
    return { ok: false, error: '指定された TODO が見つかりません' };
  }

  toggleTodoInStore(todo.id);
  revalidatePath('/todos');
  return { ok: true };
}
```

## Zod スキーマを型のソースにする

```typescript
const CreateTodoInput = z.object({
  title: z.string().min(1).max(200),
  dueDate: z.coerce.date().nullable(),
});

// type は z.infer で導出する。手で書かない。
type CreateTodoInput = z.infer<typeof CreateTodoInput>;
```

## FormData の扱い

`formData.get('x')` は `FormDataEntryValue | null` を返す。Zod に渡す時は `safeParse` に任せる。

```typescript
const parsed = CreateTodoInput.safeParse({
  title: formData.get('title'),
  dueDate: formData.get('dueDate'),  // string → Date は z.coerce.date() で吸収
});
```

`formData.get()` をそのまま `as string` するのは禁止 (検証されない)。

## エラーメッセージ

- ユーザーに見せるメッセージは **日本語**
- 技術的詳細は含めない (「スタックトレース」「NullPointerException」等)
- 簡潔で、次にユーザーが取るべきアクションが分かること

```typescript
// ✓
return { ok: false, error: '指定された TODO が見つかりません' };

// ✗ ユーザーには意味不明
return { ok: false, error: 'PrismaClientKnownRequestError: P2025' };
```

## 認証が必要な Server Action

ログイン必須の処理は先頭で session チェックを行う。

```typescript
export async function deleteTodo(formData: FormData): Promise<Result> {
  const session = await getSession();
  if (session === null) {
    return { ok: false, error: 'ログインしてください' };
  }
  // ...
}
```

## redirect() について

`redirect('/some-path')` は Next.js の特殊関数で、内部的に特殊エラーを throw する。
try-catch で囲むと動かないので注意。

```typescript
import { redirect } from 'next/navigation';

export async function createAndRedirect(formData: FormData) {
  const id = createTodoInStore(parsed.data);
  revalidatePath('/todos');
  redirect(`/todos/${id}`);  // ← ここで throw される (正常挙動)
}
```

## テスト

- Server Action は通常の関数として直接呼び出してテストできる
- `next/cache` はモックする

```typescript
import { vi } from 'vitest';
import { toggleTodo } from './actions';

vi.mock('next/cache', () => ({
  revalidatePath: vi.fn(),
}));

describe('toggleTodo', () => {
  it('R-4: 完了状態を切り替えると revalidatePath が呼ばれる', async () => {
    const formData = new FormData();
    formData.append('todoId', 'a');

    const result = await toggleTodo(formData);

    expect(result).toEqual({ ok: true });
    expect(revalidatePath).toHaveBeenCalledWith('/todos');
  });

  it('todoId が空のとき ok: false を返す', async () => {
    const formData = new FormData();
    formData.append('todoId', '');

    const result = await toggleTodo(formData);

    expect(result).toEqual({ ok: false, error: '入力が不正です' });
  });
});
```

## 禁止事項

- `formData.get('x') as string` (検証されない)
- try-catch で業務エラーを捕捉する (discriminated union で返す)
- `any` / `unknown` を戻り値の型に使う
- 戻り値の型を省略する (必ず明示)
- revalidatePath を忘れる (mutation は再検証必須)
- 複数のルートに影響するのに `revalidatePath` を 1 個しか呼ばない
