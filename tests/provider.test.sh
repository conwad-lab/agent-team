#!/usr/bin/env bash
# tests for bin/provider-lib: pick order, cooldown (named end time, fallback doubling), the quota pattern table, the
# two clock formats Codex prints, provider_chain. Run: bash tests/provider.test.sh
set -u
SKILL="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
fail=0; n=0
ok()  { n=$((n+1)); echo "ok $n - $1"; }
nok() { n=$((n+1)); fail=1; echo "not ok $n - $1"; }
check() { if eval "$2"; then ok "$1"; else nok "$1"; fi; }
export WORK_DIR="$T/work"; mkdir -p "$WORK_DIR"
# shellcheck disable=SC1091
. "$SKILL/bin/provider-lib"
NOW=1797800000; export PROVIDER_NOW=$NOW   # 2026-12-20 20:53 UTC

check "provider_known: codex yes, foo no" 'provider_known codex && ! provider_known foo'
check "pick: first of the list" '[ "$(provider_pick "codex")" = codex ]'

# the quota table
printf 'ERROR: You\xe2\x80\x99ve hit your usage limit. try again at 7:32 PM.\n' > "$T/q1"
printf 'ERROR: You\xe2\x80\x99ve hit your usage limit. Upgrade. try again at Dec 22nd, 2026 12:21 AM.\n' > "$T/q2"
printf 'test failed: expected 429 items\nnpm ERR! code 1\n' > "$T/q3"
check "quota table: both Codex lines hit, a test failure does not" 'provider_quota codex "$T/q1" && provider_quota codex "$T/q2" && ! provider_quota codex "$T/q3" && ! provider_quota codex "$T/missing"'

# the real lines from Codex CLI 0.179.0 (written twice, typographic apostrophe, 2-5 lines from the end), verbatim
R1='ERROR: You\xe2\x80\x99ve hit your usage limit. Upgrade to Pro (https://chatgpt.com/explore/pro), visit https://chatgpt.com/settings/usage to purchase more credits or try again at Dec 22nd, 2026 12:21 AM.'
R2='ERROR: You\xe2\x80\x99ve hit your usage limit. Upgrade to Pro (https://chatgpt.com/explore/pro), visit https://chatgpt.com/settings/usage to purchase more credits or try again at 7:32 PM.'
{ echo some output; printf "$R1\n$R1\n"; echo tokens used; } > "$T/real1"; { echo some output; printf "$R2\n$R2\n"; echo tokens used; } > "$T/real2"
check "real Codex lines (typographic apostrophe, doubled, with trailing output): both hit, end time read" 'provider_quota codex "$T/real1" && provider_quota codex "$T/real2" && [ "$(TZ=UTC provider_reset_epoch "$T/real1")" = 1797898920 ] && [ "$(PROVIDER_NOW=1797800000 TZ=UTC provider_reset_epoch "$T/real2")" -gt 1797800000 ]'

# the clock formats
E1="$(TZ=UTC provider_parse_clock 'Dec 22nd, 2026 12:21 AM.')"
check "clock: date and time (UTC host)" '[ "$E1" = 1797898860 ]'
check "clock: ordinals 1st 2nd 3rd 4th" '[ -n "$(provider_parse_clock "Jan 1st, 2027 1:05 PM")" ] && [ -n "$(provider_parse_clock "Jan 2nd, 2027 1:05 PM")" ] && [ -n "$(provider_parse_clock "Jan 3rd, 2027 1:05 PM")" ] && [ -n "$(provider_parse_clock "Jan 4th, 2027 1:05 PM")" ]'
unset PROVIDER_NOW
E2="$(provider_parse_clock '7:32 PM')"; REAL=$(date +%s)
# never more than the "just passed" ten minutes back (S1 of #89): a plain "-gt now" made this test red every day 19:32-19:42 UTC
check "clock: a time of day is today or tomorrow, never in the past" '[[ "$E2" =~ ^[0-9]+$ ]] && [ "$E2" -gt $((REAL - 600)) ] && [ "$E2" -le $((REAL + 86400)) ]'
check "clock: nonsense gives nothing" '[ -z "$(provider_parse_clock "soon")" ]'
export PROVIDER_NOW=$NOW

