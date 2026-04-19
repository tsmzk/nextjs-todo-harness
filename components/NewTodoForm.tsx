'use client';

import { useState, useTransition } from 'react';
import { createTodoAction } from '@/app/todos/actions';

export function NewTodoForm() {
  const [title, setTitle] = useState('');
  const [dueDate, setDueDate] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [isPending, startTransition] = useTransition();

  const handleSubmit = (formData: FormData) => {
    setError(null);
    startTransition(async () => {
      const result = await createTodoAction(formData);
      if (!result.ok) {
        setError(result.error);
        return;
      }
      setTitle('');
      setDueDate('');
    });
  };

  return (
    <>
      <form className="new-todo" action={handleSubmit}>
        <input
          type="text"
          name="title"
          placeholder="新しい TODO"
          value={title}
          onChange={(e) => setTitle(e.target.value)}
          disabled={isPending}
          aria-label="新しい TODO のタイトル"
        />
        <input
          type="date"
          name="dueDate"
          value={dueDate}
          onChange={(e) => setDueDate(e.target.value)}
          disabled={isPending}
          aria-label="期日"
        />
        <button type="submit" disabled={isPending || title.length === 0}>
          追加
        </button>
      </form>
      {error !== null && (
        <p role="alert" style={{ color: 'var(--color-danger)' }}>
          {error}
        </p>
      )}
    </>
  );
}
