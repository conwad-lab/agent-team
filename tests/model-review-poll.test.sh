#!/usr/bin/env bash
# tests for bin/model-review-poll with a fake gh, a fake agy and the real bin/model-review. Run: bash tests/model-review-poll.test.sh
set -u
SKILL="$(cd "$(dirname "$0")/.." && pwd)"
T="$(cd "$(mktemp -d)" && pwd -P)"; trap 'rm -rf "$T"' EXIT
fail=0; n=0
ok()  { n=$((n+1)); echo "ok $n - $1"; }
nok() { n=$((n+1)); fail=1; echo "not ok $n - $1"; }
check() { if eval "$2"; then ok "$1"; else nok "$1"; sed 's/^/# /' "$T/out" | head -20; fi; }
BOT='chatgpt-codex-connector[bot]'
C=2222222222222222222222222222222222222222   # the last code commit
H=1111111111111111111111111111111111111111   # the head: a review-file commit above it
O=3333333333333333333333333333333333333333   # an older commit
N=4444444444444444444444444444444444444444   # a head pushed later
QUOTA='You have reached your Codex usage limits for code reviews.'
mkdir -p "$T/bin" "$T/home"
cat > "$T/bin/gh" <<'G'
#!/usr/bin/env bash
# answers from $FIX/<path without its query>, applies --jq with the real jq; <file>.fail makes the call fail;
# <file>.next replaces the file once <file>.after calls have read it (a push between two reads)
echo "$*" >> "$FIX/calls"
[ -n "${GH_TOKEN:-}" ] || { echo "no token" >&2; exit 1; }
case "$1" in
  workflow) exit 0 ;;
  run) printf 'completed\tsuccess\n'; exit 0 ;;
esac
shift; expr=""; url=""; post=0
while [ $# -gt 0 ]; do
  case "$1" in --jq) expr=$2; shift 2 ;; -X) [ "$2" = POST ] && post=1; shift 2 ;; -H) [ "$2" = 'Accept: application/vnd.github.diff' ] && { echo "diff --git a/x b/x"; exit 0; }; shift 2 ;;
    -f) shift 2 ;; --paginate) shift ;; *) url=$1; shift ;; esac
done
[ "$post" = 0 ] || exit 0
f="$FIX/$(printf '%s' "${url%%\?*}" | tr -c 'A-Za-z0-9' '_')"
[ -f "$f.fail" ] && { echo "gh: HTTP 502" >&2; exit 1; }
[ -f "$f" ] || case "$url" in */reactions|*/reviews*) echo '[]' > "$f" ;; *) echo "gh: Not Found (HTTP 404) $url" >&2; exit 1 ;; esac
if [ -n "$expr" ]; then jq -r "$expr" < "$f"; else cat "$f"; fi
if [ -f "$f.next" ]; then k=$(cat "$f.after"); if [ "$k" -le 1 ]; then mv "$f.next" "$f"; else echo $((k-1)) > "$f.after"; fi; fi
G
cat > "$T/bin/agy" <<'G'
#!/usr/bin/env bash
# the working directory is model-review's; this file's own directory holds the behaviour
d="$(cd "$(dirname "$0")" && pwd)"
echo "run token=${GH_TOKEN:-none}" >> "$d/agy.calls"; printf '%s\n' "$@" > "$d/agy.args"
. "$d/agy.do"
G
printf '#!/bin/sh\necho tok-123\n' > "$T/bin/security"; printf '#!/bin/sh\nexit 0\n' > "$T/bin/sleep"
chmod +x "$T/bin/"*
ago() { jq -rn --argjson s $(( $(date +%s) - $1 )) '$s|todateiso8601'; }
put() { cat > "$FIX/$(printf '%s' "$1" | tr -c 'A-Za-z0-9' '_')"; }
f_of() { printf '%s/%s' "$FIX" "$(printf '%s' "$1" | tr -c 'A-Za-z0-9' '_')"; }
P=repos/o/r/pulls/7
CID=100
c() { CID=$((CID+1)); jq -n --arg u "$1" --arg t "$(ago "$2")" --arg b "$3" --argjson i "${4:-$CID}" '{id:$i,user:{login:$u},created_at:$t,body:$b}'; }   # c LOGIN AGO BODY [ID]
comments() { jq -s . | put "repos/o/r/issues/${1:-7}/comments"; }
prjson() { # prjson NUM [jq edit]
  jq -n --argjson n "$1" --arg h "$H" '{number:$n,state:"open",draft:true,title:"BB: x",body:"text",changed_files:2,user:{login:"Conwad-lab"},head:{sha:$h,ref:"feat/x",repo:{full_name:"o/r"}},base:{ref:"main"}}' | jq "${2:-.}"; }
