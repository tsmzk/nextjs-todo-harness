// ============================================================================
// Server Action の良い例
// ----------------------------------------------------------------------------
// ポイント:
// - 'use server' ディレクティブ
// - Zod で入力検証
// - discriminated union で戻り値を表現
// - try-catch を使わない (lib/ にエラー伝播を任せる)
// - revalidatePath を mutation 後に呼ぶ
// - ユーザーに見せるエラーは日本語
// ============================================================================
'use server';

import { revalidatePath } from 'next/cache';
import { z } from 'zod';
import { findTodoById, toggleTodoInStore } from '@/lib/todo-store';

// Zod スキーマが型のソース。z.infer で型を導出する。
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
