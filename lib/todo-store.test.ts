import { afterEach, describe, expect, it } from 'vitest';
import {
  _resetStoreForTest,
  createTodo,
  findTodoById,
  getAllTodos,
  removeTodoFromStore,
  toggleTodoInStore,
} from './todo-store';

describe('todo-store', () => {
  afterEach(() => {
    _resetStoreForTest();
  });

  it('createTodo は新規 TODO を追加して id と初期値を設定する', () => {
    const todo = createTodo({ title: '牛乳を買う', dueDate: null });

    expect(todo.id).toMatch(/^[0-9a-f-]{36}$/);
    expect(todo.title).toBe('牛乳を買う');
    expect(todo.completed).toBe(false);
    expect(todo.dueDate).toBeNull();
    expect(todo.completedAt).toBeNull();
  });

  it('getAllTodos は追加順に関わらず Map 内の全件を返す', () => {
    createTodo({ title: 'A', dueDate: null });
    createTodo({ title: 'B', dueDate: null });
    createTodo({ title: 'C', dueDate: null });

    const all = getAllTodos();

    expect(all).toHaveLength(3);
    expect(all.map((t) => t.title).sort()).toEqual(['A', 'B', 'C']);
  });

  it('findTodoById は存在する id で該当 TODO を返し、存在しない id で null を返す', () => {
    const todo = createTodo({ title: 'A', dueDate: null });

    expect(findTodoById(todo.id)?.title).toBe('A');
    expect(findTodoById('nonexistent-id')).toBeNull();
  });

  it('toggleTodoInStore は completed をトグルし、完了時に completedAt を記録する', () => {
    const todo = createTodo({ title: 'A', dueDate: null });

    const first = toggleTodoInStore(todo.id);
    expect(first?.completed).toBe(true);
    expect(first?.completedAt).not.toBeNull();

    const second = toggleTodoInStore(todo.id);
    expect(second?.completed).toBe(false);
    expect(second?.completedAt).toBeNull();
  });

  it('removeTodoFromStore は存在する TODO を削除して true を返す', () => {
    const todo = createTodo({ title: 'A', dueDate: null });

    expect(removeTodoFromStore(todo.id)).toBe(true);
    expect(findTodoById(todo.id)).toBeNull();
  });

  it('removeTodoFromStore は存在しない id のとき false を返す', () => {
    expect(removeTodoFromStore('nonexistent-id')).toBe(false);
  });
});
