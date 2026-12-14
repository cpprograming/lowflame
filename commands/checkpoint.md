---
description: Save the project state to .claude/STATE.md so you can /clear without losing context
---
**Rewrite** `.claude/STATE.md` in the project you are actually working on (do not append) – this may be another folder than the session's start folder, at most 30 lines, with exactly these sections:

## Goal
## Decisions
## Open
## Next step

Write it in the language the user works in. Keep only what a new session needs to continue: no history, no finished items, no code snippets. Remove finished items from "Open". Durable facts (paths, names, preferences) belong in CLAUDE.md or memory, not here.

Then point this session at it, so the right state comes back after `/clear` even when other sessions share the start folder: get the session id with `echo "${CLAUDE_CODE_HOST_SESSION_ID:-$CLAUDE_PID}"` and write that STATE.md's absolute path as the only line of `.claude/lowflame/session-<id>` in the start folder (create the folder). Skip this if the id is empty.

Then reply with exactly one line: "State saved. Now run `/clear`."
