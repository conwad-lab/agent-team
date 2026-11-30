#!/usr/bin/env bash
# tests for bin/provider-lib: provider pick order, cooldown (set, doubling, expiry, clear), the quota pattern table, and
# the shared spend ledger (atomic admission, settling on the reservation's own day, stale lock).
# Run: bash tests/provider.test.sh
set -u
SKILL="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
fail=0; n=0
ok()  { n=$((n+1)); echo "ok $n - $1"; }
nok() { n=$((n+1)); fail=1; echo "not ok $n - $1"; }
check() { if eval "$2"; then ok "$1"; else nok "$1"; fi; }

WORK_DIR="$T/work"; mkdir -p "$WORK_DIR"
PROVIDER_COOLDOWN_MIN=60
LEDGER="$WORK_DIR/claude-spend.log"; DAILY_CAP_USD=3
# shellcheck disable=SC1091
. "$SKILL/bin/provider-lib"
check "sourcing runs nothing and leaves the shell options alone" '[ -z "$(ls -A $WORK_DIR)" ] && case "$-" in *e*) false ;; *) true ;; esac'

cool_epoch() { head -1 "$(provider_cool_file "$1")"; }
now() { date +%s; }

# ---- known names
check "provider_known: codex and claude" 'provider_known codex && provider_known claude'
check "provider_known rejects foo and nothing" '! provider_known foo && ! provider_known ""'

# ---- pick order, cooling skipped
check "pick: the first name of the list" '[ "$(provider_pick "codex claude")" = codex ]'
check "pick: an unknown name in the list is not picked" '[ "$(provider_pick "foo claude")" = claude ]'
printf '%s\n' "$(( $(now) + 600 ))" > "$(provider_cool_file codex)"
check "cooling: codex is cooling, claude is not" 'provider_cooling codex && ! provider_cooling claude'
check "pick: a cooling provider is skipped" '[ "$(provider_pick "codex claude")" = claude ]'
printf '%s\n' "$(( $(now) + 900 ))" > "$(provider_cool_file claude)"
check "pick: all cooling gives nothing" '[ -z "$(provider_pick "codex claude")" ]'
check "until: the earliest end among the cooling ones" '[ "$(provider_until "codex claude")" = "$(cool_epoch codex)" ]'

# ---- a stale file is removed, the history is kept
provider_ok codex; provider_ok claude
printf '1 %s\n' "$(now)" > "$(provider_hist_file codex)"
printf '%s\n' "$(( $(now) - 5 ))" > "$(provider_cool_file codex)"
check "stale: an expired cooldown is not cooling and its file is deleted" '! provider_cooling codex && [ ! -f "$(provider_cool_file codex)" ]'
check "stale: the history file is kept" '[ -f "$(provider_hist_file codex)" ]'
provider_ok codex

# ---- provider_cool: default minutes, doubling across an expiry, the cap, a reset time in the output
echo "You've hit your usage limit" > "$T/q1"
before="$(now)"; provider_cool codex "$T/q1"; e1="$(cool_epoch codex)"
check "cool 1: 60 minutes from now" '[ "$e1" -ge $((before + 3600)) ] && [ "$e1" -le $(( $(now) + 3600 )) ]'
printf '%s\n' "$(( $(now) - 1 ))" > "$(provider_cool_file codex)"   # the cooldown has expired
check "cool 1: expired, pick gives codex again" '[ "$(provider_pick "codex")" = codex ]'
before="$(now)"; provider_cool codex "$T/q1"; e2="$(cool_epoch codex)"
check "cool 2 (after expiry): doubled to 120 minutes" '[ "$e2" -ge $((before + 7200)) ] && [ "$e2" -le $(( $(now) + 7200 )) ]'
printf '%s\n' "$(( $(now) - 1 ))" > "$(provider_cool_file codex)"
before="$(now)"; provider_cool codex "$T/q1"; e3="$(cool_epoch codex)"
check "cool 3: 240 minutes" '[ "$e3" -ge $((before + 14400)) ] && [ "$e3" -le $(( $(now) + 14400 )) ]'
printf '%s\n' "$(( $(now) - 1 ))" > "$(provider_cool_file codex)"
before="$(now)"; provider_cool codex "$T/q1"; e4="$(cool_epoch codex)"
check "cool 4: capped at 360 minutes" '[ "$e4" -ge $((before + 21600)) ] && [ "$e4" -le $(( $(now) + 21600 )) ]'
printf '%s\n' "$(( $(now) - 1 ))" > "$(provider_cool_file codex)"
before="$(now)"; provider_cool codex "$T/q1"; e5="$(cool_epoch codex)"
check "cool 5: still 360" '[ "$e5" -le $(( $(now) + 21600 )) ] && [ "$e5" -ge $((before + 21600)) ]'
provider_ok codex
check "ok: clears the cooldown and the history" '[ ! -f "$(provider_cool_file codex)" ] && [ ! -f "$(provider_hist_file codex)" ]'
before="$(now)"; provider_cool codex "$T/q1"; e6="$(cool_epoch codex)"
check "ok: after a success the next hit is 60 minutes again" '[ "$e6" -le $(( $(now) + 3600 )) ]'

