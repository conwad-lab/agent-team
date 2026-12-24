#!/bin/bash
# gate.sh <role> <clone>: decide in the shell, with no model call, whether a role has anything to do.
# Prints the lines that describe the work (nothing = idle). Exit 2 = board unreadable.
role="$1"; cd "$2" || exit 2
slug=$(basename "$(dirname "$2")")
# pause (Conny 2026-12-21, weekly quota): state/paused.<repo> present = no new work for any role there. A run already going is left alone.
[ -e "$HOME/agent-team-builds/local/state/paused.$slug" ] && exit 0
B=.claude/skills/agent-team/bin
err=$(mktemp); rows=$("$B/status" --tsv 2>"$err"); sr=$?; w=$(grep -c '^warning' "$err"); rm -f "$err"
# a failing status is an unreadable board, also without a warning line (else the board reads as idle)
[ "$w" = 0 ] && [ "$sr" = 0 ] || exit 2
heads() { while IFS=$'\t' read -r id rest; do [ -n "$id" ] && git for-each-ref --format='%(refname:short) %(objectname)' "refs/remotes/origin/feat/$id-*"; done; }
if [ "$role" = po ]; then
  pw=$("$B/po-wait" 0 1 2>/dev/null); rc=$?
  [ $rc = 2 ] && exit 2
  planned=$(printf '%s\n' "$rows" | awk -F'\t' '$2=="planned"||$2=="ready"' | grep -c .)
  next=$(awk '/^## /{q=($0 ~ /^## K[öo]/)} q && /^- \[ \] /' .team/ORDER.md 2>/dev/null)
  if [ $rc = 0 ] || { [ "$planned" -lt 5 ] && [ -n "$next" ]; }; then
    [ $rc = 0 ] && printf '%s\n' "$pw"
    echo "queue=$planned"; printf '%s\n' "$next"
    git ls-tree -r origin/HEAD -- .team/backlog .team/notes .team/ORDER.md 2>/dev/null | awk '{print $3}'
  fi
  exit 0
fi
mine=$(printf '%s\n' "$rows" | awk -F'\t' -v r="$role" '$4==r{print $1"\t"$2}')
# only the role's own rows and the heads of their branches: never the PR list or CI state in general
[ -z "$mine" ] && exit 0
printf '%s\n' "$mine"
printf '%s\n' "$mine" | heads
exit 0
