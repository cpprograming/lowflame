---
description: Save the project state to .claude/STATE.md so you can /clear without losing context
---
**Rewrite** `.claude/STATE.md` in the project (do not append), at most 30 lines, with exactly these sections:

## Goal
## Decisions
## Open
## Next step

Write it in the language the user works in. Keep only what a new session needs to continue: no history, no finished items, no code snippets. Remove finished items from "Open". Durable facts (paths, names, preferences) belong in CLAUDE.md or memory, not here.

Then reply with exactly one line: "State saved. Now run `/clear`."