# the named end time wins; the one in the output is used
printf 'ERROR: You have hit your usage limit. try again at Dec 22nd, 2026 12:21 AM.\n' > "$T/q"
END="$(provider_cool codex "$T/q")"
check "cool: the named end time, cooling, not picked" '[ "$END" = "$(provider_reset_epoch "$T/q")" ] && [ "$END" -gt $NOW ] && provider_cooling codex && [ -z "$(provider_pick codex)" ]'
check "earliest: the end time of the cooling provider" '[ "$(provider_earliest "codex")" = "$END" ]'
check "iso: UTC minute" '[[ "$(provider_iso "$END")" =~ ^20[0-9]{2}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}Z$ ]]'
provider_ok codex
check "ok: cooldown and history cleared" '! provider_cooling codex && [ ! -f "$WORK_DIR/.provider-hist.codex" ] && [ "$(provider_pick codex)" = codex ]'

# no end time in the output: PROVIDER_COOLDOWN_MIN, doubled for each hit in a row, at most 360
: > "$T/none"; export PROVIDER_COOLDOWN_MIN=60
E_1="$(provider_cool codex "$T/none")"
check "fallback: 60 minutes" '[ "$E_1" = $((NOW + 3600)) ]'
rm -f "$WORK_DIR/.provider-out.codex"   # the cooldown ends; the history stays
E_2="$(provider_cool codex "$T/none")"
check "fallback: quota, expiry, quota doubles to 120" '[ "$E_2" = $((NOW + 7200)) ]'
E_3="$(provider_cool codex "$T/none")"; E_4="$(provider_cool codex "$T/none")"; E_5="$(provider_cool codex "$T/none")"
check "fallback: 240, then 360 and no more" '[ "$E_3" = $((NOW + 14400)) ] && [ "$E_4" = $((NOW + 21600)) ] && [ "$E_5" = $((NOW + 21600)) ]'
PROVIDER_NOW=$((NOW + 90000)); export PROVIDER_NOW
E_6="$(provider_cool codex "$T/none")"
check "fallback: a hit over 6 hours after the last starts again at 60" '[ "$E_6" = $((PROVIDER_NOW + 3600)) ]'
PROVIDER_NOW=$NOW; export PROVIDER_NOW
provider_ok codex
echo notanumber > "$WORK_DIR/.provider-out.codex"
check "a damaged cooldown file is removed, not trusted" '! provider_cooling codex && [ ! -f "$WORK_DIR/.provider-out.codex" ]'
echo $((NOW - 5)) > "$WORK_DIR/.provider-out.codex"
check "an expired cooldown file is removed" '! provider_cooling codex && [ ! -f "$WORK_DIR/.provider-out.codex" ]'

