#!/usr/bin/env bash
# Plain-asserts test for hooks/context-check. Run: bash tests/context-check.test.sh
hook="$(cd "$(dirname "$0")/.." && pwd)/hooks/context-check"
dir="${TMPDIR:-/tmp}/lowflame ctx test"
fails=0
check() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; fails=$((fails+1)); fi; }
usage() { printf '{"type":"assistant","message":{"usage":{"input_tokens":%s,"cache_creation_input_tokens":%s,"cache_read_input_tokens":%s,"output_tokens":9}}}\n' "$1" "$2" "$3"; }
export TMPDIR="$dir/tmp"   # marker files per session land here
run() { printf '{"session_id":"%s","transcript_path":"%s","hook_event_name":"UserPromptSubmit","prompt":"hi"}' "${sid:-s1}" "$1" | bash "$hook"; }

rm -rf "$dir"; mkdir -p "$dir/tmp"
t="$dir/t.jsonl"

{ usage 4 10 5000; echo '{"type":"user"}'; } > "$t"
out="$(run "$t")"; code=$?
check 'small: exit 0' '[ $code -eq 0 ]'
check 'small: silent' '[ -z "$out" ]'

{ usage 4 10 5000; usage 4 11 155161; echo '{"type":"user","message":"no usage here"}'; } > "$t"
out="$(run "$t")"
check 'large: asks to save STATE.md' '[[ $out == *"rewrite .claude/STATE.md"* ]]'
check 'large: uses last usage (155k)' '[[ $out == *155k* ]]'
check 'large: valid-looking JSON' '[[ $out == "{"*"}" && $out == *systemMessage* && $out == *additionalContext* ]]'
check 'large: valid JSON' 'printf "%s" "$out" | py -c "import json,sys; json.load(sys.stdin)" 2>/dev/null || printf "%s" "$out" | python3 -c "import json,sys; json.load(sys.stdin)"'

out="$(run "$t")"
check 'same size again: only /clear reminder' '[[ $out == *"saved at ~155k"* && $out != *"rewrite .claude"* ]]'

usage 4 11 170000 >> "$t"
out="$(run "$t")"
check '+15k: still only reminder' '[[ $out != *"rewrite .claude"* ]]'

usage 4 11 176000 >> "$t"
out="$(run "$t")"
check '+20k: saves again' '[[ $out == *"rewrite .claude"* && $out == *176k* ]]'

out="$(sid=s2 run "$t")"
check 'other session: saves on its own' '[[ $out == *"rewrite .claude"* ]]'

out="$(LOWFLAME_WARN_TOKENS=200000 run "$t")"
check 'custom threshold: silent' '[ -z "$out" ]'

out="$(run "$dir/missing.jsonl")"; code=$?
check 'missing transcript: silent, exit 0' '[ $code -eq 0 ] && [ -z "$out" ]'

out="$(printf 'not json' | bash "$hook")"; code=$?
check 'garbage stdin: silent, exit 0' '[ $code -eq 0 ] && [ -z "$out" ]'

if command -v cygpath >/dev/null; then
  w="$(cygpath -w "$t")"; w="${w//\\/\\\\}"   # JSON-escaped Windows path
  out="$(sid=w run "$w")"
  check 'windows path in JSON' '[[ $out == *176k* ]]'
fi

rm -rf "$dir"
if [ $fails -gt 0 ]; then echo "$fails FAIL"; exit 1; else echo 'all ok'; fi