pull() { prjson 7 "${1:-.}" > "$T/p7"; put "$P" < "$T/p7"; jq -s . "$T/p7" | put repos/o/r/pulls; }
files() { jq -Rn '[inputs | split(">") | if length == 2 then {filename:.[1],previous_filename:.[0],status:"renamed"} else {filename:.[0],status:"modified"} end]' | put "$P/files"; }
agents() { printf '# x\n\n## Team settings\n\n- **merge:** auto\n%s\n\n## Other\n' "$1" | put repos/o/r/contents/AGENTS.md; }
conf() { printf 'ENABLED=1\nHOST=testmac\nWORK_DIR="%s/work"\nREPOS="o/r"\nALLOW="conwad-lab"\n%s\n' "$T" "${1-REVIEW_REPOS=\"o/r\"}" > "$T/conf"; }
setup() {
  FIX="$T/fix"; export FIX; rm -rf "$FIX" "$T/work"; mkdir -p "$FIX" "$T/work"; : > "$FIX/calls"; rm -f "$T/bin/agy.calls"
  conf; echo 'printf "No findings.\nVERDICT: CLEAN\n"' > "$T/bin/agy.do"
  put repos/o/r <<< '{"default_branch":"main"}'
  pull; printf 'src/a.txt\n.team/reviews/x.md\n' | files; agents '- **Human-only paths:** none <!-- c -->'
  jq -n --arg o "$O" --arg c "$C" --arg h "$H" '[$o,$c,$h] | map({sha:.,commit:{message:"fix"}})' | put "$P/commits"
  put "repos/o/r/commits/$H" <<< '{"files":[{"filename":".team/reviews/x.md"}]}'
  put "repos/o/r/commits/$C" <<< '{"files":[{"filename":"src/a.txt"}]}'
  put "repos/o/r/git/trees/$H" <<< '{"truncated":false,"tree":[{"path":"src/a.txt","mode":"100644","size":5},{"path":".team/reviews/x.md","mode":"100644","size":5}]}'
  echo text | put repos/o/r/contents/src/a.txt; echo text | put repos/o/r/contents/.team/reviews/x.md
  { c conwad-lab 7200 '@codex review' 11; c "$BOT" 7100 "$QUOTA"; } | comments
}
run() { HOME="$T/home" CODEX_CLI_ENV="$T/conf" PATH="$T/bin:$PATH" "${BASH_BIN:-bash}" "$SKILL/bin/model-review-poll" "$@" > "$T/out" 2>&1; rc=$?; }
reviewed() { [ -f "$T/bin/agy.calls" ]; }
dispatched() { grep -q '^workflow run agent-team-model-review.yml' "$FIX/calls"; }
posted() { grep -q -e '-X POST' "$FIX/calls"; }
tries() { cat "$T/work/.review/o-r-7-$C" 2>/dev/null || echo none; }
skipped() { ! reviewed && ! dispatched && grep -q "skip o/r#7: $1" "$T/out"; }
no() { run --dry-run; check "$1" "skipped '$2'"; }   # no NAME REASON: a dry run says why

# ---- the review itself
setup; run
check "a PR waiting on the quota is reviewed and its receipt run started for the head" '[ $rc = 0 ] && dispatched && grep -q -e "-f sha=$H" "$FIX/calls" && [ "$(tries)" = 1 ] && grep -q "o/r#7 2222222 reviewed" $T/work/reviews.log'
check "agy never sees the GitHub token and gets the script's own flags" 'grep -qx "run token=none" $T/bin/agy.calls && grep -qx -- "--sandbox" $T/bin/agy.args'
check "the lock is gone after the tick" '[ ! -e $T/work/.lock.review ]'
setup; run --dry-run
check "dry run names the PR, runs and posts nothing" '[ $rc = 0 ] && grep -q "would review o/r#7, head $H" $T/out && ! reviewed && ! dispatched && ! posted && [ "$(tries)" = none ] && [ ! -e $T/work/reviews.log ]'

