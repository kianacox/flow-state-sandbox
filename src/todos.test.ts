import { describe, expect, it } from "vitest";
import { addTodo, parseDueDate, toggleTodo } from "./todos";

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
