---
description: Save the project state to .claude/STATE.md so you can /clear without losing context
---
**Rewrite** `.claude/STATE.md` in the project you are actually working on (do not append) – this may be another folder than the session's start folder, at most 30 lines, with exactly these sections:

## Goal
## Decisions
## Open
## Next step

Write it in the language the user works in. Keep only what a new session needs to continue: no history, no finished items, no code snippets. Remove finished items from "Open". Durable facts (paths, names, preferences) belong in CLAUDE.md or memory, not here.

If that project is not the start folder, also write its STATE.md's absolute path as the only line of `.claude/lowflame-state-path` in the start folder, so the state is found again after `/clear`. If it is the start folder, delete that file if it exists.

Then reply with exactly one line: "State saved. Now run `/clear`."