# ---- off by default
setup; conf ''; REVIEW_REPOS=o/r run
check "without REVIEW_REPOS in the config nothing is read, whatever the environment says" '[ $rc = 0 ] && [ ! -s $FIX/calls ]'
setup; conf 'REVIEW_REPOS="o/r"
ENABLED=0'; run
check "a host that is not enabled does nothing" '[ $rc = 0 ] && [ ! -s $FIX/calls ]'

# ---- 1: Codex's quota, and only that
setup; c conwad-lab 7200 '@codex review' | comments; no "no answer yet is no quota stop" "Codex.s latest answer"
setup; { c "$BOT" 7100 "$QUOTA"; c "$BOT" 3600 'Something went wrong.'; } | comments; no "a later Codex comment ends the streak" "Codex.s latest answer"
setup; { c "$BOT" 7100 "$QUOTA"; c conwad-lab 3600 '@codex review' 12; } | comments
put repos/o/r/issues/comments/12/reactions <<< "[{\"user\":{\"login\":\"$BOT\"},\"content\":\"+1\",\"created_at\":\"$(ago 3000)\"}]"; no "a later 👍 ends the streak" "Codex.s latest answer"
setup; { c "$BOT" 7100 "$QUOTA"; c conwad-lab 600 '@codex review' 12; } | comments
put repos/o/r/issues/comments/12/reactions <<< "[{\"user\":{\"login\":\"$BOT\"},\"content\":\"eyes\"}]"; no "Codex has 👀 on a later request: it is running" "Codex is working"
summary() { printf '<!-- codex-pull-request-review-summary -->\n<!-- codex-review-state:v1 &#123;"code_review":&#123;"commit_sha":"%s","has_any_findings":false,"has_unresolved_findings":false,"status":"%s"&#125;' "$1" "$2"; }
setup; { c "$BOT" 7100 "$(summary $C completed)"; c "$BOT" 7000 "$QUOTA"; } | comments; no "M2: a completed summary for the code commit under an open streak" "Codex has reviewed 2222222 (summary)"
setup; { c "$BOT" 7100 "$(summary $C running)"; c "$BOT" 7000 "$QUOTA"; } | comments; no "a running summary for the code commit" "Codex is reviewing 2222222"
setup; { c "$BOT" 7100 "$(summary $O completed)"; c "$BOT" 7000 "$QUOTA"; } | comments; run; check "M2: a completed summary for an older commit does not stop the review" dispatched
setup; { c "$BOT" 7100 "$(summary $C failed)"; c "$BOT" 7000 "$QUOTA"; } | comments; run; check "a failed summary is no finished review" dispatched
setup; put "$P/reviews" <<< "[{\"id\":1,\"user\":{\"login\":\"$BOT\"},\"commit_id\":\"$C\",\"submitted_at\":\"$(ago 9000)\"}]"; no "M2: a finished review, then a quota reply to an extra request" "Codex has reviewed 2222222 (review)"
setup; put "$P/reviews" <<< "[{\"id\":1,\"user\":{\"login\":\"$BOT\"},\"commit_id\":\"$O\",\"submitted_at\":\"$(ago 9000)\"}]"; run; check "M2: a review of an older commit does not stop it" dispatched
setup; { c "$BOT" 9000 $'<!-- codex-review-receipt:v1 -->\n**Reviewed commit:** `2222222222`'; c "$BOT" 7000 "$QUOTA"; } | comments; no "M2: a receipt for the code commit, then a quota reply" "Codex has reviewed 2222222 (receipt)"
setup; touch "$(f_of "$P/reviews").fail"; no "reviews that cannot be read: skipped" "Codex.s answers could not be read"

# ---- 2: which PRs
setup; pull '.head.repo.full_name="x/r"'; no "a head from another repo" "the head comes from another repo"
setup; pull '.user.login="stranger"'; no "opened by a login outside ALLOW" "opened by stranger"
setup; pull '.title="board: tidy"'; no "a board PR" "a board PR"
setup; pull '.base.ref="dev"'; no "another base branch" "the base is not main"