# provider_chain with fake backends: one try each, the next on quota, none left, no switch on another failure.
# provider_known only knows codex, so the chain is driven with pick lists of the same name where it matters and with a
# precheck function for the second provider.
calls=""
fake_run() { calls="$calls $1"; case "$FAKE_MODE" in quota) printf 'ERROR: You have hit your usage limit.\n' > "$OUT"; CRC=1 ;; red) printf 'tests red\n' > "$OUT"; CRC=1 ;; ok) : > "$OUT"; CRC=0 ;; esac; KILLED=""; }
resets=0; fake_reset() { resets=$((resets + 1)); }
OUT="$T/out"; provider_ok codex
FAKE_MODE=quota; calls=""; provider_chain "codex" fake_run fake_reset; rc=$PROVIDER_OUT
check "chain: the only provider hits quota: none left, cooling, reset once" '[ "$rc" = 1 ] && [ "$calls" = " codex" ] && provider_cooling codex && [ "$resets" = 1 ] && [ -z "$PROVIDER_USED" ]'
calls=""; provider_chain "codex" fake_run fake_reset; rc=$PROVIDER_OUT
check "chain: a cooling provider is not called" '[ "$rc" = 1 ] && [ -z "$calls" ]'
provider_ok codex; FAKE_MODE=red; calls=""; provider_chain "codex" fake_run fake_reset; rc=$PROVIDER_OUT
check "chain: a failure that is no quota ends the chain, cools nothing" '[ "$rc" = 0 ] && [ "$PROVIDER_USED" = codex ] && ! provider_cooling codex'
# two names: the second is any name the pick accepts; provider_pick is list-driven, provider_known is the caller's check
provider_ok codex; FAKE_MODE=quota; calls=""
fake_run2() { calls="$calls $1"; if [ "$1" = codex ]; then printf 'ERROR: You have hit your usage limit.\n' > "$OUT"; CRC=1; else : > "$OUT"; CRC=0; fi; KILLED=""; }
provider_chain "codex second" fake_run2 fake_reset; rc=$PROVIDER_OUT
check "chain: quota moves on to the next provider, which finishes" '[ "$rc" = 0 ] && [ "$calls" = " codex second" ] && [ "$PROVIDER_USED" = second ] && [ "$PROVIDER_FROM" = codex ]'
provider_ok codex; provider_ok second
provider_precheck_second() { return 1; }
calls=""; provider_chain "second codex" fake_run2 fake_reset; rc=$PROVIDER_OUT
check "chain: a provider whose pre-check says spent is skipped without a call" '[ "$calls" = " codex" ] && [ "$rc" = 1 ]'
unset -f provider_precheck_second
provider_ok codex; provider_ok second
fake_killed() { calls="$calls $1"; printf 'ERROR: You have hit your usage limit.\n' > "$OUT"; CRC=1; KILLED="time limit"; }
calls=""; provider_chain "codex second" fake_killed fake_reset; rc=$PROVIDER_OUT
check "chain: a run stopped by the time limit is not read as quota" '[ "$rc" = 0 ] && [ "$calls" = " codex" ] && ! provider_cooling codex'

# another run's quota hit, recorded while this run was going, is not cleared by this run's success
provider_ok codex
slow_ok() { calls="$calls $1"; PROVIDER_NOW=$((NOW + 60)) provider_cool codex "$T/none" >/dev/null; : > "$OUT"; CRC=0; KILLED=""; }
provider_chain "codex" slow_ok fake_reset; rc=$PROVIDER_OUT
check "chain: a success keeps a cooldown recorded by another run during it" '[ "$rc" = 0 ] && [ -f "$WORK_DIR/.provider-out.codex" ] && [ -f "$WORK_DIR/.provider-hist.codex" ]'
PROVIDER_NOW=$((NOW + 120)); export PROVIDER_NOW
provider_ok codex $((NOW + 200))
check "ok: a hit before the run began is cleared" '[ ! -f "$WORK_DIR/.provider-hist.codex" ]'
PROVIDER_NOW=$NOW

# a failure the caller knows is not the quota (the container's install) is not read as one
provider_ok codex
fake_install() { calls="$calls $1"; printf 'npm ERR! 429 Too Many Requests\n' > "$OUT"; CRC=97; KILLED=""; NOT_QUOTA=1; }
calls=""; provider_chain "codex" fake_install fake_reset; rc=$PROVIDER_OUT; NOT_QUOTA=0
check "chain: NOT_QUOTA keeps an install failure from cooling the provider" '[ "$rc" = 0 ] && [ "$calls" = " codex" ] && ! provider_cooling codex'
# a carriage return in the output does not eat a letter r of the month ("Mar", BSD sed read \r as the letter)
printf 'ERROR: You have hit your usage limit. try again at Mar 5th, 2027 1:05 PM.\r\n' > "$T/qr"
check "reset time: a CR line ending and the month Mar" '[ "$(TZ=UTC provider_reset_epoch "$T/qr")" = 1804251960 ]'
# the seconds are set explicitly, never the current second
check "clock: seconds are zero" '[ "$(( $(TZ=UTC provider_parse_clock "Dec 22nd, 2026 12:21 AM") % 60 ))" = 0 ]'

