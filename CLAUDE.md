# flow-state sandbox

A throwaway repo for testing the flow-state plugin end to end.

## Commands

Run every command from the repo root.

- Install: `npm ci` (it also activates the git hooks)
- Format: `npm run format`
- Check before you push: `npm run format:check && npm run lint && npm run typecheck && npm test`

The git hooks run the same checks. CI runs them again on every PR.

## Docs

- Read `docs/CODING_STANDARDS.md` before you write or review code.
- Read `GLOSSARY.md` for the domain terms, when it exists.
- Read `docs/adr/` before you change a decision it records, when it exists.

## Never

- Commit through the git hooks. Never pass `--no-verify`.
- Write Conventional Commit messages. Allowed types: feat, fix, docs, style, refactor, perf, test, build, ci, chore, revert.
- Change dependencies only with npm, so `package-lock.json` stays in step.