# ---- 3: paths
setup; printf 'supabase/migrations/1.sql\nsrc/a.txt\n' | files; no "a migration" "supabase/migrations/1.sql is a migration"
setup; printf 'supabase/migrations/1.sql>docs/1.sql\nsrc/a.txt\n' | files; no "a rename out of supabase/migrations/" "supabase/migrations/1.sql is a migration"
setup; printf 'apps/web/supabase/migrations/1.sql\nsrc/a.txt\n' | files; no "a migration in a package below the root" "apps/web/supabase/migrations/1.sql is a migration"
setup; agents '- **Human-only paths:** `src/content/**`, `legal`'; printf 'src/content/a/b.md\nsrc/a.txt\n' | files; no "a Human-only glob" "src/content/a/b.md is on Human-only paths"
setup; agents '- **Human-only paths:** `src/content/**`, `legal`'; printf 'legal/x.md>src/x.md\nsrc/a.txt\n' | files; no "a rename out of a Human-only directory" "legal/x.md is on Human-only paths"
setup; agents '- **Human-only paths:** everything legal'; no "a Human-only line that is not globs" "the Human-only paths line cannot be read"
setup; rm "$(f_of repos/o/r/contents/AGENTS.md)"; no "no AGENTS.md" "AGENTS.md could not be read"
setup; echo '# x' | put repos/o/r/contents/AGENTS.md; no "AGENTS.md without Team settings" "AGENTS.md has no Team settings"
setup; touch "$(f_of "$P/files").fail"; no "a file list that cannot be read" "the file list could not be read"
setup; pull '.changed_files=3'; no "a file list that is not whole" "the file list is not whole"
setup; put "$P/files" <<< '[{"filename":"a\nb"},{"filename":"c"}]'; no "a file name with a line break" "a file name holds a line break"
setup; touch "$(f_of "$P/commits").fail"; no "a commit list that cannot be read" "the commits could not be read"

# ---- 4: Gemini's own builds
setup; pull '.body="x\nBuilt-by: agy"'; no "built by agy" "built by Gemini or agy"
setup; jq -n --arg c "$C" --arg h "$H" '[{sha:$c,commit:{message:"x\n\nCo-Authored-By: Gemini <g@x>"}},{sha:$h,commit:{message:"y"}}]' | put "$P/commits"; no "a Gemini co-author" "built by Gemini or agy"

# ---- 5: one review per code commit
rec() { printf '<!-- gemini-review-receipt:v1 -->\n**Reviewed commit:** `%s`\n\nM1 x\nVERDICT: FINDINGS' "$1"; }
setup; { c "$BOT" 7100 "$QUOTA"; c 'github-actions[bot]' 5000 "$(rec $C)"; } | comments; no "a receipt with findings for the code commit is never re-rolled" "a Gemini receipt covers 2222222"
setup; { c "$BOT" 7100 "$QUOTA"; c 'github-actions[bot]' 5000 "$(rec $H)"; } | comments; no "a receipt for the review-only head above it" "a Gemini receipt covers 2222222"
setup; { c "$BOT" 7100 "$QUOTA"; c 'github-actions[bot]' 5000 "$(rec $O)"; } | comments; run; check "a receipt for an older commit does not count" dispatched
setup; { c "$BOT" 7100 "$QUOTA"; c conwad-lab 5000 "$(rec $C)"; } | comments; run; check "a receipt by another login does not count" dispatched

# a long file list must not turn a code commit into a review-only one (SIGPIPE under pipefail, Codex on #99)
setup; { c "$BOT" 7100 "$(summary $H completed)"; c "$BOT" 7000 "$QUOTA"; } | comments
jq -n '{files:[range(4000) | {filename:"src/a/rather/long/directory/name/to/fill/the/pipe/buffer/file-\(.).txt"}] | .[0:2900]}' | put "repos/o/r/commits/$H"
no "a code commit with 2900 files is the code commit" "Codex has reviewed 1111111 (summary)"

# ---- tries
setup; echo 'echo "How can I help?"' > "$T/bin/agy.do"; run
check "a run that posted nothing is counted, and nothing is said yet" '[ "$(tries)" = 1 ] && ! dispatched && ! posted && grep -q "try 1 failed: the answer does not end" $T/work/reviews.log'
run
check "the second failure: one log line and one PR comment" '[ "$(tries)" = 2 ] && [ "$(grep -c -e "-X POST.*Gemini review failed twice, head $H" $FIX/calls)" = 1 ] && [ "$(grep -c "gave up" $T/work/reviews.log)" = 1 ]'
rm "$T/bin/agy.calls"; run
check "a third tick neither runs nor repeats the comment" '! reviewed && [ "$(grep -c "failed twice" $FIX/calls)" = 1 ]'
setup; mkdir -p "$T/work/.review"; echo 2 > "$T/work/.review/o-r-7-$C"; run
check "a second try that was killed before it could say so is said by the next tick" '! reviewed && grep -q "failed twice" $FIX/calls'

