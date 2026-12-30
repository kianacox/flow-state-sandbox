import { describe, expect, it } from "vitest";
import { addTodo, toggleTodo } from "./todos";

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
