#!/usr/bin/env bash
# tests for bin/provider-local (the local loops' quota wait and the Coder's hand-over), with a fake gh and a fake alert.
# Run: bash tests/provider-local.test.sh   (bash 3.2 / macOS and GNU)
set -u
SKILL="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
fail=0; n=0
ok()  { n=$((n+1)); echo "ok $n - $1"; }
nok() { n=$((n+1)); fail=1; echo "not ok $n - $1"; }
check() { if eval "$2"; then ok "$1"; else nok "$1"; fi; }

export WORK_DIR="$T/work"; mkdir -p "$WORK_DIR" "$T/st"
export TZ=UTC
NOW=1797800000; export PROVIDER_NOW=$NOW
# the alert command appends its message to a file; sleep is faked and counted (no real waiting)
cat > "$T/alert" <<'A'
#!/usr/bin/env bash
echo "$1" >> "$ST/alerts"
A
chmod +x "$T/alert"; export ST="$T/st"
export PROVIDER_ALERT_CMD="$T/alert"
sleeps="$T/st/sleeps"; : > "$sleeps"
fake_sleep() { echo "$1" >> "$sleeps"; }
export PROVIDER_SLEEP=fake_sleep
# shellcheck disable=SC1091
. "$SKILL/bin/provider-local"

alerts() { cat "$ST/alerts" 2>/dev/null; }
printf 'junk\nERROR: You\xe2\x80\x99ve hit your usage limit. Upgrade. try again at Dec 20, 2026 9:00 PM.\n' > "$T/q"
printf 'build failed: expected 429 items\n' > "$T/nq"
# 9:00 PM UTC on Dec 20 2026 is 1797800400 (+60 s: the minute's end): 460 s ahead of NOW

check "a failure that is no quota: not a hit, nothing recorded, no alert" '! provider_hit codex "$T/nq" && [ ! -f $WORK_DIR/.provider-out.codex ] && [ -z "$(alerts)" ]'
check "a quota hit: cooling to the named time, one alert naming it" 'provider_hit codex "$T/q" && provider_cooling codex && [ "$(provider_end codex)" = 1797800460 ] && [ "$(alerts | wc -l | tr -d " ")" = 1 ] && alerts | grep -q "until 2026-12-20T21:01Z"'
check "the same hit again (same end time): no second alert" 'provider_hit codex "$T/q"; [ "$(alerts | wc -l | tr -d " ")" = 1 ]'

# the wait: shell only, polls, then one "back" alert
: > "$sleeps"
PROVIDER_WAIT_POLL=300 provider_hold codex
check "hold: sleeps in poll-sized steps until the end, then returns 0" '[ "$(tr "\n" " " < $sleeps)" = "300 160 " ] && ! provider_cooling codex'
check "hold: one 'back' alert" '[ "$(alerts | wc -l | tr -d " ")" = 2 ] && alerts | tail -n 1 | grep -q "quota is back"'
: > "$sleeps"; provider_hold codex
check "hold on a provider that is not cooling: returns at once, no sleep, no new alert" '[ ! -s $sleeps ] && [ "$(alerts | wc -l | tr -d " ")" = 2 ]'

# a bounded wait gives up while still cooling
rm -f "$WORK_DIR"/.provider-*; : > "$ST/alerts"; : > "$sleeps"
provider_hit codex "$T/q"; PROVIDER_WAIT_POLL=100 provider_hold codex 150; rc=$?
check "hold with MAX: returns 1 while still cooling, and the next call goes on" '[ "$rc" = 1 ] && provider_cooling codex && provider_hold codex && ! provider_cooling codex'

# a second quota hit with a new end time alerts again; an old hit does not
: > "$ST/alerts"; PROVIDER_NOW=$(( NOW + 5000 )); printf 'ERROR: You\xe2\x80\x99ve hit your usage limit. try again at Dec 21, 2026 3:00 AM.\n' > "$T/q2"
provider_hit codex "$T/q2"
check "a new end time: a new alert" '[ "$(alerts | wc -l | tr -d " ")" = 1 ]'
PROVIDER_NOW=$NOW

# a dead alert command does not stop the wait
rm -f "$WORK_DIR"/.provider-*; : > "$sleeps"; PROVIDER_ALERT_CMD=/nonexistent/cmd provider_hit codex "$T/q"; PROVIDER_ALERT_CMD=/nonexistent/cmd provider_hold codex
check "an alert command that fails: the hit and the wait still work" '! provider_cooling codex'

# the hand-over: a fake gh keeps its comments in a file
cat > "$T/gh" <<'G'
#!/usr/bin/env bash
echo "$*" >> "$ST/gh.calls"
case "$*" in
  *"/labels"*) echo label >> "$ST/gh.labels" ;;
  *"/comments -X POST"*) echo posted >> "$ST/gh.posts" ;;
  *"/comments?per_page"*) [ -f "$ST/last" ] && cat "$ST/last"; true ;;
