#!/bin/bash
# role-loop.sh <role> <clone-dir>: keep one agent-team role running in its own clone (Anders' model).
# The role launcher (bin/coder etc.) ends its turn and exits; this restarts it. Logs go to ../logs/<role>.log.
role="$1"; clone="$2"; name="${LOOP_NAME:-$role}"; L="$HOME/agent-team-builds/local"
export PATH="/opt/homebrew/bin:/usr/local/bin:$HOME/.local/bin:/usr/bin:/bin"
export AGENT_TEAM_CODEX_FLAGS="${AGENT_TEAM_CODEX_FLAGS:---sandbox danger-full-access -m gpt-6.3-astra -c model_reasoning_effort=medium}"
# the commit identity comes from the environment (LOOP_GIT_NAME, LOOP_GIT_EMAIL); unset, the clone's own git config stands
[ -z "${LOOP_GIT_NAME:-}" ] || export GIT_AUTHOR_NAME="$LOOP_GIT_NAME" GIT_COMMITTER_NAME="$LOOP_GIT_NAME"
[ -z "${LOOP_GIT_EMAIL:-}" ] || export GIT_AUTHOR_EMAIL="$LOOP_GIT_EMAIL" GIT_COMMITTER_EMAIL="$LOOP_GIT_EMAIL"
cd "$clone" || exit 1
# helpers for the tests: LOOP_SLEEP replaces sleep, LOOP_MAX_ITER ends the loop after that many rounds (both unset = as before)
nap() { "${LOOP_SLEEP:-sleep}" "$@"; }
mtime() { stat -c %Y "$1" 2>/dev/null || stat -f %m "$1" 2>/dev/null || echo 0; }
# Codex quota (story AC2, team/CODEX-CLI.md § Local loops): the cooldown is the poller's own state (same WORK_DIR), so a quota
# hit by either stops both. The quota part is read from the host's own agent-team clone (LOOP_RULEBOOK), because the role start
# resets the rulebook in the loop's clone to the repo's pin; that pin is the fallback (story AC3). It is two files, taken from
# the same place, and only when both parse and hold every function the loop needs: a damaged copy would leave the quota stop off
# while the log says on. With neither the loop works without a quota stop, and the log says so.
quota_part_ok() {
  bash -n "$1/bin/provider-lib" 2>/dev/null && bash -n "$1/bin/provider-local" 2>/dev/null || return 1
  # in a subshell, so nothing of a copy that fails stays in the loop
  # shellcheck disable=SC1090,SC1091
  ( . "$1/bin/provider-local" >/dev/null 2>&1 || exit 1
    for f in provider_now provider_quota provider_cool provider_cooling provider_end provider_ok provider_iso \
             provider_alert provider_notify_back provider_hit provider_hold; do
      [ "$(type -t "$f")" = function ] || exit 1
    done )
}
Q=0
own="${LOOP_RULEBOOK:-$HOME/agent-team-builds/agent-team}"; pin="$clone/.claude/skills/agent-team"
for d in "$own" "$pin"; do
  # shellcheck disable=SC1090,SC1091
  if quota_part_ok "$d" && . "$d/bin/provider-local"; then
    WORK_DIR="${PROVIDER_WORK_DIR:-$( . "$HOME/.config/agent-team/codex-cli.env" 2>/dev/null; printf '%s' "${WORK_DIR:-}" )}"
    [ -n "$WORK_DIR" ] || WORK_DIR="$L/state"; export WORK_DIR; mkdir -p "$WORK_DIR"
    PROVIDER_ALERT_CMD="${PROVIDER_ALERT_CMD:-$L/bin/alarm.sh}"; export PROVIDER_ALERT_CMD LOOP_NAME="$name"
    Q=1; echo "$(date -u +%FT%TZ) quota stop: on, read from $d" >> "$L/logs/$name.log"; break
  fi
  echo "$(date -u +%FT%TZ) quota stop: bin/provider-lib and bin/provider-local not usable in $d" >> "$L/logs/$name.log"
