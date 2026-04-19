# エラーハンドリングポリシー

## 原則

- **フレームワーク境界まで伝播させる** — Next.js が Error Boundary で受け取る前提
- **握りつぶさない** — `try { ... } catch { /* noop */ }` は最悪の逃げ修正
- **ログで終わらせない** — エラーが起きたことを呼び出し側に伝える

## 層ごとのルール

### `lib/` (ビジネスロジック・データアクセス)

**try-catch は禁止**。エラーは呼び出し元に伝播させる。

```typescript
// ✗ 悪い例
export function loadTodos(): Todo[] {
  try {
    return readFromStore();
  } catch (e) {
    console.error(e);
    return [];  // ← 失敗したのに空配列を返してしまう
  }
}

// ✓ 良い例
export function loadTodos(): Todo[] {
  return readFromStore();  // エラーはそのまま伝播
}
```

例外的に try-catch を使える唯一のケース: **外部リソースのリトライ**や**明確な変換**が必要なとき。
その場合も、最終的には別のエラーとして throw し直す。

```typescript
// ✓ OK: 外部 API の Network Error を独自エラーにラップして rethrow する場合のみ
export async function fetchRemoteTodos(): Promise<Todo[]> {
  try {
    return await apiClient.get('/todos');
  } catch (e) {
    if (e instanceof NetworkError) {
      throw new RemoteTodoUnavailableError('remote todo service is unavailable', { cause: e });
    }
    throw e;  // 想定外はそのまま
  }
}
```

### `app/**/actions.ts` (Server Action)

**try-catch は禁止**。Zod 検証失敗も業務エラーも、戻り値の discriminated union で表現する。

```typescript
// ✓ 良い例
'use server';

import { z } from 'zod';
import { revalidatePath } from 'next/cache';

const ToggleInput = z.object({
  todoId: z.string().min(1),
});

type Result =
  | { ok: true }
  | { ok: false; error: string };

export async function toggleTodo(formData: FormData): Promise<Result> {
  const parsed = ToggleInput.safeParse({
    todoId: formData.get('todoId'),
  });
  if (!parsed.success) {
    return { ok: false, error: '入力が不正です' };
  }

  // ビジネス処理中のエラーは伝播させ、Next.js の error.tsx で拾う方針
  // ただし、ユーザーに出す業務エラーは明示的に { ok: false } で返す
  const todo = findTodoById(parsed.data.todoId);
  if (todo === null) {
    return { ok: false, error: '指定された TODO が見つかりません' };
  }

  toggleTodoInStore(todo.id);
  revalidatePath('/todos');
  return { ok: true };
}
```

### `app/**/route.ts` (Route Handler)

HTTP ステータスコードで表現する。`try-catch` は fallback 的に最上位のみ可。

```typescript
export async function GET(request: Request) {
  const todos = loadTodos();  // エラーはそのまま 500 になる
  return Response.json({ todos });
}
```

### `app/**/page.tsx` (RSC)

エラーは throw しっぱなしで OK。Next.js の `error.tsx` が捕捉する。

```typescript
// ✓ 良い例
export default async function Page() {
  const todos = await loadTodos();  // ここで throw しても error.tsx が受ける
  return <TodoList todos={todos} />;
}
```

### Client Component

- **fetch や mutation の失敗**: try-catch で捕捉し、UI に表示する
- **未捕捉エラー**: error boundary で受ける

```typescript
'use client';

export function ToggleButton({ todoId }: { todoId: string }) {
  const [error, setError] = useState<string | null>(null);

  const handleClick = async () => {
    const formData = new FormData();
    formData.append('todoId', todoId);
    const result = await toggleTodo(formData);
    if (!result.ok) {
      setError(result.error);
    }
  };

  // ...
}
```

## "握りつぶし" の検知

`scripts/check-escape-fixes.sh` が以下を検知:

- `lib/` 内の `try {`
- `app/**/actions.ts` 内の `try {`

これらが検出されたら、以下のいずれかで対処:

1. try-catch を削除し、エラーを伝播させる
2. 本当に例外的変換が必要なら、コミットメッセージに理由を書いた上で、コメントで根拠を記述する (レビューで議論)

## エラー型

- 固有のエラーは `Error` を継承したクラスを作る
- `cause` オプションで元のエラーを保持する

```typescript
export class TodoNotFoundError extends Error {
  constructor(public readonly todoId: string, options?: ErrorOptions) {
    super(`Todo not found: ${todoId}`, options);
    this.name = 'TodoNotFoundError';
  }
}
```

使う側:

```typescript
throw new TodoNotFoundError(id);
// later:
if (e instanceof TodoNotFoundError) {
  // handle
}
```