esac
G
chmod +x "$T/gh"; export PROVIDER_GH="$T/gh"
printf 'codex-cli: build\nBranch: feat/001-x\nPlan: backlog/plan-x.md\n' > "$T/order"
rm -f "$ST/gh.posts" "$ST/gh.labels" "$ST/last"
provider_handoff o/r 5 "$T/order"
check "hand-over: the order is posted once and the label put on" '[ "$(wc -l < $ST/gh.posts | tr -d " ")" = 1 ] && [ "$(wc -l < $ST/gh.labels | tr -d " ")" = 1 ]'
provider_handoff o/r 5 "$T/order"
check "hand-over of the same order again: nothing is posted" '[ "$(wc -l < $ST/gh.posts | tr -d " ")" = 1 ]'
rm -f "$WORK_DIR"/.provider-handoff.*; echo "codex-cli: build" > "$ST/last"
provider_handoff o/r 5 "$T/order"
check "hand-over with a pending order already on the issue: nothing is posted" '[ "$(wc -l < $ST/gh.posts | tr -d " ")" = 1 ]'
echo "codex-cli: done" > "$ST/last"
provider_handoff o/r 5 "$T/order"
check "hand-over after an outcome comment: posted" '[ "$(wc -l < $ST/gh.posts | tr -d " ")" = 2 ]'
printf 'something else\n' > "$T/bad"
check "an order file that does not start with the order line: refused" '! provider_handoff o/r 6 "$T/bad" && ! provider_handoff o/r 6 "$T/missing"'
PROVIDER_GH=/nonexistent/gh
check "gh unreachable: not handed over, returns 1" '! provider_handoff o/r 7 "$T/order"'


# composing the order from a plan, and the hand-over of a story (the fake gh also answers the issue search)
C="$T/clone"; mkdir -p "$C/.team/plans" "$C/.team/backlog"
printf -- '- **Test before commit:** `npm test`\n' > "$C/AGENTS.md"
printf -- '---\nid: 012\ntitle: "Add a thing"\n---\n' > "$C/.team/backlog/012-add-thing.md"
printf -- '# Plan\ncodex-model: sol - small\n\n## Approach\nx\n\n## Work order\n\nGoal: do it\nMay touch: a.txt\nSteps:\n1. edit\nProof: t.sh - bash t.sh\nMust not: commit\n\n## Risks\nnone\n' > "$C/.team/plans/012-add-thing.md"
provider_order_file "$C" 012 "$T/o1"
check "order: header lines from the plan and story, Work order unchanged, closing lines" '[ "$(sed -n 1,5p $T/o1 | tr "\n" "|")" = "codex-cli: build|Branch: feat/012-add-thing|Plan: .team/plans/012-add-thing.md|PR title: 012: Add a thing|Model: sol|" ] && grep -q "^Goal: do it" $T/o1 && grep -q "^Must not: commit" $T/o1 && ! grep -q "Risks" $T/o1 && grep -q "^Test before commit: .npm test.;" $T/o1 && tail -n 1 $T/o1 | grep -q "Hinder: inga"'
check "order: a story with no plan, or a plan with no Work order, is not guessed" '! provider_order_file "$C" 099 "$T/o2" && printf "# P\n## Approach\nx\n" > $C/.team/plans/013-x.md && printf "title: x\n" > $C/.team/backlog/013-x.md && ! provider_order_file "$C" 013 "$T/o2"'
cat > "$T/gh" <<'G'
#!/usr/bin/env bash
echo "$*" >> "$ST/gh.calls"
case "$*" in
  *"search/issues"*) cat "$ST/search" 2>/dev/null ;;
  *"/labels"*) echo label >> "$ST/gh.labels" ;;
  *"/comments -X POST"*) echo posted >> "$ST/gh.posts" ;;
  *"/comments?per_page"*) [ -f "$ST/last" ] && cat "$ST/last"; true ;;
esac
G
export PROVIDER_GH="$T/gh"; rm -f "$ST/gh.posts" "$ST/gh.labels" "$ST/last"; rm -f "$WORK_DIR"/.provider-handoff.*
echo 77 > "$ST/search"
provider_handoff_story o/r "$C" 012; provider_handoff_story o/r "$C" 012
check "story hand-over: found the issue, posted once, labelled once" '[ "$(wc -l < $ST/gh.posts | tr -d " ")" = 1 ] && grep -q "issues/77/comments" $ST/gh.calls'
: > "$ST/search"; rm -f "$WORK_DIR"/.provider-handoff.*
check "story hand-over without an issue: nothing posted, returns 1" '! provider_handoff_story o/r "$C" 012 && [ "$(wc -l < $ST/gh.posts | tr -d " ")" = 1 ]'

echo; if [ "$fail" = 0 ]; then echo "all $n passed"; else echo "FAILED"; exit 1; fi