# under pipefail and errexit an output without "try again at" gives no end time and no error
printf 'ERROR: You have hit your usage limit.\n' > "$T/noend"
check "reset time: no 'try again at' under pipefail is empty, not an error" '(set -eo pipefail; [ -z "$(provider_reset_epoch "$T/noend")" ]; provider_cool codex "$T/noend" >/dev/null)'
provider_ok codex
# NOT_QUOTA is reset before each call: a mark left by an earlier chain does not hide this run's quota
FAKE_MODE=quota; calls=""; NOT_QUOTA=1; provider_chain "codex" fake_run fake_reset; rc=$PROVIDER_OUT
check "chain: NOT_QUOTA from an earlier call is cleared before the next" '[ "$rc" = 1 ] && provider_cooling codex'

# a reader on another run never sees a half-written cooldown file (it would remove it as damaged)
rm -f "$WORK_DIR"/.provider-*; provider_cool codex "$T/none" >/dev/null
( i=0; while [ "$i" -lt 150 ]; do provider_cool codex "$T/none" >/dev/null; i=$((i + 1)); done ) &
WR=$!; gone=0
while kill -0 "$WR" 2>/dev/null; do provider_cooling codex >/dev/null; [ -f "$WORK_DIR/.provider-out.codex" ] || gone=1; done
wait "$WR"
check "cooldown file: written aside and moved in, never removed by a concurrent reader" '[ "$gone" = 0 ] && [ -f "$WORK_DIR/.provider-out.codex" ] && [ -z "$(ls -a "$WORK_DIR" | grep "\.provider-.*\.[0-9][0-9]*$")" ]'
provider_ok codex

# the quota is the provider's own error line near the end, not any mention in a build's test output
printf 'FAIL tests/api.test.js\n  AssertionError: expected 429 Too Many Requests\n  rate limit reached (fixture)\nnpm ERR! code 1\n' > "$T/qtest"
{ echo "ERROR: You have hit your usage limit. try again at 7:32 PM."; i=0; while [ "$i" -lt 60 ]; do echo "later line $i"; i=$((i+1)); done; } > "$T/qold"
check "quota: a test's own 429 and rate-limit text is no quota, nor is an error line far from the end" '! provider_quota codex "$T/qtest" && ! provider_quota codex "$T/qold"'
printf 'try again at 5:00 PM.\nERROR: You have hit your usage limit. try again at Dec 22nd, 2026 12:21 AM.\n' > "$T/qtwo"
check "reset time: the last try-again line wins" '[ "$(TZ=UTC provider_reset_epoch "$T/qtwo")" = 1797898920 ]'
PROVIDER_COOLDOWN_MIN=0; E_0="$(provider_cool codex "$T/none")"; PROVIDER_COOLDOWN_MIN=60; provider_ok codex
check "cooldown: PROVIDER_COOLDOWN_MIN=0 is not a zero-minute cooldown" '[ "$E_0" = $((NOW + 3600)) ]'
FAKE_MODE=quota; PROVIDER_FROM=""; calls=""; provider_chain "codex" fake_run fake_reset; provider_ok codex
FAKE_MODE=ok; calls=""; provider_chain "codex" fake_run fake_reset
check "chain: PROVIDER_FROM from an earlier chain is kept for the caller to show" '[ "$PROVIDER_FROM" = codex ]'
PROVIDER_FROM=""


