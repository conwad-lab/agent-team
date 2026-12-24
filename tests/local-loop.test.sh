#!/usr/bin/env bash
# tests for bin/local/role-loop.sh's quota handling, with the loop's helpers faked under a temporary HOME (no Codex, no gh,
# no waiting). Run: bash tests/local-loop.test.sh
set -u
SKILL="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
fail=0; n=0
ok()  { n=$((n+1)); echo "ok $n - $1"; }
nok() { n=$((n+1)); fail=1; echo "not ok $n - $1"; }
check() { if eval "$2"; then ok "$1"; else nok "$1"; fi; }

export HOME="$T/home"; L="$HOME/agent-team-builds/local"
mkdir -p "$L/bin" "$L/state" "$L/logs" "$HOME/.config/agent-team"
CL="$T/repos/o-r/coder"; mkdir -p "$CL/.claude/skills" "$CL/.team/plans" "$CL/.team/backlog"
ln -s "$SKILL" "$CL/.claude/skills/agent-team"
git -C "$CL" init -q . 2>/dev/null; git -C "$CL" remote add origin git@github.com:o/r.git
printf -- '- **Test before commit:** `npm test`\n' > "$CL/AGENTS.md"
printf 'title: "Add a thing"\n' > "$CL/.team/backlog/012-add-thing.md"
printf 'codex-model: sol - s\n## Work order\n\nGoal: g\nProof: t.sh - bash t.sh\n\n## Risks\nn\n' > "$CL/.team/plans/012-add-thing.md"
export PROVIDER_WORK_DIR="$T/work"; mkdir -p "$PROVIDER_WORK_DIR"
printf '#!/bin/bash\nprintf "012\\tplanned\\n"\n' > "$L/bin/gate.sh"
printf 'print(0)\n' > "$L/bin/tokens-today.py"
printf '#!/bin/bash\necho "$*" >> "%s/alarms"\n' "$T" > "$L/bin/alarm.sh"
D2="$(date -d '+2 days' '+%b %d, %Y' 2>/dev/null || date -v+2d '+%b %d, %Y')"   # a named reset time inside the 8 day limit
cat > "$L/bin/role-codex.sh" <<R
#!/bin/bash
echo ran >> "$T/runs"
if [ -f "$T/quota" ]; then printf 'ERROR: You\xe2\x80\x99ve hit your usage limit. try again at $D2 11:59 PM.\n'; exit 1; fi
exit 0
R
cat > "$T/gh" <<'G'
#!/usr/bin/env bash
case "$*" in
  *"search/issues"*) echo 77 ;;
  *"/labels"*) echo label >> "$T_POSTS.labels" ;;
  *"/comments -X POST"*) echo posted >> "$T_POSTS" ;;
