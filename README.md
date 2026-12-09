# lowflame

A tiny Claude Code plugin for people who keep running out of tokens.

Every session starts with just seven short working rules and your project state from `.claude/STATE.md` (about 300–500 tokens). Run `/checkpoint` to save where you are, then `/clear`: the next session picks up the state automatically. Sessions stay short, and Claude still remembers what matters.

No MCP server, no dependencies: one bash hook and one slash command.

## Install
```
claude plugin marketplace add cpprograming/lowflame
claude plugin install lowflame@lowflame
```
Works on macOS, Linux and Windows. On Windows the hook uses Git Bash, which Claude Code already requires.

## How to use it
1. Work as usual.
2. When a piece of work is done: `/checkpoint`. Claude rewrites `.claude/STATE.md` in at most 30 lines: Goal, Decisions, Open, Next step.
3. `/clear`. The next session loads the state automatically (capped at 40 lines).

Durable facts (paths, names, preferences) belong in your project's `CLAUDE.md` or in memory, not in the state file.

## What else eats your tokens
- **Long sessions.** Every message re-reads the whole conversation. That is what `/checkpoint` + `/clear` fixes.
- **Plugins, skills and connectors you don't use.** Each one sits in the context of every session, used or not. Check `claude plugin list`, and turn off unused ones in claude.ai under Settings → Plugins / Connectors.
- **Other plugins' session-start hooks** that inject long instructions, and multi-round workflows (design doc, plan, reviews, subagents).
- **Model choice.** Use a smaller model (e.g. Sonnet) for routine work.

## Customize the rules
The rules live at the top of `hooks/session-start`. Keep them short: they load into every session.

## Test
```
bash tests/session-start.test.sh
```

## License
MIT