# a hit more than 6 hours after the last one starts the count again
provider_ok codex
printf '3 %s\n' "$(( $(now) - 22000 ))" > "$(provider_hist_file codex)"
provider_cool codex "$T/q1"
check "cool: a last hit over 6 hours old does not double" '[ "$(cool_epoch codex)" -le $(( $(now) + 3600 )) ]'
provider_ok codex

# a reset time in the output
want=$(( $(now) + 7200 ))
printf 'ERROR: usage limit reached, try again at %s.\n' "$(provider_iso "$want")" > "$T/q2"
provider_cool codex "$T/q2"
check "cool: the reset time in the output is the end time" '[ "$(cool_epoch codex)" = "$want" ]'
provider_ok codex
printf 'Your limit resets at %s\n' "$(provider_iso "$want" | sed 's/Z$//')" > "$T/q3"
provider_cool claude "$T/q3"
check "cool: 'resets at' with no Z is read too" '[ "$(cool_epoch claude)" = "$want" ]'
provider_ok claude
printf 'usage limit, try again at 2001-01-01T00:00:00Z\n' > "$T/q4"
before="$(now)"; provider_cool codex "$T/q4"
check "cool: a reset time in the past is not believed (default minutes)" '[ "$(cool_epoch codex)" -ge $((before + 3000)) ]'
provider_ok codex

# hold: a fixed time, no history
provider_hold claude 30
check "hold: cooling for the time given, no history" 'provider_cooling claude && [ ! -f "$(provider_hist_file claude)" ] && [ "$(cool_epoch claude)" -le $(( $(now) + 1800 )) ]'
provider_ok claude

# ---- the quota pattern table, a hit and a miss for each backend
q() { printf '%s\n' "$2" > "$T/qq"; provider_quota "$1" "$T/qq"; }
check "quota codex: usage limit" 'q codex "You have hit your usage limit"'
check "quota codex: 429" 'q codex "stream error: 429 Too Many Requests"'
check "quota codex: rate limit" 'q codex "Rate limit reached"'
check "quota codex: quota" 'q codex "insufficient_quota"'
check "quota codex: a normal failure is a miss" '! q codex "test red: 1 failed, 4429 passed"'
check "quota codex: a number that holds 429 is a miss" '! q codex "wrote 14290 bytes"'
check "quota claude: credit balance" 'q claude "Credit balance is too low"'
check "quota claude: payment required" 'q claude "API error: Payment Required"'
check "quota claude: http 402 and billing refused" 'q claude "request failed with status 402" && q claude "Your billing was refused"'
check "quota claude: 4020 is no 402" '! q claude "processed 4020 files"'
check "quota claude: overloaded" 'q claude "API Error: 529 overloaded_error"'
check "quota claude: 429" 'q claude "API Error: 429"'
check "quota claude: a normal failure is a miss" '! q claude "Error: could not edit file"'
check "quota: an unknown backend and a missing file are misses" '! q foo "usage limit" && ! provider_quota codex "$T/nope"'

# ---- spend: atomic admission under the daily cap
rm -f "$LEDGER"
( spend_admit a 3 > "$T/s1" 2>/dev/null; echo $? > "$T/r1" ) &
( spend_admit b 3 > "$T/s2" 2>/dev/null; echo $? > "$T/r2" ) &
wait
good=0; [ "$(cat "$T/r1")" = 0 ] && good=$((good + 1)); [ "$(cat "$T/r2")" = 0 ] && good=$((good + 1))
check "spend: two concurrent admissions with 3 USD left and 3 USD budgets, exactly one succeeds" '[ "$good" = 1 ] && [ "$(wc -l < "$LEDGER" | tr -d " ")" = 1 ]'
check "spend: the lock is released" '[ ! -d "$WORK_DIR/.spend.lock" ]'
check "spend: the winner got a UTC date back" 'cat "$T/s1" "$T/s2" | grep -qE "^[0-9]{4}-[0-9]{2}-[0-9]{2}$"'
check "spend: a refused admission wrote nothing" '[ "$(awk -F"\t" "{s+=\$3} END {print s}" "$LEDGER")" = 3 ]'