# S1: a minute-precise time of day that is now or just passed is not tomorrow; the cooldown never ends before the named minute is over.
# "Today" is the date of PROVIDER_NOW, so these are fixed in time (host TZ is UTC here)
export TZ=UTC
# a portable epoch of "YYYY-MM-DD HH:MM:SS" UTC: GNU date -d, else BSD date -j -f (macOS)
ep() { date -u -d "$1" +%s 2>/dev/null || date -u -j -f '%Y-%m-%d %H:%M:%S' "$1" +%s; }
# Known limit (no code change): a time of day 10-30 minutes back reads as tomorrow, and one that means tomorrow but lies under
# 10 minutes back gives the 60-minute fallback.
tod() { export PROVIDER_NOW; PROVIDER_NOW="$(ep "$1")"; printf 'ERROR: You\xe2\x80\x99ve hit your usage limit. try again at %s.\n' "$2" > "$T/s"; }
check "S1: the current minute: the end is the minute's end, not tomorrow" 'tod "2026-12-20 19:32:30" "7:32 PM"; [ "$(provider_reset_epoch "$T/s")" = $(( PROVIDER_NOW + 30 )) ]'
rm -f "$T"/work/.provider-*
check "S1: the cooldown for it ends at the minute's end, not 1439 minutes on" 'tod "2026-12-20 19:32:30" "7:32 PM"; [ "$(provider_cool codex "$T/s")" = $(( PROVIDER_NOW + 30 )) ]'
check "S1: 7 minutes ago is just passed, not tomorrow" 'tod "2026-12-20 19:32:30" "7:25 PM"; [ "$(provider_reset_epoch "$T/s")" -le "$PROVIDER_NOW" ]'
check "S1: 32 minutes ago still means tomorrow" 'tod "2026-12-20 19:32:30" "7:00 PM"; [ "$(provider_reset_epoch "$T/s")" = $(ep "2026-12-21 19:01:00" +%s) ]'
check "S1: across midnight: 11:59 PM read at 00:00:20 is yesterday's, just passed" 'tod "2026-12-21 00:00:20" "11:59 PM"; [ "$(provider_reset_epoch "$T/s")" = $(ep "2026-12-21 00:00:00" +%s) ]'
check "S1: a time ahead stays ahead, a minute past it" 'tod "2026-12-20 19:32:30" "7:40 PM"; [ "$(provider_reset_epoch "$T/s")" = $(ep "2026-12-20 19:41:00" +%s) ]'
unset PROVIDER_NOW

# N6/N7: the day of a clock change is one calendar day (a 23 or 25 hour day), the time of day is read on its date.
# Needs the Europe/Stockholm zone; a host without it skips these.
epz() { TZ="$1" date -d "$2" +%s 2>/dev/null || TZ="$1" date -j -f '%Y-%m-%d %H:%M:%S' "$2" +%s; }
if [ "$(TZ=Europe/Stockholm date -d '2027-07-01 12:00' +%z 2>/dev/null || TZ=Europe/Stockholm date -j -f '%Y-%m-%d %H:%M:%S' '2027-07-01 12:00:00' +%z 2>/dev/null)" = "+0200" ]; then
  dst() { # NOW-LOCAL "TIME" EXPECTED-LOCAL
    export TZ=Europe/Stockholm; PROVIDER_NOW="$(epz Europe/Stockholm "$1")"; export PROVIDER_NOW
    printf 'try again at %s.\n' "$2" > "$T/d"; got="$(provider_reset_epoch "$T/d")"; want="$(( $(epz Europe/Stockholm "$3") + 60 ))"; [ "$got" = "$want" ]
  }
  check "N6: 25-hour day: 7:30 PM named the evening before is the next evening, not a minute away" 'dst "2026-10-24 20:00:00" "7:30 PM" "2026-10-25 19:30:00"'
  check "N6: 23-hour day: 7:30 PM named the evening before is the next evening" 'dst "2027-03-27 20:00:00" "7:30 PM" "2027-03-28 19:30:00"'
  check "N7: 23-hour day: 11:59 PM read just after midnight is just passed, not 23 hours on" 'dst "2027-03-28 00:00:20" "11:59 PM" "2027-03-27 23:59:00"'
  check "N7: 25-hour day: 11:59 PM read just after midnight is just passed" 'dst "2026-10-25 00:00:20" "11:59 PM" "2026-10-24 23:59:00"'
  check "N6: on the 25-hour day itself, 11:00 PM read at 23:30 is tomorrow's" 'dst "2026-10-25 23:30:00" "11:00 PM" "2026-10-26 23:00:00"'
  export TZ=UTC; unset PROVIDER_NOW
