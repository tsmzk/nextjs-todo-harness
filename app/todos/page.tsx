// ============================================================================
// TODO 一覧ページ (RSC)
// ----------------------------------------------------------------------------
// データ取得と描画のみ。ユーザー操作 (完了トグル、削除) は子の Client
// Component に委譲する。
// ============================================================================
import dayjs from 'dayjs';
import { getAllTodos } from '@/lib/todo-store';
import { NewTodoForm } from '@/components/NewTodoForm';
import { TodoActions } from '@/components/TodoActions';

export default function TodosPage() {
  const todos = getAllTodos();

  return (
    <main>
      <h1>TODO</h1>

      <NewTodoForm />

      {todos.length === 0 ? (
        <p className="empty">まだ TODO がありません。最初の 1 件を追加してください。</p>
      ) : (
        <ul aria-label="TODO 一覧">
          {todos.map((todo) => (
            <li key={todo.id} className={todo.completed ? 'completed' : ''}>
              <span className="title">{todo.title}</span>
              {todo.dueDate !== null && (
                <span className="due-date">期日 {dayjs(todo.dueDate).format('YYYY-MM-DD')}</span>
              )}
              <TodoActions todoId={todo.id} completed={todo.completed} />
            </li>
          ))}
        </ul>
      )}
    </main>
  );
}