# settle corrects the ledger
rm -f "$LEDGER"
d="$(spend_admit build 3)"
spend_settle build 3 0.5 "$d"
check "settle: the day sums to the actual cost" '[ "$(awk -F"\t" -v d="$d" "\$1==d {s+=\$3} END {printf \"%.2f\", s}" "$LEDGER")" = 0.50 ]'
check "settle: room is back for the next run" 'spend_admit build 2.5 >/dev/null'

# a reservation made before UTC midnight, settled after it, corrects the reservation's day
rm -f "$LEDGER"
d1="$(PROVIDER_DATE=2026-11-28 spend_admit build 3)"
check "midnight: the reservation carries the faked day" '[ "$d1" = 2026-11-28 ]'
PROVIDER_DATE=2026-11-29 spend_settle build 3 1 "$d1"
check "midnight: the correction is on the reservation's day" '[ "$(awk -F"\t" "\$1==\"2026-11-28\" {s+=\$3} END {printf \"%.2f\", s}" "$LEDGER")" = 1.00 ]'
check "midnight: the new day is untouched" '[ "$(awk -F"\t" "\$1==\"2026-11-29\" {s+=\$3} END {print s+0}" "$LEDGER")" = 0 ]'
check "midnight: the new day has its whole cap" 'PROVIDER_DATE=2026-11-29 spend_admit build 3 >/dev/null'

# a stale lock (its holder died) is taken over; a fresh one makes the caller wait, then give up
rm -f "$LEDGER"; mkdir -p "$WORK_DIR/.spend.lock"; touch -t 200001010000 "$WORK_DIR/.spend.lock"
check "lock: a stale lock is taken over" 'spend_admit build 1 >/dev/null'
check "lock: and released" '[ ! -d "$WORK_DIR/.spend.lock" ]'

# a stale lock taken over by two processes at once: the one that looked first cannot remove the fresh lock the other made
rm -f "$LEDGER"; rmdir "$WORK_DIR/.spend.lock.takeover" 2>/dev/null
for i in 1 2 3 4 5; do
  rm -f "$LEDGER"; rm -rf "$WORK_DIR/.spend.lock" "$WORK_DIR/.spend.lock.takeover"; mkdir -p "$WORK_DIR/.spend.lock"; touch -t 200001010000 "$WORK_DIR/.spend.lock"
  ( spend_admit a 3 > "$T/s1" 2>/dev/null; echo $? > "$T/r1" ) &
  ( spend_admit b 3 > "$T/s2" 2>/dev/null; echo $? > "$T/r2" ) &
  wait
  good=0; [ "$(cat "$T/r1")" = 0 ] && good=$((good + 1)); [ "$(cat "$T/r2")" = 0 ] && good=$((good + 1))
  [ "$good" = 1 ] || break
done
check "lock: two takers of one stale lock, five rounds, never two admissions of 3 USD under a 3 USD cap" '[ "$good" = 1 ]'
check "lock: a takeover mutex left by a dead process is cleared" 'rm -rf "$WORK_DIR/.spend.lock" "$WORK_DIR/.spend.lock.takeover"; mkdir "$WORK_DIR/.spend.lock" "$WORK_DIR/.spend.lock.takeover"; touch -t 200001010000 "$WORK_DIR/.spend.lock" "$WORK_DIR/.spend.lock.takeover"; rm -f "$LEDGER"; spend_admit build 1 >/dev/null'

# a reservation that cannot be written is refused, and the lock is released
rm -rf "$WORK_DIR/.spend.lock" "$WORK_DIR/.spend.lock.takeover"; rm -rf "$LEDGER"; mkdir "$LEDGER"
spend_admit a 1 > "$T/s9" 2>/dev/null; echo $? > "$T/r9"
check "admit: an unwritable ledger refuses admission, prints nothing, and frees the lock" '[ "$(cat "$T/r9")" = 1 ] && [ ! -s "$T/s9" ] && [ ! -d "$WORK_DIR/.spend.lock" ]'
rmdir "$LEDGER"

echo
[ "$fail" = 0 ] && echo "all $n passed" || echo "FAILED"
exit "$fail"
