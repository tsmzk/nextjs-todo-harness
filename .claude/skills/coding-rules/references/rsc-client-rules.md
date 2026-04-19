# RSC / Client Component 境界ルール

## 原則: デフォルトは RSC

Next.js 15 App Router では、何も指定しなければコンポーネントは **Server Component (RSC)** として描画される。
`'use client'` を付けるのは「どうしても必要な時だけ」。

## `'use client'` を付けるべき場合

以下のいずれかに該当するとき:

1. **イベントハンドラ** (`onClick`, `onChange`, `onSubmit` など) を使う
2. **React Hooks** (`useState`, `useEffect`, `useRef` など) を使う
3. **ブラウザ API** (`window`, `document`, `localStorage` など) を使う
4. **Client 側でしか動かないライブラリ** (古い UI ライブラリ等) を使う

## `'use client'` を付けない場合

- データフェッチするだけ (`async` コンポーネント)
- propsを受け取って描画するだけ
- 子コンポーネントに `<Suspense>` や `children` を渡すだけ

## Client Component は葉に近いほど良い

悪い例:

```tsx
// ✗ ページ全体が Client になる
'use client';

export default function TodosPage() {
  const [todos, setTodos] = useState<Todo[]>([]);
  // fetch in useEffect...
  return <TodoList todos={todos} />;
}
```

良い例:

```tsx
// ✓ ページは RSC、ボタンだけ Client
export default async function TodosPage() {
  const todos = await loadTodos();
  return <TodoList todos={todos} />;  // ← RSC
}

// TodoList は RSC のまま
function TodoList({ todos }: { todos: Todo[] }) {
  return todos.map(todo => (
    <li key={todo.id}>
      {todo.title}
      <ToggleButton todoId={todo.id} />  {/* ← この葉だけ Client */}
    </li>
  ));
}

// ToggleButton.tsx
'use client';
export function ToggleButton({ todoId }: { todoId: string }) {
  // イベントハンドラがあるので Client
}
```

## props のシリアライズ制約

RSC から Client Component に渡す props は **シリアライズ可能** でなければならない。

### 渡せるもの

- プリミティブ (string, number, boolean, null, undefined)
- Date (自動でシリアライズされる)
- プレーンオブジェクトとその配列
- JSX を含む React Server Component の出力 (`children` prop として)

### 渡せないもの

- 関数 (event handler を除く)
- class インスタンス
- Map, Set, Symbol
- 循環参照のあるオブジェクト

### 関数を渡したいとき

Server Action は関数だが、RSC → Client に渡せる (Next.js が特別扱いする)。

```tsx
// ✓ OK: Server Action は props で渡せる
import { toggleTodo } from './actions';

export default async function TodosPage() {
  return <ToggleButton onToggle={toggleTodo} />;  // Server Action なので OK
}

'use client';
export function ToggleButton({ onToggle }: { onToggle: (formData: FormData) => Promise<Result> }) {
  return <form action={onToggle}>...</form>;
}
```

通常の Client 関数を RSC から渡すことはできない (RSC では関数を作れないので自然に阻止される)。

## Server Action の呼び出し方

### フォームから呼ぶ (推奨)

```tsx
<form action={toggleTodo}>
  <input type="hidden" name="todoId" value={todo.id} />
  <button type="submit">完了</button>
</form>
```

### JS から呼ぶ (Client Component 内)

```tsx
'use client';

export function ToggleButton({ todoId }: { todoId: string }) {
  const handleClick = async () => {
    const formData = new FormData();
    formData.append('todoId', todoId);
    const result = await toggleTodo(formData);
    // result で成功/失敗を分岐
  };
  return <button onClick={handleClick}>完了</button>;
}
```

## useFormStatus / useFormState

Client Component 内で Server Action の保留状態を扱うときに使う。

```tsx
'use client';
import { useFormStatus } from 'react-dom';

function SubmitButton() {
  const { pending } = useFormStatus();
  return <button disabled={pending}>{pending ? '送信中...' : '完了'}</button>;
}
```

## 境界で起きがちなバグ

### バグ: Client でデータフェッチしてしまう

```tsx
// ✗ Client から直接 DB アクセスしようとする
'use client';
import { loadTodos } from '@/lib/todo-store';

export function TodoList() {
  const [todos, setTodos] = useState<Todo[]>([]);
  useEffect(() => {
    setTodos(loadTodos());  // ← Client では動かない
  }, []);
}
```

→ RSC に戻してサーバ側で fetch する。

### バグ: RSC から onClick を渡そうとする

```tsx
// ✗ 通常関数を Client に渡せない
export default function TodosPage() {
  return <button onClick={() => console.log('hi')}>click</button>;
  //      ^ このボタンは Client でないとダメ、そしてこの onClick は Server 側の関数なので渡せない
}
```

→ ボタンを含むコンポーネントを Client 化し、イベントハンドラは Client 側で定義する。

## ディレクトリ命名の慣習

必須ではないが、本プロジェクトでは以下を推奨:

- `components/Xxx.tsx` — RSC / Client どちらでも可 (冒頭の `'use client'` で判定)
- `components/Xxx.client.tsx` — 明示的に Client Component とすることを示したいとき
- 混乱しそうな場合は積極的に `.client.tsx` サフィックスをつける