# ---- M1: one head for the checks, the try and the review
setup; prjson 7 ".head.sha=\"$N\"" > "$(f_of "$P").next"; echo 1 > "$(f_of "$P").after"; run
check "M1: a push during the checks: nothing runs and no try is logged" '! reviewed && ! dispatched && [ "$(tries)" = none ] && [ ! -e $T/work/reviews.log ]'
setup; prjson 7 ".head.sha=\"$N\"" > "$(f_of "$P").next"; echo 2 > "$(f_of "$P").after"; run
check "M1: a push between the checks and model-review: stopped before the review, no try, no log line" '[ $rc = 0 ] && ! reviewed && ! dispatched && [ "$(tries)" = none ] && [ ! -e $T/work/reviews.log ] && grep -q "nothing reviewed" $T/out'
setup; mkdir -p "$T/work/.review"; echo 1 > "$T/work/.review/o-r-7-$C"; prjson 7 ".head.sha=\"$N\"" > "$(f_of "$P").next"; echo 2 > "$(f_of "$P").after"; run
check "M1: an earlier try stays counted when the head moves" '[ "$(tries)" = 1 ]'
setup; prjson 7 ".head.sha=\"$N\"" > "$(f_of "$P").next"; echo 3 > "$(f_of "$P").after"; run
check "M1: a push while the material is gathered: Gemini never sees it, no try, no log line" '! reviewed && ! dispatched && [ "$(tries)" = none ] && [ ! -e $T/work/reviews.log ]'
setup; prjson 7 ".head.sha=\"$N\"" > "$(f_of "$P").next"; echo 4 > "$(f_of "$P").after"; run
check "M1: a push during the review: nothing posted, the try counts" 'reviewed && ! dispatched && [ "$(tries)" = 1 ]'

# ---- Gemini's quota
setup; echo 'echo "error: Individual quota reached. Resets in 3h0m0s." >&2; exit 1' > "$T/bin/agy.do"; run
check "a quota error on agy's stderr starts the shared cooldown and is no try" '[ -s $T/work/.provider-out.agy ] && [ "$(tries)" = none ] && grep -q "quota is spent" $T/work/reviews.log'
rm "$T/bin/agy.calls"; : > "$FIX/calls"; run
check "no review starts and nothing is read while agy cools down" '[ $rc = 0 ] && ! reviewed && [ ! -s $FIX/calls ]'
setup; echo 'echo "error: Individual quota reached. Resets in 3h0m0s."; exit 1' > "$T/bin/agy.do"; run
check "the same on agy's stdout, which model-review swallows" '[ -s $T/work/.provider-out.agy ] && [ "$(tries)" = none ] && [ $(( $(cat $T/work/.provider-out.agy) - $(date +%s) )) -gt 10000 ]'
setup; echo 'for i in 1 2 3 4 5 6; do echo "line $i"; done; echo "error: rate limit exceeded is what the test prints"' > "$T/bin/agy.do"; run
check "a review text that quotes a quota error is a failed try, no cooldown" '[ ! -e $T/work/.provider-out.agy ] && [ "$(tries)" = 1 ]'

# ---- order and lock
setup; prjson 8 > "$T/p8"; put repos/o/r/pulls/8 < "$T/p8"; jq -s . "$T/p7" "$T/p8" | put repos/o/r/pulls
c "$BOT" 90000 "$QUOTA" | comments 8; cp "$(f_of "$P/commits")" "$(f_of repos/o/r/pulls/8/commits)"; cp "$(f_of "$P/files")" "$(f_of repos/o/r/pulls/8/files)"; run
check "the oldest quota wait goes first, one PR per tick" '[ "$(grep -c "^workflow run" $FIX/calls)" = 1 ] && grep -q "^workflow run.* -f pr=8 " $FIX/calls'
setup; mkdir "$T/work/.lock.review"; echo $$ > "$T/work/.lock.review/pid"; run
check "a live holder's lock: the tick ends" '[ $rc = 0 ] && ! reviewed && [ -d $T/work/.lock.review ]'
setup; mkdir "$T/work/.lock.review"; echo 99999999 > "$T/work/.lock.review/pid"; run
check "a dead holder's lock is taken over" 'dispatched && [ ! -e $T/work/.lock.review ]'
setup; mkdir "$T/work/.lock.review"; echo $$ > "$T/work/.lock.review/pid"; touch -t 202001010000 "$T/work/.lock.review"; run
check "a lock older than an hour is taken over" dispatched

echo "1..$n"; exit $fail
