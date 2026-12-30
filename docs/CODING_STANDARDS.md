# Coding standards

These are the judgement calls. The formatter, linter and type checker enforce the mechanical rules; their configs are the source of truth for those.

## Naming

- Name a function for what it returns or does to its input, not how it works: `addTodo`, not `reduceAndAppend`.

## Errors

- Return a typed result for expected failures. Throw only for programmer errors.

## Module boundaries

- Keep functions pure and small. Return new data; do not mutate the input.
- Test through the public functions in `src/`, not through internals.

## Comments

- Names, types and small functions carry the meaning. Write a comment only for a why the code cannot express.
