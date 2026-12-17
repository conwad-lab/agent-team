#!/usr/bin/env bash
# Real status and local git, no GitHub calls.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
export T PATH="$T/bin:$PATH" HOME="$T" CODEX_CLI_ENV="$T/config" GIT_CONFIG_NOSYSTEM=1
mkdir -p "$T/bin" "$T/o"
cat > "$T/config" <<CONFIG
ENABLED=1
CHAIN=1
HOST=test
ALLOW=Bot
REPOS=o/r
WORK_DIR=$T/work
GIT_BASE=file://$T
CONFIG
printf '#!/bin/sh\necho fixture\n' > "$T/bin/security"
cat > "$T/bin/gh" <<'GH'
#!/usr/bin/env bash
set -eu
[ "$GH_TOKEN" = fixture ]
case "$1" in
  auth) exit 0 ;;
  pr) case "${mode:-}" in
    warning) exit 1 ;;
    done) printf 'feat/002-x\t1\tMERGED\t2026-01-01\n' ;;
  esac; exit 0 ;;
esac
shift
[ "$1" != --paginate ] || shift
case "$1" in
  user) echo "${login:-bot}" ;;
  repos/o/r) echo main ;;
  repos/o/r/pulls\?state=open) if [ "$mode" = pr ]; then echo '[{}]'; else echo '[]'; fi ;;
  repos/o/r/issues\?labels=codex-cli\&state=open)
    if [ "$mode" = issue ] || { [ "$mode" = race ] && [ -s "$T/order" ]; }; then echo '[{"number":1}]'; else echo '[]'; fi ;;
  repos/o/r/issues\?state=all*)
    if [ "$mode" = stops ]; then
      echo '[{"number":2,"title":"012: old","state":"closed"},{"number":3,"title":"012: new","state":"open"}]'
    else echo '[]'; fi ;;
  repos/o/r/issues/4/comments)
    [ "$mode" != offline ] || exit 1
    touch "$T/posted" ;;
  repos/o/r/issues/2/comments*) echo '[{"body":"codex-cli: bounced\nReason: error"}]' ;;
  repos/o/r/issues/3/comments*) echo '[{"body":"codex-cli: blocked"}]' ;;
  repos/o/r/issues) jq -ec 'select(.labels==["codex-cli"])' >> "$T/creates"; echo 9 ;;
  repos/o/r/issues/9/comments) cat "${5#body=@}" >> "$T/order" ;;
  repos/o/r/issues/9) [[ "$*" == *state=closed* && "$*" == *"Duplicate of #1"* ]]; touch "$T/closed" ;;
  search/issues*) echo '{"items":[]}' ;;
  *) echo "unexpected $*" >&2; exit 1 ;;
esac
GH
chmod +x "$T/bin/"*
cd "$T"
git init -qb main o/r.git
cd o/r.git
mkdir -p .team/{plans,backlog,notes}
cat > AGENTS.md <<'SET'
## Team settings
- **Human-only paths:** `private/**`
- **Adversarial paths:** `auth/*`
- **Human-merge paths:** `db/**`
SET
for id in _000 001 002 003 004 005 006 007 008 009 010 011 012 013; do
  story=".team/backlog/$id-story.md"; plan=".team/plans/$id-slug.md"
  echo "title: Story $id" > "$story"
  builder=codex-cli; risk=plain; file=src/x
  case "$id" in
    001) echo 'parked-until: 002' >> "$story" ;;
    002) builder=claude ;;
    003) file=private/a/b ;;
    004) risk=data ;;
    005) risk=migration ;;
    006) risk=Human-only ;;
    007) file=auth/a ;;
    008) file=db/b ;;
    009) echo 'Rulebook story.' >> "$story" ;;
    010) plan=.team/plans/_010-slug.md ;;
    012) file=auth/b ;;
  esac
  printf '## Estimate\nbuilder: %s\nrisk: %s\n' "$builder" "$risk" > "$plan"
  [ "$id" != 011 ] || echo 'parked-until: 099' >> "$plan"
  [ "$id" != 012 ] || echo 'codex-model: sol — explanation' >> "$plan"
  printf '## Files\n- `%s`\n## Work order\n' "$file" >> "$plan"
  echo 'Goal: $(touch "$T/executed")' >> "$plan"
  [ "$id" != 012 ] || echo '## Plan attack' >> "$plan"
done
save() { git add .; git -c user.name=test -c user.email=test@example.org commit -qm fixture; }
save
export mode=normal
chain() { "$root/bin/codex-cli-chain" "$@"; }
chain --dry-run > "$T/dry"
grep -qx 'Model: sol' "$T/dry"
[ ! -e "$T/work" ] && [ ! -e "$T/creates" ] || exit 1
if login=other chain; then exit 1; fi
echo 'CHAIN=0' >> "$T/config"
chain
echo 'CHAIN=1' >> "$T/config"
for mode in pr issue warning; do chain; done
mode=normal
git branch feat/002-x
chain
sleep 1
echo note > .team/notes/002-x.md; save
chain
[ ! -e "$T/creates" ]
git branch -D feat/002-x >/dev/null
git -c user.name=test -c user.email=test@example.org revert --no-edit HEAD >/dev/null
mkdir -p "$T/work/.chain.lock"; echo 99999999 > "$T/work/.chain.lock/pid"
"$root/bin/codex-cli-poll"
[ ! -d "$T/work/.chain.lock" ]
jq -es 'length==1 and .[0].title=="012: Story 012"' "$T/creates" >/dev/null
cmp "$T/dry" "$T/order"
grep -qx 'Branch: feat/012-slug' "$T/order"
grep -qx 'Plan: .team/plans/012-slug.md' "$T/order"
grep -qx 'Chain: 1' "$T/order"
grep -Fxq 'Goal: $(touch "$T/executed")' "$T/order"
[ ! -e "$T/executed" ]
: > "$T/order"
mode=stops chain
grep -q '012.*blocked' "$T/work/runs.log"
grep -qx 'Branch: feat/013-slug' "$T/order"
grep -qx 'Model: astra' "$T/order"
: > "$T/order"
mode=race chain
[ -f "$T/closed" ]
mode=done chain --dry-run | grep -x 'Branch: feat/001-slug'
: > "$T/order"
mkdir -p "$T/work/pending"
printf 'o/r 4\ncodex-cli: bounced\n' > "$T/work/pending/run"
mode=offline "$root/bin/codex-cli-poll"
[ -f "$T/work/pending/run" ]
[ ! -s "$T/order" ]
"$root/bin/codex-cli-poll"
[ -f "$T/posted" ]
[ ! -e "$T/work/pending/run" ]
grep -qx 'Branch: feat/012-slug' "$T/order"

: > "$T/order"
echo '- **Human-only paths:** `src/*/private/**`' >> AGENTS.md
for id in 012 013; do
  plan=".team/plans/$id-slug.md"
  sed 's|^- `.*`$|- `src/foo/**`|' "$plan" > "$T/plan"
  mv "$T/plan" "$plan"
done
save
chain
[ ! -s "$T/order" ]
echo 'ok - chain board, gates, order, stops, lock and duplicate'
