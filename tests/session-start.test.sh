#!/usr/bin/env bash
# Plain-asserts test for hooks/session-start. Run: bash tests/session-start.test.sh
hook="$(cd "$(dirname "$0")/.." && pwd)/hooks/session-start"
dir="${TMPDIR:-/tmp}/lowflame test"
fails=0
check() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; fails=$((fails+1)); fi; }
write_state() { mkdir -p "$dir/.claude"; printf '%s\n' "$@" > "$dir/.claude/STATE.md"; }

rm -rf "$dir"; mkdir -p "$dir"
export CLAUDE_PROJECT_DIR="$dir"

out="$(bash "$hook")"; code=$?
check 'no state: exit 0' '[ $code -eq 0 ]'
check 'no state: rules' '[[ $out == *"working rules"* ]]'
check 'no state: no project state' '[[ $out != *"Project state"* ]]'

write_state $(seq -f 'line%g' 1 200)
out="$(bash "$hook")"
check 'long: line40 kept' '[[ $out == *$'"'"'\nline40\n'"'"'* ]]'
check 'long: line41 dropped' '[[ $out != *line41* ]]'
check 'long: truncation note' '[[ $out == *truncated* ]]'

write_state 'Größe ä ö ü 日本'
out="$(bash "$hook")"
check 'utf-8 passes through' '[[ $out == *"Größe ä ö ü 日本"* ]]'

printf 'crlf line\r\n' > "$dir/.claude/STATE.md"
out="$(bash "$hook")"
check 'CRLF stripped' '[[ $out != *$'"'"'\r'"'"'* && $out == *"crlf line"* ]]'

if command -v cygpath >/dev/null; then
  export CLAUDE_PROJECT_DIR="$(cygpath -w "$dir")"
  out="$(bash "$hook")"
  check 'windows-style path' '[[ $out == *"crlf line"* ]]'
fi

unset CLAUDE_PROJECT_DIR
out="$(cd "$dir" && bash "$hook")"
check 'fallback to PWD' '[[ $out == *"crlf line"* ]]'

export CLAUDE_PROJECT_DIR="$dir"
write_state $(for i in $(seq 40); do printf 'x%.0s' $(seq 40); echo; done)
out="$(bash "$hook")"
check "size < 2500 (${#out})" '[ ${#out} -lt 2500 ]'

other="${TMPDIR:-/tmp}/lowflame other"
rm -rf "$other"; mkdir -p "$other/.claude"
export CLAUDE_PROJECT_DIR="$dir"
write_state 'start state'
touch -d '2001-01-01' "$dir/.claude/STATE.md"
printf 'other state\n' > "$other/.claude/STATE.md"
printf '%s\n' "$other/.claude/STATE.md" > "$dir/.claude/lowflame-state-path"
out="$(bash "$hook")"
check 'pointer: newer other state wins' '[[ $out == *"other state"* && $out != *"start state"* ]]'
check 'pointer: names other project' '[[ $out == *"$other"* && $out == *IMPORTANT* ]]'
touch -d '2001-01-01' "$other/.claude/STATE.md"; touch "$dir/.claude/STATE.md"
out="$(bash "$hook")"
check 'pointer: older other state ignored' '[[ $out == *"start state"* && $out != *IMPORTANT* ]]'
rm -f "$dir/.claude/STATE.md"
out="$(bash "$hook")"
check 'pointer: used when start has no state' '[[ $out == *"other state"* ]]'
printf '%s\n' "$other/missing.md" > "$dir/.claude/lowflame-state-path"
out="$(bash "$hook")"; code=$?
check 'pointer: missing target ignored' '[ $code -eq 0 ] && [[ $out != *"Project state"* ]]'
rm -rf "$other"

rm -rf "$dir"
if [ $fails -gt 0 ]; then echo "$fails FAIL"; exit 1; else echo 'all ok'; fi