esac
G
chmod +x "$L"/bin/* "$T/gh"
printf '#!/bin/bash\necho "$1" >> "%s/naps"\n' "$T" > "$T/nap"; chmod +x "$T/nap"
export PROVIDER_GH="$T/gh" T_POSTS="$T/posts" LOOP_SLEEP="$T/nap" PROVIDER_SLEEP="$T/nap" LOOP_MAX_ITER=2
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
reset() { rm -rf "$T/runs" "$T/posts" "$T/posts.labels" "$T/alarms" "$T/naps" "$T/quota" "$PROVIDER_WORK_DIR"/.provider-* "$L"/state/* "$L"/logs/*; : > "$T/naps"; }
loop() { bash "$SKILL/bin/local/role-loop.sh" "$1" "$CL" > "$T/out" 2>&1; }
runs() { [ -f "$T/runs" ] && wc -l < "$T/runs" | tr -d ' ' || echo 0; }

# a run that fails with the quota line: cooled down, one alert, and the next round does not start Codex again
reset; touch "$T/quota"; loop coder
check "a quota run: one run, cooling to the named time (two days out, not the 60-minute fallback), one alert" '[ "$(runs)" = 1 ] && [ "$(cat $PROVIDER_WORK_DIR/.provider-out.codex)" -gt $(( $(date +%s) + 86400 )) ] && [ "$(wc -l < $T/alarms | tr -d " ")" = 1 ] && grep -q "quota spent" $T/alarms'
rm -f "$L/state/coder.noop"; loop coder   # a later round (the 30-minute no-change rule is not what is tested here)
check "the next round: no second start, waits without a model" '[ "$(runs)" = 1 ] && [ -s $T/naps ] && grep -q "no start, waiting without a model" $L/logs/coder.log'

# already cooling at the start: nothing starts, the shell waits (naps of at most the poll), the log is touched
reset; echo $(( $(date +%s) + 3600 )) > "$PROVIDER_WORK_DIR/.provider-out.codex"; loop coder
check "cooling at the start: Codex is not started, nothing is handed to the poller, the wait is in the shell" '[ "$(runs)" = 0 ] && [ ! -f $T/posts ] && [ -s $T/naps ] && grep -q "no start, waiting without a model" $L/logs/coder.log'
reset; echo $(( $(date +%s) + 3600 )) > "$PROVIDER_WORK_DIR/.provider-out.codex"; loop reviewer
check "the Reviewer while cooling: waits, no start" '[ "$(runs)" = 0 ] && [ ! -f $T/posts ] && [ -s $T/naps ]'
# the cooldown ends: the loop starts Codex again and sends one "back" alert
reset; echo $(( $(date +%s) - 5 )) > "$PROVIDER_WORK_DIR/.provider-out.codex"; mkdir "$PROVIDER_WORK_DIR/.provider-alert.codex.out-1"; loop coder
check "back after the cooldown: Codex is started, one 'back' alert" '[ "$(runs)" = 1 ] && [ "$(grep -c "quota is back" $T/alarms)" = 1 ]'

# the daily token cap still stops a start, as before
reset; echo 100 > "$L/state/daily-token-cap"; printf 'print(5000)\n' > "$L/bin/tokens-today.py"; loop coder
check "the daily cap: no start, one cap alarm (unchanged by the quota code)" '[ "$(runs)" = 0 ] && [ "$(wc -l < $T/alarms | tr -d " ")" = 1 ] && grep -q "dygnstaket" $T/alarms'
printf 'print(0)\n' > "$L/bin/tokens-today.py"
# a successful run clears an old cooldown history
reset; echo "3 $(( $(date +%s) - 100 ))" > "$PROVIDER_WORK_DIR/.provider-hist.codex"; loop coder
check "a run that finished clears the hit history" '[ "$(runs)" = 1 ] && [ ! -f $PROVIDER_WORK_DIR/.provider-hist.codex ]'

# not cooling and no quota: the loop runs as before
reset; loop coder
check "no quota: Codex is started as before" '[ "$(runs)" = 1 ] && [ ! -f $PROVIDER_WORK_DIR/.provider-out.codex ] && [ ! -f $T/alarms ]'
# a failure that is no quota: no cooldown
reset; printf '#!/bin/bash\necho ran >> "%s/runs"; echo "build failed"; exit 1\n' "$T" > "$L/bin/role-codex.sh"; loop coder
check "a failed run that is no quota: no cooldown, no alert" '[ ! -f $PROVIDER_WORK_DIR/.provider-out.codex ] && [ ! -f $T/alarms ]'

# where the quota part is read from: the host's own agent-team clone, else the clone's pin, else nowhere (and the log says so).
# Codex is cooling in every case, so a start means that no quota part was read.
printf '#!/bin/bash\necho ran >> "%s/runs"; exit 0\n' "$T" > "$L/bin/role-codex.sh"
OWN="$HOME/agent-team-builds/agent-team"; PIN="$CL/.claude/skills/agent-team"
book() { rm -rf "$1"; mkdir -p "$1/bin"; cp "$SKILL/bin/provider-lib" "$SKILL/bin/provider-local" "$1/bin/"; }
cooling() { reset; echo $(( $(date +%s) + 3600 )) > "$PROVIDER_WORK_DIR/.provider-out.codex"; }
from() { grep -qF "quota stop: on, read from $1" "$L/logs/coder.log"; }

rm -f "$PIN"; mkdir -p "$PIN/bin"   # an older pin: no quota part
book "$OWN"; cooling; loop coder
check "an older pin, the host's own clone has the quota part: no start, the log names the clone" '[ "$(runs)" = 0 ] && from "$OWN" && grep -q "no start, waiting without a model" $L/logs/coder.log'
book "$PIN"; cooling; loop coder
check "both have it: the host's own clone wins" '[ "$(runs)" = 0 ] && from "$OWN" && ! from "$PIN"'
rm -rf "$OWN"; cooling; loop coder
check "no clone of the host's own: the pin is used, the log says both" '[ "$(runs)" = 0 ] && from "$PIN" && grep -qF "not usable in $OWN" $L/logs/coder.log'
book "$OWN"; rm "$OWN/bin/provider-lib"; cooling; loop coder
check "half a quota part in the host's own clone: the pin is used" '[ "$(runs)" = 0 ] && from "$PIN"'
book "$OWN"; echo 'if then' > "$OWN/bin/provider-local"; cooling; loop coder
check "a broken file in the host's own clone: the pin is used" '[ "$(runs)" = 0 ] && from "$PIN"'
# a damaged copy never counts as usable: the intact pin is used, and without one the log says OFF, never "on"
damage() { # KIND: damage the host's own copy
  book "$OWN"
  case "$1" in
    "provider-lib with a conflict marker") { echo '<<<<<<< HEAD'; cat "$SKILL/bin/provider-lib"; } > "$OWN/bin/provider-lib" ;;
    "provider-lib cut inside a function") head -c 1200 "$SKILL/bin/provider-lib" > "$OWN/bin/provider-lib" ;;
    "provider-lib cut between two functions") sed '/^provider_cool()/,$d' "$SKILL/bin/provider-lib" > "$OWN/bin/provider-lib" ;;
    "an empty provider-lib") : > "$OWN/bin/provider-lib" ;;
    "an empty provider-local") : > "$OWN/bin/provider-local" ;;
    "provider-local cut between two functions") sed '/^provider_hold()/,$d' "$SKILL/bin/provider-local" > "$OWN/bin/provider-local" ;;
  esac
}
for k in "provider-lib with a conflict marker" "provider-lib cut inside a function" "provider-lib cut between two functions" \
         "an empty provider-lib" "an empty provider-local" "provider-local cut between two functions"; do
  damage "$k"; book "$PIN"; cooling; loop coder
  check "$k, intact pin: the pin is used" '[ "$(runs)" = 0 ] && from "$PIN" && ! from "$OWN"'
  rm -f "$PIN/bin/provider-lib" "$PIN/bin/provider-local"; cooling; loop coder
  check "$k, no pin: OFF in the log, never on" '[ "$(runs)" -ge 1 ] && grep -q "quota stop: OFF" $L/logs/coder.log && ! grep -q "quota stop: on" $L/logs/coder.log'
done
book "$PIN"
book "$OWN"; book "$T/my book"; cooling; LOOP_RULEBOOK="$T/my book" loop coder
check "LOOP_RULEBOOK names another clone (with a blank in its path)" '[ "$(runs)" = 0 ] && from "$T/my book"'
rm -rf "$OWN" "$PIN/bin/provider-lib" "$PIN/bin/provider-local"; cooling; loop coder
check "neither has it: Codex starts as before and the log says the quota stop is off" '[ "$(runs)" -ge 1 ] && grep -q "quota stop: OFF" $L/logs/coder.log && grep -qF "not usable in $PIN" $L/logs/coder.log'

echo; if [ "$fail" = 0 ]; then echo "all $n passed"; else echo "FAILED"; exit 1; fi
