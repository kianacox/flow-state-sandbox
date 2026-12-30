import { describe, expect, it } from "vitest";
import { addTodo, type DueDate, parseDueDate, setDueDate, toggleTodo } from "./todos";

function checkedDueDate(text: string): DueDate {
  const parsed = parseDueDate(text);
  if (!parsed.ok) throw new Error(`Test due date is invalid: ${text}`);
  return parsed.dueDate;
}

describe("todos", () => {
  it("adds a todo with the next id", () => {
    expect(addTodo([{ id: 1, title: "a", done: false }], "b")).toEqual([
      { id: 1, title: "a", done: false },
      { id: 2, title: "b", done: false },
    ]);
  });

  it("toggles a todo", () => {
    expect(toggleTodo([{ id: 1, title: "a", done: false }], 1)[0].done).toBe(true);
  });
});

describe("parseDueDate", () => {
  it("accepts a real calendar day", () => {
    expect(parseDueDate("2027-01-02")).toEqual({ ok: true, dueDate: "2027-01-02" });
  });

  it("rejects a day that does not exist", () => {
    expect(parseDueDate("2027-02-31")).toEqual({ ok: false, error: "invalid-due-date" });
  });

  it.each(["2/1/2027", "tomorrow", ""])("rejects %j, which is not YYYY-MM-DD", (text) => {
    expect(parseDueDate(text)).toEqual({ ok: false, error: "invalid-due-date" });
  });
});

describe("due dates on todos", () => {
  it("adds a todo with a due date, even one that has passed", () => {
    expect(addTodo([], "a", checkedDueDate("2001-01-02"))).toStrictEqual([
      { id: 1, title: "a", done: false, dueDate: "2001-01-02" },
    ]);
  });

  it("adds a todo without a due date", () => {
    expect(addTodo([], "a")).toStrictEqual([{ id: 1, title: "a", done: false }]);
  });

  it("adds a due date to the todo with the given id only", () => {
    const todos = addTodo(addTodo([], "a"), "b");
    expect(setDueDate(todos, 2, checkedDueDate("2027-01-02"))).toStrictEqual([
      { id: 1, title: "a", done: false },
      { id: 2, title: "b", done: false, dueDate: "2027-01-02" },
    ]);
  });

  it("changes a due date without changing the original list", () => {
    const todos = addTodo([], "a", checkedDueDate("2027-01-02"));
    expect(setDueDate(todos, 1, checkedDueDate("2027-01-09"))[0].dueDate).toBe("2027-01-09");
    expect(todos[0].dueDate).toBe("2027-01-02");
  });

  it("changes nothing when the id is unknown", () => {
    const todos = addTodo([], "a", checkedDueDate("2027-01-02"));
    expect(setDueDate(todos, 99, checkedDueDate("2027-01-09"))).toStrictEqual(todos);
  });

  it("removes a due date without changing the original list", () => {
    const todos = addTodo([], "a", checkedDueDate("2027-01-02"));
    expect(setDueDate(todos, 1, undefined)).toStrictEqual([{ id: 1, title: "a", done: false }]);
    expect(todos[0].dueDate).toBe("2027-01-02");
  });

  it("keeps the due date when a todo is ticked and unticked", () => {
    const todos = addTodo([], "a", checkedDueDate("2027-01-02"));
    const ticked = toggleTodo(todos, 1);
    expect(ticked[0]).toStrictEqual({ id: 1, title: "a", done: true, dueDate: "2027-01-02" });
    expect(toggleTodo(ticked, 1)).toStrictEqual(todos);
  });
});