fi

# ---- story AF1: agy as a known provider: its quota line, the "Resets in" span and the usage reading
export PROVIDER_NOW=$NOW
check "provider_known: agy" 'provider_known agy'
printf 'working...\nerror: Individual quota reached. Please upgrade your subscription to increase your limits. Resets in 31h0m14s.\n' > "$T/a1"
printf 'FAIL api.test.js\n  expected 429, quota reached in fixture\n' > "$T/a2"
printf 'ERROR: You\xe2\x80\x99ve hit your usage limit. try again at 7:32 PM.\n' > "$T/a3"
check "agy quota row: its own error line hits; a test's text hits neither row; Codex's line is not agy's" 'provider_quota agy "$T/a1" && ! provider_quota agy "$T/a2" && ! provider_quota codex "$T/a2" && ! provider_quota agy "$T/a3" && provider_quota codex "$T/a3"'
check "span: hours, minutes and seconds; minutes alone; days; nonsense and empty give nothing" '[ "$(provider_span 31h0m14s)" = 111614 ] && [ "$(provider_span 45m)" = 2700 ] && [ "$(provider_span "2d 3h")" = 183600 ] && [ -z "$(provider_span soon)" ] && [ -z "$(provider_span "")" ] && [ "$(provider_span 08m09s)" = 489 ]'
check "Resets in <span>: the end time is now plus the span plus a minute" '[ "$(provider_reset_epoch "$T/a1")" = $((NOW + 111614 + 60)) ]'
rm -f "$WORK_DIR"/.provider-*
E="$(provider_cool agy "$T/a1")"
check "cool agy: until the span it named; Codex is not cooling" '[ "$E" = $((NOW + 111674)) ] && provider_cooling agy && ! provider_cooling codex && [ "$(provider_pick "codex agy")" = codex ] && [ "$(provider_pick "agy codex")" = codex ]'
printf 'error: quota reached. Resets in 0s.\n' > "$T/a4"; rm -f "$WORK_DIR"/.provider-*
check "a span of nothing: the fallback cooldown" '[ "$(provider_cool agy "$T/a4")" = $((NOW + 3600)) ]'
rm -f "$WORK_DIR"/.provider-*
# a pre-check the caller defines decides before any call; without one the provider is simply picked
provider_precheck_agy() { [ "${AGY_GO:-1}" = 1 ]; }
echo $((NOW + 500)) > "$WORK_DIR/.provider-out.codex"
check "pick: Codex cooling, agy's pre-check says go: agy; says no: nothing" '[ "$(provider_pick "codex agy")" = agy ] && [ -z "$(AGY_GO=0 provider_pick "codex agy")" ]'
unset -f provider_precheck_agy; rm -f "$WORK_DIR"/.provider-*
U='Model quota
  Weekly Limit Remaining: 88% (resets Dec 28, 2026)
  5h Limit Remaining    9.5 %   resets 21:00
  Used this week: 100%'
