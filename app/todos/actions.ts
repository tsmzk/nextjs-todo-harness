'use server';

import { revalidatePath } from 'next/cache';
import { z } from 'zod';
import {
  createTodo,
  findTodoById,
  removeTodoFromStore,
  toggleTodoInStore,
} from '@/lib/todo-store';

// ----------------------------------------------------------------------------
// 共通の戻り値型 (discriminated union)
// ----------------------------------------------------------------------------

type ActionResult =
  | { ok: true }
  | { ok: false; error: string };

// ----------------------------------------------------------------------------
// createTodo
// ----------------------------------------------------------------------------

const CreateTodoInput = z.object({
  title: z.string().min(1, 'タイトルを入力してください').max(200),
  dueDate: z
    .string()
    .optional()
    .transform((v) => (v && v.length > 0 ? new Date(v) : null)),
});

export async function createTodoAction(formData: FormData): Promise<ActionResult> {
  const parsed = CreateTodoInput.safeParse({
    title: formData.get('title'),
    dueDate: formData.get('dueDate'),
  });
  if (!parsed.success) {
    return { ok: false, error: parsed.error.issues[0]?.message ?? '入力が不正です' };
  }

  createTodo({
    title: parsed.data.title,
    dueDate: parsed.data.dueDate,
  });

  revalidatePath('/todos');
  return { ok: true };
}

// ----------------------------------------------------------------------------
// toggleTodo
// ----------------------------------------------------------------------------

const ToggleInput = z.object({
  todoId: z.string().min(1),
});

export async function toggleTodoAction(formData: FormData): Promise<ActionResult> {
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

// ----------------------------------------------------------------------------
// removeTodo
// ----------------------------------------------------------------------------

const RemoveInput = z.object({
  todoId: z.string().min(1),
});

export async function removeTodoAction(formData: FormData): Promise<ActionResult> {
  const parsed = RemoveInput.safeParse({
    todoId: formData.get('todoId'),
  });
  if (!parsed.success) {
    return { ok: false, error: '入力が不正です' };
  }

  const removed = removeTodoFromStore(parsed.data.todoId);
  if (!removed) {
    return { ok: false, error: '指定された TODO が見つかりません' };
  }

  revalidatePath('/todos');
  return { ok: true };
}
