// ============================================================================
// TODO インメモリストア
// ----------------------------------------------------------------------------
// プロセス内の module 変数として TODO 一覧を保持する最小実装。
// 開発サーバを再起動するとデータは消える。永続化が必要になったら
// このファイルを DB アクセスに差し替える。
//
// 重要:
// - この module の export 関数は「副作用あり」のものを明示的に命名する
//   (create / toggle / remove など)
// - 純粋な検索・変換ロジックは `lib/todo-sort.ts` 等に分離する
// ============================================================================
import { randomUUID } from 'node:crypto';
import dayjs from 'dayjs';

export type Todo = {
  readonly id: string;
  readonly title: string;
  readonly completed: boolean;
  readonly dueDate: Date | null;
  readonly completedAt: Date | null;
  readonly createdAt: Date;
};

// module スコープの Map。プロセス内でのみ保持される。
const store = new Map<string, Todo>();

// ---- 検索 ------------------------------------------------------------------

export function findTodoById(id: string): Todo | null {
  return store.get(id) ?? null;
}

export function getAllTodos(): readonly Todo[] {
  return Array.from(store.values());
}

// ---- mutation --------------------------------------------------------------

type CreateTodoInput = {
  title: string;
  dueDate: Date | null;
};

export function createTodo(input: CreateTodoInput): Todo {
  const now = dayjs().toDate();
  const todo: Todo = {
    id: randomUUID(),
    title: input.title,
    completed: false,
    dueDate: input.dueDate,
    completedAt: null,
    createdAt: now,
  };
  store.set(todo.id, todo);
  return todo;
}

export function toggleTodoInStore(id: string): Todo | null {
  const existing = store.get(id);
  if (existing === undefined) return null;

  const nowCompleted = !existing.completed;
  const updated: Todo = {
    ...existing,
    completed: nowCompleted,
    completedAt: nowCompleted ? dayjs().toDate() : null,
  };
  store.set(id, updated);
  return updated;
}

export function removeTodoFromStore(id: string): boolean {
  return store.delete(id);
}

// ---- テスト用 --------------------------------------------------------------

/**
 * テストでのみ使う。プロダクションコードから呼ばない。
 * store の中身をリセットする。
 */
export function _resetStoreForTest(): void {
  store.clear();
}