done
[ "$Q" = 1 ] || echo "$(date -u +%FT%TZ) quota stop: OFF, the loop starts Codex also when its quota is spent" >> "$L/logs/$name.log"
# Conny 2026-12-21: waiting happens here, in the shell. Codex starts only when gate.sh finds work that
# differs from what the last finished run saw (rows it skips do not restart it). Same work again after 12 h.
sig="$L/state/$name.sig"; idle=""; it=0
while :; do
  it=$((it+1)); [ -z "${LOOP_MAX_ITER:-}" ] || [ "$it" -le "$LOOP_MAX_ITER" ] || exit 0
  [ "$Q" != 1 ] || provider_notify_back codex   # one "quota is back" alert for all loops together, from the first that sees it
  cd "$clone" || { echo "$(date -u +%FT%TZ) clone missing: $clone" >> "$L/logs/$name.log"; nap 300; continue; }
  work=$("$L/bin/gate.sh" "$role" "$clone"); g=$?
  if [ "$g" -ne 0 ]; then echo "$(date -u +%FT%TZ) board unreadable, no model call" >> "$L/logs/$name.log"; nap 300; continue; fi
  now=$({ printf '%s\n' "$work"; cat .team/roles/*.md 2>/dev/null; } | shasum | cut -c1-40)
  age=$(( $(date +%s) - $(mtime "$sig") ))
  if [ -z "$work" ] || { [ "$now" = "$(cat "$sig" 2>/dev/null)" ] && [ "$age" -lt 43200 ]; }; then
    [ -n "$idle" ] || echo "$(date -u +%FT%TZ) idle $role: shell is watching the board, no model call" >> "$L/logs/$name.log"
    idle=1; touch "$L/logs/$name.log"; nap 180; continue
  fi
  # 30 min between two runs of this role when the last one changed nothing
  if [ "$(cat "$L/state/$name.noop" 2>/dev/null)" = 1 ] && [ $(( $(date +%s) - $(mtime "$L/state/$name.started") )) -lt 1800 ]; then
    touch "$L/logs/$name.log"; nap 180; continue
  fi
  # daily token cap for all Codex loops together (state/daily-token-cap, default 40 M): alarm once, then stop starting
  cap=$(cat "$L/state/daily-token-cap" 2>/dev/null || echo 40000000); used=$(python3 -I "$L/bin/tokens-today.py" 2>/dev/null || echo 0)
  if [ "${used:-0}" -ge "$cap" ]; then
    f="$L/state/cap-alarm.$(date +%F)"; [ -e "$f" ] || { touch "$f"; "$L/bin/alarm.sh" "Agent-team" "Codex-looparna har nått dygnstaket ($used av $cap tokens). Inga nya körningar före midnatt."; }
    echo "$(date -u +%FT%TZ) daily token cap reached ($used/$cap): no start" >> "$L/logs/$name.log"; touch "$L/logs/$name.log"; nap 600; continue
  fi
  # Codex's quota is spent (a run of ours or the poller's found it): no start, no model, the shell waits. Every role waits;
  # the Coder does not hand its story to the poller (story AF).
  if [ "$Q" = 1 ] && provider_cooling codex; then
    qe=$(provider_end codex || true)
    echo "$(date -u +%FT%TZ) codex quota spent${qe:+ until $(provider_iso "$qe")}: no start, waiting without a model" >> "$L/logs/$name.log"
    touch "$L/logs/$name.log"; provider_hold codex 600 || true; continue
  fi
  idle=""
  date -u +%FT%TZ > "$L/state/$name.started"
  echo "$(date -u +%FT%TZ) start $role" >> "$L/logs/$name.log"
  t0=$(date +%s)
  touch "$L/state/$name.runmark"; c0=$(pgrep -f "codex exec" | wc -l | tr -d " ")
  off=$(wc -c < "$L/logs/$name.log" 2>/dev/null | tr -d " "); off=${off:-0}
  "$L/bin/role-codex.sh" "$role" >> "$L/logs/$name.log" 2>&1
  rc=$?
  # a run that finished clears the cooldown and the hit history, unless a hit was recorded after it started
  if [ "$Q" = 1 ] && [ "$rc" -eq 0 ]; then provider_ok codex "$t0"; fi
  # a failed run whose own output says the quota is spent starts the cooldown and the one alert
  if [ "$Q" = 1 ] && [ "$rc" -ne 0 ]; then
    tail -c +$((off+1)) "$L/logs/$name.log" > "$L/state/$name.lastrun" 2>/dev/null
    provider_hit codex "$L/state/$name.lastrun" && echo "$(date -u +%FT%TZ) $role: codex quota spent, cooling down" >> "$L/logs/$name.log"
  fi
  [ -s "$L/state/$name.model" ] && "$L/bin/measure.sh" "$name" "$clone" "$L/state/$name.runmark" "$c0" >> "$L/state/trial.log" 2>&1
  echo "$(date -u +%FT%TZ) $role exited rc=$rc" >> "$L/logs/$name.log"
  date -u +%FT%TZ > "$L/state/$name.exited"
  after=$({ printf '%s\n' "$("$L/bin/gate.sh" "$role" "$clone")"; cat .team/roles/*.md 2>/dev/null; } | shasum | cut -c1-40)
  if [ "$after" = "$now" ]; then echo 1 > "$L/state/$name.noop"; else echo 0 > "$L/state/$name.noop"; fi
  if [ "$rc" -eq 0 ]; then echo "$now" > "$sig"; nap 60; else nap 300; fi
done