check "usage: the lowest remaining per cent, decimals cut, a line that is not about what remains ignored" '[ "$(provider_usage_left "$U")" = 9 ]'
check "usage: only the lines a match names" '[ "$(provider_usage_left "$U" weekly)" = 88 ]'
check "usage: colour codes and CRLF do not hide it" '[ "$(provider_usage_left "$(printf "\033[32mWeekly Limit Remaining\033[0m 41%%\r\n")")" = 41 ]'
check "usage: nothing readable, or a number over 100, gives nothing and is no error under errexit and pipefail" '[ -z "$(provider_usage_left "quota: fine")" ] && [ -z "$(provider_usage_left "Remaining: 250%")" ] && (set -euo pipefail; x="$(provider_usage_left "no such line")"; [ -z "$x" ])'
# provider_own_dir: a sign-in directory is judged by where it leads (#98 M1)
OH="$T/ownhome"; mkdir -p "$OH/Library/Keychains" "$OH/.gemini/antigravity-cli" "$OH/.codex" "$OH/x" "$OH/.config/agent-team/agy-home" "$T/elsewhere"
OHP="$(cd "$OH" && pwd -P)"; TPH="$(cd "$T" && pwd -P)"
ln -s "$OH/.gemini" "$T/l-gemini"; ln -s "$OH/Library" "$T/l-lib"; ln -s "$OH" "$T/l-home"; ln -s "$OH/.config/agent-team/agy-home" "$T/l-good"; ln -s "$T/gone" "$T/l-gone"
own() { HOME="$OH" provider_own_dir "$@"; }
check "own dir: a directory of its own is printed resolved, also through a symlink, a doubled slash and a .." '[ "$(own "$OH/.config/agent-team/agy-home")" = "$OHP/.config/agent-team/agy-home" ] && [ "$(own "$T/l-good")" = "$OHP/.config/agent-team/agy-home" ] && [ "$(own "$OH//x/../.config/agent-team/agy-home/")" = "$OHP/.config/agent-team/agy-home" ] && [ "$(own "$T/elsewhere")" = "$TPH/elsewhere" ]'
for bad in "$T/l-gemini" "$T/l-lib" "$T/l-lib/Keychains" "$T/l-home" "$OH//Library" "$OH/x/../Library/Keychains" "$OH/x/../.gemini" "$OH/." "$OH" "$OH/.codex" "$OH/.gemini/antigravity-cli" "$T/l-home/.gemini" "$T" "/" "$T/l-gone" "$T/none" "relative/dir" ""; do
  check "own dir: '${bad#$T/}' is refused" '! own "$bad" > "$T/own.out" && [ ! -s "$T/own.out" ]'
done
mkdir -p "$T/a:b" "$T/a,b"
check "own dir: a path with ':' or ',' is refused (docker reads them in a mount)" '! own "$T/a:b" >/dev/null && ! own "$T/a,b" >/dev/null'
check "own dir, new: a directory not there yet is resolved from its nearest parent" '[ "$(own "$OH/.config/new/agy" new)" = "$OHP/.config/new/agy" ] && [ "$(own "$T/l-good/sub" new)" = "$OHP/.config/agent-team/agy-home/sub" ] && [ ! -e "$OH/.config/new" ]'
for bad in "$OH/Library/new" "$T/l-lib/new/agy" "$OH/x/../.gemini/new" "$OH/.codex/new" "$OH/library/new" "$OH/.GEMINI" "$OH/.config//GH" "$OH/.config/new/../../Library" "$OH/.config/new/./agy" "$T/l-gone/agy"; do
  check "own dir, new: '${bad#$T/}' is refused" '! own "$bad" new > "$T/own.out" && [ ! -s "$T/own.out" ]'
done
mkdir -p "$OH/.ssh" "$OH/.claude/x" "$OH/.config/gh/x"; ln -s "$OH/.config/gh" "$T/l-gh"
for bad in "$OH/.ssh" "$OH/.claude/x" "$OH/.config" "$OH/.config/agent-team" "$OH/x/../.config/agent-team/" "$OH/.config/gh" "$OH/.config/gh/x" "$T/l-gh"; do
  check "own dir: '${bad#$T/}' is refused" '! own "$bad" > "$T/own.out" && [ ! -s "$T/own.out" ]'
done
check "own dir, new: a directory under gh's sign-in is refused, one beside it that only starts with gh is not" '! own "$OH/.config/gh/agy" new >/dev/null && ! own "$T/l-gh/agy" new >/dev/null && [ "$(own "$OH/.config/gh-agy" new)" = "$OHP/.config/gh-agy" ]'
check "own dir: no error under errexit and pipefail for a good path, and a missing HOME refuses" '(set -euo pipefail; x="$(own "$T/elsewhere")"; [ -n "$x" ]) && ! HOME="$T/no-home" provider_own_dir "$T/elsewhere" >/dev/null'
unset PROVIDER_NOW
echo; if [ "$fail" = 0 ]; then echo "all $n passed"; else echo "FAILED"; exit 1; fi
