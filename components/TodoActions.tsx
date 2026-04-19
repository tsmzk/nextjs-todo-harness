'use client';

import { useTransition } from 'react';
import { removeTodoAction, toggleTodoAction } from '@/app/todos/actions';

type Props = {
  todoId: string;
  completed: boolean;
};

export function TodoActions({ todoId, completed }: Props) {
  const [isPending, startTransition] = useTransition();

  const handleToggle = () => {
    startTransition(async () => {
      const formData = new FormData();
      formData.append('todoId', todoId);
      await toggleTodoAction(formData);
    });
  };

  const handleRemove = () => {
    startTransition(async () => {
      const formData = new FormData();
      formData.append('todoId', todoId);
      await removeTodoAction(formData);
    });
  };

  return (
    <>
      <button type="button" onClick={handleToggle} disabled={isPending}>
        {completed ? '戻す' : '完了'}
      </button>
      <button type="button" onClick={handleRemove} disabled={isPending} aria-label="削除">
        削除
      </button>
    </>
  );
}
