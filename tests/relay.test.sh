#!/usr/bin/env bash
# Plain-asserts test for bin/lowflame-relay with a fake claude. Run: bash tests/relay.test.sh
relay="$(cd "$(dirname "$0")/.." && pwd)/bin/lowflame-relay"
dir="${TMPDIR:-/tmp}/lowflame relay test"
fails=0
check() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; fails=$((fails+1)); fi; }

rm -rf "$dir"; mkdir -p "$dir"; cd "$dir" || exit 1
cat > fake-claude <<'EOF'
#!/usr/bin/env bash
echo "args: $*" >> calls.txt
printf '<<<STATE\nstate %s\nSTATE>>>\n' "$(grep -c '^args:' calls.txt)"
case "$2" in *boom*) echo "RELAY: failed it exploded";; *) echo "work work"; echo "RELAY: done";; esac
EOF
export LOWFLAME_CLAUDE="$dir/fake-claude"

printf '# Tasks\n- [x] old\n- [ ] first\n- [ ] second\nnotes\n' > TASKS.md
out="$(bash "$relay" TASKS.md --model haiku)"; code=$?
check 'all done: exit 0' '[ $code -eq 0 ]'
check 'all done: both ticked' '[ "$(cat TASKS.md)" = "$(printf "# Tasks\n- [x] old\n- [x] first\n- [x] second\nnotes")" ]'
check 'one session per task' '[ "$(grep -c "^args:" calls.txt)" -eq 2 ]'
check 'extra args passed on' 'grep -q -- "--model haiku" calls.txt'
check 'summary line' '[[ $out == *"2 done, no open tasks left"* ]]'
check 'state saved by relay' '[ "$(cat .claude/STATE.md)" = "state 2" ]'
check 'state handed to next session' 'grep -q "^state 1" calls.txt'
check 'log written' 'grep -q "work work" .claude/relay.log'

printf -- '- [ ] ok one\r\n- [ ] boom\r\n- [ ] never\r\n' > TASKS.md
rm -f calls.txt
out="$(bash "$relay")"; code=$?
check 'failure: exit 1' '[ $code -eq 1 ]'
printf -- '- [x] ok one\r\n- [!] boom (failed: it exploded)\r\n- [ ] never\r\n' > want.md
check 'failure: marked, CRLF kept' 'cmp -s TASKS.md want.md'
check 'failure: stops' '[ "$(grep -c "^args:" calls.txt)" -eq 2 ]'

out="$(bash "$relay" missing.md 2>&1)"; code=$?
check 'missing file: exit 2' '[ $code -eq 2 ]'

cd /; rm -rf "$dir"
if [ $fails -gt 0 ]; then echo "$fails FAIL"; exit 1; else echo 'all ok'; fi
