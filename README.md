# lowflame

A tiny Claude Code plugin for people who keep running out of tokens.

Every session starts with just seven short working rules and your project state from `.claude/STATE.md` (about 300–500 tokens). Run `/checkpoint` to save where you are, then `/clear`: the next session picks up the state automatically. Sessions stay short, and Claude still remembers what matters.

No MCP server, no dependencies: two bash hooks, one slash command and one bash script.

## Install
```
claude plugin marketplace add cpprograming/lowflame
claude plugin install lowflame@lowflame
```
Works on macOS, Linux and Windows. On Windows the hook uses Git Bash, which Claude Code already requires.

## How to use it
1. Work as usual.
2. When a piece of work is done: `/checkpoint`. Claude rewrites `.claude/STATE.md` in at most 30 lines: Goal, Decisions, Open, Next step. If you work on another project from the same folder, or several sessions share one folder, each session also gets its own pointer (`.claude/lowflame/session-<id>`), so after `/clear` it continues its own project, not the one another session saved last.
3. `/clear`. The next session loads the state automatically (capped at 40 lines).

Durable facts (paths, names, preferences) belong in your project's `CLAUDE.md` or in memory, not in the state file.

## Context warning and automatic state save
lowflame stays silent until your conversation gets big. Once the context passes 80,000 tokens, it tells Claude to rewrite `.claude/STATE.md` before answering, so you don't need `/checkpoint` (useful in the Claude desktop app, where `/checkpoint` isn't available). You see one line: `lowflame: context is ~95k tokens. Saving state to .claude/STATE.md, then type /clear.` After that, each prompt reminds you to `/clear`; once the context has grown by another 20,000 tokens, the state is saved again so it stays current.

Then just type `/clear`: the next session loads the state automatically. The state file is also reloaded after an automatic compaction.

**What lowflame can't do:** a plugin or hook cannot run `/clear` or reset the conversation itself; Claude Code offers no hook for that. Typing `/clear` stays your job. For a fully automatic reset, let Claude Code compact earlier instead, e.g. `"CLAUDE_AUTOCOMPACT_PCT_OVERRIDE": "50"` in `env` (a compaction summarizes rather than clears, so it saves less than `/clear`).

Claude Code treats files under `.claude/` as sensitive: depending on your permission mode you may be asked once to allow the write. In `claude -p` with `acceptEdits` the write is refused; auto mode allows it.

Change the thresholds with environment variables, for example in `~/.claude/settings.json`:
```json
{ "env": { "LOWFLAME_WARN_TOKENS": "60000", "LOWFLAME_RESAVE_TOKENS": "20000" } }
```

## Relay: long task lists in fresh sessions
A long to-do list in one session gets more expensive with every step. The relay runs each task in its own fresh `claude -p` session instead. Write a `TASKS.md` in your project root:
```
- [ ] Add a pause menu
- [ ] Write tests for the pause menu
```
Then run, in a terminal in the project root:
```
bash "$(ls -d ~/.claude/plugins/cache/lowflame/lowflame/*/ | sort -V | tail -n 1)bin/lowflame-relay" TASKS.md --permission-mode acceptEdits
```
For each open task `- [ ]` the relay starts a fresh session with the task and `.claude/STATE.md`, waits for it, and ticks it off (`- [x]`). Each session prints an updated state, which the relay saves to `.claude/STATE.md` for the next one. If a task fails, it becomes `- [!] … (failed: reason)` and the relay stops. Full session output goes to `.claude/relay.log`; the terminal shows one line per task.

Everything after the file name goes to `claude` (e.g. `--model sonnet`, `--permission-mode acceptEdits`). `claude -p` cannot ask for permission, so allow what the tasks need, e.g. `--allowedTools "Bash(npm test:*)"`. The relay runs in a terminal, not inside a Claude session; in the desktop app, use its terminal panel.

Note: `/checkpoint` is not available in the Claude desktop app; there, the automatic save above does the job, or ask Claude to rewrite `.claude/STATE.md` in the same format.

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
bash tests/context-check.test.sh
bash tests/relay.test.sh
```

## Support
lowflame is free and stays free. If it saves you tokens, you can support my work (lowflame, my game Lumenhollow and more) on [Patreon](https://www.patreon.com/c/cpprograming).

## License
MIT
