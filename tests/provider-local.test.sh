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
echo "$1|$2" >> "$ST/alerts"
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
rm -rf "$WORK_DIR"/.provider-*; : > "$ST/alerts"; : > "$sleeps"
provider_hit codex "$T/q"; PROVIDER_WAIT_POLL=100 provider_hold codex 150; rc=$?
check "hold with MAX: returns 1 while still cooling, and the next call goes on" '[ "$rc" = 1 ] && provider_cooling codex && provider_hold codex && ! provider_cooling codex'
rm -rf "$WORK_DIR"/.provider-*; PROVIDER_NOW=$NOW; : > "$sleeps"; provider_hit codex "$T/q"; PROVIDER_WAIT_POLL=100 provider_hold codex 150
check "hold with MAX never sleeps past MAX (100 + 50, not 100 + 100)" '[ "$(tr "\n" " " < $sleeps)" = "100 50 " ]'
PROVIDER_NOW=$NOW
# a second hit while it is already cooling is the same fact: no new cooldown, no doubling, no second alert
rm -rf "$WORK_DIR"/.provider-*; : > "$ST/alerts"; provider_hit codex "$T/q"; e1="$(provider_end codex)"; printf 'ERROR: You\xe2\x80\x99ve hit your usage limit.\n' > "$T/qnoend"; provider_hit codex "$T/qnoend"
check "a second hit while cooling: the named end time stands (no shorter fallback), one alert, history counts one hit" '[ "$(provider_end codex)" = "$e1" ] && [ "$(wc -l < $ST/alerts | tr -d " ")" = 1 ] && [ "$(cut -d" " -f1 $WORK_DIR/.provider-hist.codex)" = 1 ]'

# a second quota hit with a new end time alerts again; an old hit does not
: > "$ST/alerts"; PROVIDER_NOW=$(( NOW + 5000 )); printf 'ERROR: You\xe2\x80\x99ve hit your usage limit. try again at Dec 21, 2026 3:00 AM.\n' > "$T/q2"
provider_hit codex "$T/q2"
check "a new end time: a new alert" '[ "$(alerts | wc -l | tr -d " ")" = 1 ]'
PROVIDER_NOW=$NOW

# a dead alert command does not stop the wait
rm -rf "$WORK_DIR"/.provider-*; : > "$sleeps"; PROVIDER_ALERT_CMD=/nonexistent/cmd provider_hit codex "$T/q"; PROVIDER_ALERT_CMD=/nonexistent/cmd provider_hold codex
check "an alert command that fails: the hit and the wait still work" '! provider_cooling codex'

# many loops waking on the same second: exactly one "back" alert, whichever loop is first (S3), also when the cooldown ended
# during a nap and no loop was in provider_hold (N1)
PROVIDER_NOW=$NOW; rm -rf "$WORK_DIR"/.provider-*; : > "$ST/alerts"; provider_hit codex "$T/q"
PROVIDER_NOW=$(( NOW + 1000 )); export PROVIDER_NOW
for i in 1 2 3 4 5 6; do ( LOOP_NAME="loop$i" provider_notify_back codex ) & done; wait
check "six loops see the quota come back together: one 'back' alert in all, one 'out' before it" '[ "$(alerts | grep -c "quota is back")" = 1 ] && [ "$(alerts | grep -c "quota spent")" = 1 ]'
( provider_notify_back codex ); ( provider_notify_back codex )
check "later rounds: no further alert for the same end time" '[ "$(alerts | wc -l | tr -d " ")" = 2 ]'
PROVIDER_NOW=$NOW
rm -rf "$WORK_DIR"/.provider-*; : > "$ST/alerts"; provider_hit codex "$T/q"; provider_notify_back codex
check "still cooling: no 'back' alert" '[ "$(alerts | grep -c "quota is back")" = 0 ]'

# N5 (#96): the two markers of a stop that ended over a week ago are removed once both exist; a newer stop's stay
PROVIDER_NOW=$NOW; rm -rf "$WORK_DIR"/.provider-*; : > "$ST/alerts"; provider_hit codex "$T/q"
PROVIDER_NOW=$(( NOW + 1000 )); provider_notify_back codex
check "markers of a fresh stop are kept (no second alert)" '[ "$(ls -d "$WORK_DIR"/.provider-alert.codex.* | wc -l | tr -d " ")" = 2 ]'
PROVIDER_NOW=$(( NOW + 9 * 86400 )); provider_notify_back codex
check "markers of a stop that ended over a week ago are removed, without a new alert" '[ -z "$(ls -d "$WORK_DIR"/.provider-alert.codex.* 2>/dev/null)" ] && [ "$(alerts | wc -l | tr -d " ")" = 2 ]'
PROVIDER_NOW=$NOW

echo; if [ "$fail" = 0 ]; then echo "all $n passed"; else echo "FAILED"; exit 1; fi
