#!/usr/bin/env bash
# Check the real reading lists, then break one requirement at a time in a copy.
# Run: bash tests/reading.test.sh
set -u
SKILL="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)" || exit 1
trap 'rm -rf "$T"' EXIT
fail=0; n=0
ok()  { n=$((n+1)); echo "ok $n - $1"; }
nok() { n=$((n+1)); fail=1; echo "not ok $n - $1"; }
check() { if eval "$2"; then ok "$1"; else nok "$1"; fi; }
run() { rc=0; "$SKILL/bin/reading" "$@" > "$T/out" 2> "$T/err" || rc=$?; }

valid_total() {
  awk -v list="$1" '
    /^## / { active = ($0 == "## " list); next }
    active && /^[0-9]+ - / { words += $1 }
    active && /^total / {
      ok = (words > 0 && words == $2 && words <= 2000 && $3 == "of" && $4 == 2000)
      active = 0
    }
    END { exit !ok }
  ' "$T/out"
}

unset READING_BUDGET
run
check "(a) real tree → 0" '[ "$rc" = 0 ]'
for list in "cloud coordinator" "cloud builder" "cloud judge" "cloud attacker" "host judge" "host planner"; do
  check "(a) $list start items sum to the reported total, at most 2000" 'valid_total "$list"'
done

READING_BUDGET=100 run
check "(b) budget of 100 → 1" '[ "$rc" = 1 ] && grep -q "over budget 100" "$T/err"'

R="$T/repo"
mkdir "$R" && cp -R "$SKILL/team" "$R/" || exit 1
builder() { run --root "$R" builder cloud; }
builder
check "(c) builder list in the copy → 0" '[ "$rc" = 0 ]'
sed 's/§ Scope$/§ Missing section/' "$SKILL/team/READING.md" > "$R/team/READING.md"
builder
check "(c) missing section → 1" '[ "$rc" = 1 ] && grep -q "Missing section" "$T/err"'
sed 's|team/roles/coder.md|team/missing.md|' "$SKILL/team/READING.md" > "$R/team/READING.md"
builder
check "(c) missing file → 1" '[ "$rc" = 1 ] && grep -q "team/missing.md" "$T/err"'
awk '/^## / { skip = ($0 == "## cloud builder") } !skip' "$SKILL/team/READING.md" > "$R/team/READING.md"
run --root "$R"
check "(d) removing the whole builder list still leaves its rules uncovered → 1" '[ "$rc" = 1 ] && grep -q "cloud builder missing" "$T/err"'
awk '/^## / { in_builder = ($0 == "## cloud builder") }
     in_builder && $0 == "- team/CLOUD.md § Quota" { next }
     { print }' "$SKILL/team/READING.md" > "$R/team/READING.md"
builder
check "(d) the mid-line [Q1] reference in Flow cannot replace Quota → 1" '[ "$rc" = 1 ] && grep -Fq "cloud builder missing [Q1] from team/CLOUD.md" "$T/err"'
cp "$SKILL/team/READING.md" "$R/team/"

sed '/^\[P3\] /s/ § Rules$/ § Example/' "$SKILL/team/WHY.md" > "$R/team/WHY.md"
builder
check "(d) a whole-file item still needs [P3] in its declared section → 1" '[ "$rc" = 1 ] && grep -Fq "cloud builder missing [P3] from team/PARTS.md § Example" "$T/err"'
cp "$SKILL/team/WHY.md" "$R/team/"

echo '[Z99] Extra rule — binds: builder — home: team/TEAM.md' >> "$R/team/WHY.md"
printf '\n## Outside the list\n\nExtra rule. [Z99]\n' >> "$R/team/TEAM.md"
builder
check "(d) rule outside the builder list → 1" '[ "$rc" = 1 ] && grep -q "Z99" "$T/err"'
echo '(see [Z99])' >> "$R/team/templates/response.md"
builder
check "(d) reference in another file → 1" '[ "$rc" = 1 ] && grep -q "Z99.*team/TEAM.md" "$T/err"'
cp "$SKILL/team/WHY.md" "$SKILL/team/TEAM.md" "$R/team/"
cp "$SKILL/team/templates/response.md" "$R/team/templates/"

echo '[Z99] Rule without a binding — home: team/TEAM.md' >> "$R/team/WHY.md"
builder
check "(e) missing binds → 1" '[ "$rc" = 1 ] && grep -q "binds:" "$T/err"'
cp "$SKILL/team/WHY.md" "$R/team/"

awk '{ print } /^## Scope$/ { print "wait-for" }' "$SKILL/team/roles/coder.md" > "$R/team/roles/coder.md"
builder
check "(f) wait-for in start text → 1" '[ "$rc" = 1 ] && grep -q "wait-for" "$T/err"'
cp "$SKILL/team/roles/coder.md" "$R/team/roles/"

sed 's|team/templates/response.md — when .*|team/templates/response.md|' "$SKILL/team/READING.md" > "$R/team/READING.md"
builder
check "(g) on-demand item without a condition → 1" '[ "$rc" = 1 ] && grep -q "when" "$T/err"'

if [ -e "$SKILL/.git" ] && git -C "$SKILL" rev-parse --verify --quiet origin/main >/dev/null; then
  main_words="$(git -C "$SKILL" show origin/main:team/CLOUD.md | wc -w)"
  words="$(wc -w < "$SKILL/team/CLOUD.md")"
  check "(h) team/CLOUD.md is no longer than main ($words vs $main_words words)" '[ "$words" -le "$main_words" ]'
else
  ok "(h) team/CLOUD.md # skip no checkout or no origin/main"
fi

echo "1..$n"; exit $fail
