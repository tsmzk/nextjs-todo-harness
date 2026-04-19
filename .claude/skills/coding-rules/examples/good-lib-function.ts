// ============================================================================
// lib/ の純粋関数の良い例
// ----------------------------------------------------------------------------
// ポイント:
// - 入力を受けて出力を返すだけ (副作用なし)
// - readonly で破壊的変更を防ぐ
// - early return でネスト浅く
// - try-catch を使わない
// - `any` / `!` non-null assertion を使わない
// - テストしやすい形 (dayjs に直接依存してよいが、Date.now() は禁止)
// ============================================================================
import dayjs from 'dayjs';

export type Todo = {
  readonly id: string;
  readonly title: string;
  readonly completed: boolean;
  readonly dueDate: Date | null;
  readonly completedAt: Date | null;
};

export type GroupedTodos = {
  readonly pending: readonly Todo[];
  readonly completed: readonly Todo[];
};

/**
 * TODO 一覧を未完了/完了でグループ化し、それぞれを適切に並べ替える。
 *
 * - 未完了: 期日の近い順。期日 null は末尾に集約。
 * - 完了: 完了時刻の新しい順。completedAt null は (不整合だが) 末尾。
 */
export function sortAndGroupTodos(todos: readonly Todo[]): GroupedTodos {
  const pending = todos.filter((t) => !t.completed);
  const completed = todos.filter((t) => t.completed);

  return {
    pending: [...pending].sort(comparePendingByDueDate),
    completed: [...completed].sort(compareCompletedByCompletedAt),
  };
}

function comparePendingByDueDate(a: Todo, b: Todo): number {
  // 期日なしは末尾へ
  if (a.dueDate === null && b.dueDate === null) return compareByIdAsc(a, b);
  if (a.dueDate === null) return 1;
  if (b.dueDate === null) return -1;

  const diff = dayjs(a.dueDate).valueOf() - dayjs(b.dueDate).valueOf();
  if (diff !== 0) return diff;

  // 同時刻のときは id 昇順で安定化
  return compareByIdAsc(a, b);
}

function compareCompletedByCompletedAt(a: Todo, b: Todo): number {
  // completedAt なしは (不整合だが) 末尾へ
  if (a.completedAt === null && b.completedAt === null) return compareByIdAsc(a, b);
  if (a.completedAt === null) return 1;
  if (b.completedAt === null) return -1;

  // 新しい順なので b - a
  const diff = dayjs(b.completedAt).valueOf() - dayjs(a.completedAt).valueOf();
  if (diff !== 0) return diff;

  return compareByIdAsc(a, b);
}

function compareByIdAsc(a: Todo, b: Todo): number {
  if (a.id < b.id) return -1;
  if (a.id > b.id) return 1;
  return 0;
}
