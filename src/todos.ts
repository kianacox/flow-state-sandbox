declare const checked: unique symbol;

export type DueDate = string & { readonly [checked]: "DueDate" };

export type ParsedDueDate =
  { ok: true; dueDate: DueDate } | { ok: false; error: "invalid-due-date" };

export type Todo = { id: number; title: string; done: boolean; dueDate?: DueDate };

export function parseDueDate(text: string): ParsedDueDate {
  if (!isCalendarDay(text)) return { ok: false, error: "invalid-due-date" };
  return { ok: true, dueDate: text as DueDate };
}

export function addTodo(todos: Todo[], title: string, dueDate?: DueDate): Todo[] {
  const id = todos.reduce((max, todo) => Math.max(max, todo.id), 0) + 1;
  return [...todos, withDueDate({ id, title, done: false }, dueDate)];
}

export function toggleTodo(todos: Todo[], id: number): Todo[] {
  return todos.map((todo) => (todo.id === id ? { ...todo, done: !todo.done } : todo));
}

export function setDueDate(todos: Todo[], id: number, dueDate: DueDate | undefined): Todo[] {
  return todos.map((todo) => (todo.id === id ? withDueDate(todo, dueDate) : todo));
}

function withDueDate(todo: Todo, dueDate: DueDate | undefined): Todo {
  if (dueDate) return { ...todo, dueDate };
  const undated = { ...todo };
  delete undated.dueDate;
  return undated;
}

function isCalendarDay(text: string): boolean {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(text)) return false;
  const midnightUtc = new Date(`${text}T00:00:00Z`);
  return !Number.isNaN(midnightUtc.getTime()) && midnightUtc.toISOString().startsWith(text);
}
