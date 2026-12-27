#!/usr/bin/env bash
# tests for bin/codex-cli-poll and bin/codex-cli-install --dry-run, with a fake gh (issue and comment state in
# files), a fake codex (behaviour per test), a fake security and a local bare repo as GitHub.
# Run: bash tests/codex-cli.test.sh
set -u
SKILL="$(cd "$(dirname "$0")/.." && pwd)"
# the real path: on macOS mktemp gives /var/folders/..., a link to /private/var, and the poller resolves what it mounts
T="$(cd "$(mktemp -d)" && pwd -P)"; trap 'rm -rf "$T"' EXIT
fail=0; n=0
ok()  { n=$((n+1)); echo "ok $n - $1"; }
nok() { n=$((n+1)); fail=1; echo "not ok $n - $1"; }
check() { if eval "$2"; then ok "$1"; else nok "$1"; fi; }
# a line count as a bare number: BSD wc (macOS) pads it with spaces, and a padded count never equals "2" as text
count() { wc -l | tr -d ' '; }

FAKE_TOKEN="github_pat_FAKE0123456789abcdefghijkl"
ST="$T/state"; mkdir -p "$T/bin" "$T/home/.codex/sessions"
export ST FAKE_TOKEN FAKE_ME=conwad-lab GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1

cat > "$T/bin/gh" <<'G'
#!/usr/bin/env bash
# fake gh api: state in $ST (issue_<n>.json, comments_<n>.json, pulls.json; repo_<n> names an issue's repo, o/r by default,
# pulls_r2.json for o/r2), every call logged to $ST/calls
set -u
[ "$1" = api ] || { echo "fake gh: only api" >&2; exit 1; }
shift
url=""; method=GET; body=""; input=""; jqf=""; tokseen="${GH_TOKEN:-}"
while [ $# -gt 0 ]; do
  case "$1" in
    -X|--method) method="$2"; shift 2 ;;
    -f|-F) case "$2" in body=*) body="${2#body=}" ;; esac; shift 2 ;;
    --input) input="$2"; shift 2 ;;
    --jq|-q) jqf="$2"; shift 2 ;;
    --paginate) shift ;;
    *) [ -z "$url" ] && url="$1"; shift ;;
  esac
done
echo "$method $url" >> "$ST/calls"
[ "$tokseen" = "$FAKE_TOKEN" ] || echo "NO-TOKEN $url" >> "$ST/calls"
out() { if [ -n "$jqf" ]; then jq -r "$jqf"; else cat; fi; }
num() { printf '%s' "$url" | sed -E 's#^repos/[^/]+/[^/]+/issues/([0-9]+).*#\1#'; }
case "$method $url" in
  "GET search/issues"*)
    for f in "$ST"/issue_*.json; do
      [ -f "$f" ] || continue
      n="${f##*/issue_}"; n="${n%.json}"; rp=o/r; [ -f "$ST/repo_$n" ] && rp="$(cat "$ST/repo_$n")"
      jq -c --arg rp "$rp" 'select(.state=="open" and ([.labels[].name]|index("codex-cli"))) | . + {rp: $rp}' "$f"
    done | jq -s '{items: map({repository_url: ("https://api.github.com/repos/" + .rp), number})}' | out ;;
  "GET user") echo "{\"login\":\"$FAKE_ME\"}" | out ;;
  "GET repos/o/r"|"GET repos/o/r2") echo '{"default_branch":"main"}' | out ;;
  "GET repos/o/"*"/issues/"*"/comments"*)
    if [ -f "$ST/hook_fail_reread" ] && grep -q "codex-cli: started" "$ST/comments_$(num).json"; then echo "HTTP 502" >&2; exit 1; fi
    cat "$ST/comments_$(num).json" | out ;;
  "POST repos/o/"*"/issues/"*"/comments")
    i="$(num)"; c="$ST/comments_$i.json"
    first="$(printf '%s\n' "$body" | head -1)"
    if [ -f "$ST/hook_fail_outcome" ] && [ "$first" = "codex-cli: done" ]; then rm -f "$ST/hook_fail_outcome"; echo "HTTP 503" >&2; exit 1; fi
    if [ -f "$ST/hook_fail_bounce" ] && [ "$first" = "codex-cli: bounced" ]; then rm -f "$ST/hook_fail_bounce"; echo "HTTP 503" >&2; exit 1; fi
    if [ -f "$ST/hook_race" ] && [[ "$first" == "codex-cli: started "* ]]; then
      jq --arg b "codex-cli: started other-run on mini for ${first##* for }" '. + [{id: 1500, user: {login: "conwad-lab"}, body: $b}]' "$c" > "$c.n" && mv "$c.n" "$c"
    fi
    if [ -f "$ST/hook_unlabel" ] && [[ "$first" == "codex-cli: started "* ]]; then
      jq '.labels = []' "$ST/issue_$i.json" > "$ST/x" && mv "$ST/x" "$ST/issue_$i.json"
    fi
    id=$(( $(jq '[.[].id] | max // 1000' "$c") + 100 ))
    jq --argjson id "$id" --arg b "$body" --arg u "$FAKE_ME" '. + [{id: $id, user: {login: $u}, body: $b}]' "$c" > "$c.n" && mv "$c.n" "$c"
    if [ -f "$ST/hook_lose_claim" ] && [[ "$first" == "codex-cli: started "* ]]; then rm -f "$ST/hook_lose_claim"; echo "HTTP 502" >&2; exit 1; fi
    echo "{\"id\":$id}" | out ;;
  "DELETE repos/o/r/issues/5/labels/codex-cli")
    jq '.labels=[]' "$ST/issue_5.json" > "$ST/tmp" && mv "$ST/tmp" "$ST/issue_5.json" ;;
  "DELETE repos/o/"*"/issues/comments/"*)
    id="${url##*/}"
    for c in "$ST"/comments_*.json; do jq --argjson id "$id" 'map(select(.id != $id))' "$c" > "$c.n" && mv "$c.n" "$c"; done ;;
  "GET repos/o/"*"/issues/"*) cat "$ST/issue_$(num).json" | out ;;
  "GET repos/o/"*"/pulls?"*) pf="$ST/pulls.json"; case "$url" in repos/o/r2/*) pf="$ST/pulls_r2.json" ;; esac
    cat "$pf" 2>/dev/null | jq '[.[] | select(.state=="open")]' | out ;;
  "POST repos/o/"*"/pulls")
    pf="$ST/pulls.json"; pn=77; case "$url" in repos/o/r2/*) pf="$ST/pulls_r2.json"; pn=78 ;; esac
    jq --argjson n "$pn" --arg u "https://github.com/o/r/pull/$pn" '. + {state: "open", html_url: $u, number: $n}' "$input" > "$ST/pr_new_$pn.json"
    jq -s '.' "$ST/pr_new_$pn.json" > "$pf"
    out < "$ST/pr_new_$pn.json" ;;
  *) echo "fake gh: unhandled $method $url" >&2; exit 1 ;;
esac
G

cat > "$T/bin/codex" <<'C'
#!/usr/bin/env bash
# fake codex exec: behaviour from $ST/mode; records argv, env and the prompt
set -u
last=""; prev=""
for a in "$@"; do [ "$prev" = -o ] && last="$a"; prev="$a"; done
mode="$(cat "$ST/mode")"   # read before codex_args appears: a test that waits for that file may then change the mode for the next run
echo "$*" > "$ST/codex_args"
echo codex >> "$ST/order"
env > "$ST/codex_env"
cat > "$ST/prompt"
sess="$HOME/.codex/sessions/s-$$.jsonl"
printf '{"start":1,"cwd":"%s"}\n' "$PWD" > "$sess"
case "$mode" in
  ok)       echo hi > hello.txt; printf -- '- AC1: hello.txt written\n\nHinder: inga\n' > "$last" ;;
  nohinder) echo hi > hello.txt; printf 'done, all good\n' > "$last" ;;
  hinder)   echo hi > hello.txt; printf 'partial\nHinder: the plan does not say which file holds the config\n' > "$last" ;;
  netonly)  echo hi > hello.txt; printf 'Hinder: npm ci needs network, which the sandbox does not have; could not run the tests offline\n' > "$last" ;;
  netnosemi) echo hi > hello.txt; printf 'Hinder: npm ci needs network, and the plan does not say which file holds the config\n' > "$last" ;;
  netregistry) echo hi > hello.txt; printf 'Hinder: the plan does not specify which registry to publish to\n' > "$last" ;;
  netmixed) echo hi > hello.txt; printf 'Hinder: npm ci needs network; the plan does not say which file holds the config\n' > "$last" ;;
  token)    echo "t=$FAKE_TOKEN" > hello.txt; printf 'Hinder: inga\n' > "$last" ;;
  lockfile) printf '      "integrity": "sha512-Zk3b1//0abcdefghijklmnopqrstuvwxyzABCDEFGH+x/y9w==",\n  "token_uri": "https://oauth2.googleapis.com/token"\n' > hello.txt; printf 'saw sha512-Zk3b1//0abcdefghijklmnopqrstuvwxyzABCDEFGH\n\nHinder: inga\n' > "$last" ;;
  github)   echo hi > hello.txt; mkdir -p .github/workflows; echo x > .github/workflows/x.yml; printf 'Hinder: inga\n' > "$last" ;;
  listed)   echo hi > hello.txt; mkdir -p .github/workflows; echo x > .github/workflows/ci.yml; printf 'Hinder: inga\n' > "$last" ;;
  redtoken) echo "t=$FAKE_TOKEN" > other.txt; printf 'Hinder: inga\n' > "$last" ;;
  red)      echo bye > other.txt; printf 'Hinder: inga\n' > "$last" ;;
  stall)    sleep 30 ;;
  quietend) sleep 3; echo hi > hello.txt; printf 'Hinder: inga\n' > "$last" ;;
  # five lines a second: the poller counts whole seconds, so at STALL_SEC=2 a silence of just over one second can be a stall
  slow)     n=0; while [ ! -f "$ST/release" ] && [ "$n" -lt 200 ]; do echo x >> "$sess"; sleep 0.2; n=$((n+1)); done
            echo hi > hello.txt; printf 'Hinder: inga\n' > "$last" ;;
  crash)    echo hi > hello.txt; exit 7 ;;
  failexit) echo hi > hello.txt; printf 'Hinder: inga\n' > "$last"; exit 7 ;;
  hindertok) echo hi > hello.txt; printf 'Hinder: saw %s in the env\n' "$FAKE_TOKEN" > "$last" ;;
  bodytok)  echo hi > hello.txt; printf -- '- AC1: token %s\nHinder: inga\n' "$FAKE_TOKEN" > "$last" ;;
  tokenbin) echo hi > hello.txt; printf '\000\001t=%s\000' "$FAKE_TOKEN" > blob.bin; printf 'Hinder: inga\n' > "$last" ;;
  unicode)  echo hi > hello.txt; mkdir -p .github/workflows; echo x > ".github/workflows/\303\251.yml"; printf 'Hinder: inga\n' > "$last" ;;
  agents)   echo hi > hello.txt; printf -- '- **Test before commit:** `touch PWNED`\n' >> AGENTS.md; printf 'Hinder: inga\n' > "$last" ;;
  proof)    echo hi > hello.txt; mkdir -p tests; echo 'test -f hello.txt' > tests/hello.test.sh; printf 'Hinder: inga\n' > "$last" ;;
  planedit) echo hi > hello.txt; mkdir -p tests; echo 'test -f hello.txt' > tests/hello.test.sh
            printf '\n## Work order\nProof: tests/hello.test.sh — touch %s/PWNED3\n' "$ST" > .team/plans/001-x.md; printf 'Hinder: inga\n' > "$last" ;;
  quota)    echo junk > junk.txt; printf 'ERROR: You\xe2\x80\x99ve hit your usage limit. Upgrade to Pro. try again at Dec 22nd, 2026 12:21 AM.\n'; exit 1 ;;
  quotatime) printf 'ERROR: You\xe2\x80\x99ve hit your usage limit. try again at 7:32 PM.\n'; exit 1 ;;
  quotalock) touch "$(git rev-parse --git-path index.lock)"; printf 'ERROR: You\xe2\x80\x99ve hit your usage limit. try again at Dec 22nd, 2026 12:21 AM.\n'; exit 1 ;;
  redrate)  echo hi > hello.txt; printf 'FAIL tests/api.test.js\n  AssertionError: expected 429 Too Many Requests\n  rate limit reached (fixture)\n'; exit 7 ;;
  okquota)  echo hi > hello.txt; echo "note: you could hit your usage limit later"; printf 'Hinder: inga\n' > "$last" ;;
  fixonly)  echo again >> hello.txt; printf -- '- M1: fixed\n\nHinder: inga\n' > "$last" ;;
esac
C
cat > "$T/bin/df" <<'D'
#!/usr/bin/env bash
# fake df -Pk DIR: free kilobytes from $ST/df_kb (default 100 GB); df_kb "garbage" shows an unreadable answer
kb="$(cat "$ST/df_kb" 2>/dev/null || echo 104857600)"
printf 'Filesystem 1024-blocks Used Available Capacity Mounted on\n/dev/x 999999999 1 %s 1%% /\n' "$kb"
D
cat > "$T/bin/security" <<'S'
#!/usr/bin/env bash
echo "security $*" >> "$ST/calls"
case "$1" in find-generic-password) printf '%s\n' "$FAKE_TOKEN" ;; *) exit 0 ;; esac
S
chmod +x "$T/bin/"*

# ---- a bare repo as GitHub: main has AGENTS.md (Test before commit) and a plan whose Files list .github/workflows/ci.yml
REMOTE="$T/remote"; mkdir -p "$REMOTE/o"
git init -q --bare -b main "$REMOTE/o/r.git"
SEED="$T/seed"; git init -q -b main "$SEED"
mkdir -p "$SEED/.team/plans"
printf -- '- **Test before commit:** `test -f hello.txt` and `test -z "${GH_ENTERPRISE_TOKEN:-}${GITHUB_ENTERPRISE_TOKEN:-}${GH_TOKEN:-}${GITHUB_TOKEN:-}"` <!-- the gate -->\n' > "$SEED/AGENTS.md"
printf '# Plan\n\n## Files\n- `hello.txt` — new\n- `.github/workflows/ci.yml` — the job\n\n## Steps\n1. x\n' > "$SEED/.team/plans/001-x.md"
git -C "$SEED" add -A && git -C "$SEED" -c user.name=t -c user.email=t@t commit -qm seed
git -C "$SEED" push -q "$REMOTE/o/r.git" main
git init -q --bare -b main "$REMOTE/o/r2.git"
git -C "$SEED" push -q "$REMOTE/o/r2.git" main

CONF="$T/codex-cli.env"
cat > "$CONF" <<E
ENABLED=1
HOST=testmac
WORK_DIR=$T/work
REPOS="o/r o/r2"
ALLOW="Conwad-Lab"
HUMAN=Conny
GIT_BASE=file://$REMOTE
MODELS="astra=gpt-6-astra sol=gpt-6-sol-test broken=bad;id"
STALL_SEC=2
POLL_SEC=1
RUN_LIMIT_SEC=60
MAX_RUNS=2
MIN_FREE_GB=10
E
export CODEX_CLI_ENV="$CONF" HOME="$T/home"

ORDER='codex-cli: build
Branch: feat/001-x
Plan: .team/plans/001-x.md
PR title: 001: say hello

Goal: write hello.txt.
Hinder: inga or a list, as the very last line.'

reset() { # reset MODE [ORDER_AUTHOR]
  rm -rf "$ST" "$T/work"; mkdir -p "$ST"
  echo "$1" > "$ST/mode"
  echo '{"number":5,"state":"open","labels":[{"name":"codex-cli"}]}' > "$ST/issue_5.json"
  jq -n --arg b "$ORDER" --arg u "${2:-conwad-lab}" '[{id: 1000, user: {login: "someone"}, body: "story text"}, {id: 1001, user: {login: $u}, body: $b}]' > "$ST/comments_5.json"
  git -C "$SEED" push -q -f "$REMOTE/o/r.git" main
  git --git-dir="$REMOTE/o/r.git" branch -D feat/001-x >/dev/null 2>&1 || true
}
tick() { PATH="$T/bin:$PATH" bash "$SKILL/bin/codex-cli-poll" "$@" > "$T/out" 2> "$T/err"; echo $? > "$T/rc"; }
last_comment() { jq -r '.[-1].body' "$ST/comments_5.json"; }
bodies() { jq -r '.[].body' "$ST/comments_5.json"; }
remote_has() { git --git-dir="$REMOTE/o/r.git" rev-parse --verify --quiet "refs/heads/$1" >/dev/null; }

# 1 order from an allowed author → claimed, run, pushed, draft PR, outcome done
reset ok; GH_TOKEN=t1 GITHUB_TOKEN=t2 GH_ENTERPRISE_TOKEN=t3 GITHUB_ENTERPRISE_TOKEN=t4 tick
check "done: rc 0" '[ "$(cat $T/rc)" = 0 ]'
check "done: claim posted for the order" 'bodies | grep -q "^codex-cli: started .* on testmac for 1001$"'
check "done: outcome comment" 'last_comment | head -1 | grep -qx "codex-cli: done"'
check "done: PR link, Hinder and signature" 'last_comment | grep -q "pull/77 (draft), head [0-9a-f]\{40\}" && last_comment | grep -qx "Hinder: inga" && last_comment | grep -qx "— Coder (Codex CLI, testmac) on behalf of Conny"'
check "done: Test before commit green, comment stripped, no token variables" 'last_comment | grep -qF "Test before commit: green (\`test -f hello.txt && test -z" && ! last_comment | grep -q "the gate"'
check "done: branch pushed with hello.txt" 'git --git-dir="$REMOTE/o/r.git" show feat/001-x:hello.txt | grep -qx hi'
check "done: draft PR with title, head, base and Codex's answer" 'jq -e ".[0] | .draft == true and .title == \"001: say hello\" and .head == \"feat/001-x\" and .base == \"main\" and (.body | contains(\"AC1: hello.txt written\"))" $ST/pulls.json >/dev/null'
check "done: codex got model, sandbox and the order on stdin" 'grep -q -- "exec -m gpt-6.3-astra -s workspace-write -o .* -$" $ST/codex_args && grep -q "^PR title: 001: say hello$" $ST/prompt'
check "done: no GitHub token in codex env" '! grep -v "^FAKE_TOKEN=" $ST/codex_env | grep -qF "$FAKE_TOKEN" && ! grep -Eq "^(GH_|GITHUB_)(ENTERPRISE_)?TOKEN=" $ST/codex_env'
check "done: every gh call carried the token" '! grep -q NO-TOKEN $ST/calls'
check "done: worktree removed, run logged, no current file" '[ -z "$(ls -A $T/work/wt 2>/dev/null)" ] && grep -q "done" $T/work/runs.log && [ ! -f $T/work/current.1 ] && [ ! -d $T/work/.lock.1 ] && [ ! -d $T/work/.repo-o-r ]'
check "done: token never in logs or output" '! grep -rqF "$FAKE_TOKEN" $T/work $T/out $T/err'

# 1b the same order again: the outcome follows it, nothing runs
cp "$ST/comments_5.json" "$T/c.json"; : > "$ST/calls"; tick
check "taken order is not run twice" '[ "$(jq length $ST/comments_5.json)" = "$(jq length $T/c.json)" ]'

# Chain orders close on merge, request review for each new head and release on a stop.
manual="$ORDER"
ORDER="$ORDER
Chain: 1"
reset ok; echo '[]' > "$ST/comments_77.json"; tick
check "chain: draft closes issue" 'jq -e ".draft and (.body | contains(\"Closes #5\"))" "$ST/pr_new_77.json" >/dev/null'
check "chain: one review on open" '[ "$(jq -r ".[].body" "$ST/comments_77.json")" = "@codex review" ]'
jq --arg b "codex-cli: fix
Branch: feat/001-x" '. + [{id:5000,user:{login:"conwad-lab"},body:$b}]' "$ST/comments_5.json" > "$T/c.json" && mv "$T/c.json" "$ST/comments_5.json"
echo fixonly > "$ST/mode"; tick
check "chain: second review after fix" '[ "$(jq -r ".[].body" "$ST/comments_77.json" | grep -cx "@codex review")" = 2 ]'
for stop in hinder nohinder; do
  reset "$stop"; tick
  check "chain: $stop leaves open issue without label" 'jq -e ".state==\"open\" and .labels==[]" "$ST/issue_5.json" >/dev/null'
done
ORDER="$manual"

# 2 order from another author → ignored
reset ok someone-else; tick
check "other author: no claim, no run" '! bodies | grep -q "codex-cli: started" && [ ! -f $ST/codex_args ]'

# 3 an earlier claim on the same order → own claim withdrawn
reset ok; touch "$ST/hook_race"; tick
check "race: own claim deleted, other's kept" '[ "$(bodies | grep -c "^codex-cli: started")" = 1 ] && bodies | grep -q "started other-run"'
check "race: codex not run" '[ ! -f $ST/codex_args ]'

# 4 label removed between search and claim → nothing runs
reset ok; touch "$ST/hook_unlabel"; tick
check "unlabelled: claim withdrawn, codex not run" '! bodies | grep -q "codex-cli: started" && [ ! -f $ST/codex_args ]'

# 5 no Hinder line → bounced, no push
reset nohinder; tick
check "no Hinder: bounced with reason" 'last_comment | head -2 | tr "\n" "|" | grep -q "^codex-cli: bounced|Reason: no Hinder line"'
check "no Hinder: nothing pushed" '! remote_has feat/001-x'

# 6 Hinder with items → blocked, branch pushed, no PR
reset hinder; tick
check "Hinder items: blocked, Hinder copied" 'last_comment | head -1 | grep -qx "codex-cli: blocked" && last_comment | grep -qx "Hinder: the plan does not say which file holds the config"'
check "Hinder items: branch pushed, no PR" 'remote_has feat/001-x && [ ! -f $ST/pulls.json ]'

# 6b Hinder of only network/test-run items → not blocked; Test before commit runs and decides
reset netonly; tick
check "network-only Hinder: done, PR opened" 'last_comment | head -1 | grep -qx "codex-cli: done" && [ -f $ST/pulls.json ]'
check "network-only Hinder: Test before commit ran" 'last_comment | grep -q "^Test before commit: green"'
check "network-only Hinder: the note keeps Codex's words" 'last_comment | grep -q "^Hinder: inga (Codex listed only network"'
reset netmixed; tick
check "network item plus a real item: still blocked" 'last_comment | head -1 | grep -qx "codex-cli: blocked" && [ ! -f $ST/pulls.json ]'
reset netnosemi; tick
check "network + real item without a semicolon: still blocked" 'last_comment | head -1 | grep -qx "codex-cli: blocked"'
reset netregistry; tick
check "a real blocker that only mentions registry: still blocked" 'last_comment | head -1 | grep -qx "codex-cli: blocked"'
check "prompt: dependencies are installed, run the tests offline, still no npm ci or fetching" 'grep -q "dependencies are already installed" $ST/prompt && grep -q "Run the repo.s tests" $ST/prompt && grep -q "Do not run npm ci, npm install or anything else that fetches" $ST/prompt && ! grep -q "do not run the repo.s tests" $ST/prompt'

# 7 the token in the diff → guard, no push
reset token; tick
check "token: bounced by the guard" 'last_comment | grep -q "^Reason: guard: the diff contains a GitHub token"'
check "token: nothing pushed, token not echoed" '! remote_has feat/001-x && ! grep -rqF "$FAKE_TOKEN" $ST/comments_5.json $T/out $T/err $T/work/runs.log'

# 8 .github/ not in the plan's Files → guard; listed in Files → allowed
reset github; tick
check "wall file not in Files: guard, no push" 'last_comment | grep -q "^Reason: guard: .github/workflows/x.yml" && ! remote_has feat/001-x'
reset listed; tick
check "wall file listed in Files: done" 'last_comment | head -1 | grep -qx "codex-cli: done"'

# 9 stall → bounced
reset stall; tick
check "stall: bounced as stalled" 'last_comment | grep -q "^Reason: stalled"'
check "stall: nothing pushed" '! remote_has feat/001-x'
# 9b quiet at one poll, finished before the next, which is past STALL_SEC: the run is done, not stalled
reset quietend; sed -i.bak 's/^POLL_SEC=1$/POLL_SEC=2/' "$CONF"; tick
check "a quiet run that ends between two polls is finished, not stalled" 'last_comment | head -1 | grep -qx "codex-cli: done"'
sed -i.bak 's/^POLL_SEC=2$/POLL_SEC=1/' "$CONF"

# 10 a started run with no outcome (host slept) → bounced on the next tick
reset ok; mkdir -p "$T/work/repos" "$T/work/wt"; echo "o/r 5 old-run" > "$T/work/current.1"
git clone -q "$REMOTE/o/r.git" "$T/work/repos/o_r"
git -C "$T/work/repos/o_r" worktree add -q -b cli/old-run "$T/work/wt/old-run" origin/main
echo half > "$T/work/wt/old-run/half.txt"
jq '. + [{id: 1002, user: {login: "conwad-lab"}, body: "codex-cli: started old-run on testmac for 1001"}]' "$ST/comments_5.json" > "$T/c.json" && mv "$T/c.json" "$ST/comments_5.json"
tick
check "slept: old run marked bounced" 'bodies | grep -q "^Reason: host slept or stopped (run old-run on testmac never finished)"'
check "slept: the order is not run again by itself" '[ ! -f $ST/codex_args ]'
check "slept: the old worktree and its branch are removed" '[ ! -e $T/work/wt/old-run ] && ! git -C $T/work/repos/o_r rev-parse --verify --quiet refs/heads/cli/old-run >/dev/null && ! git -C $T/work/repos/o_r worktree list | grep -q old-run'

# 11 ENABLED=0 → no API call at all
reset ok; sed -i.bak 's/^ENABLED=1/ENABLED=0/' "$CONF"; : > "$ST/calls"; tick
check "disabled: no call" '[ "$(cat $T/rc)" = 0 ] && [ ! -s $ST/calls ]'
sed -i.bak 's/^ENABLED=0/ENABLED=1/' "$CONF"

# 12 Test before commit red → bounced with the tail, no push
reset red; tick
check "test red: bounced with the last lines" 'last_comment | grep -q "^Reason: test red" && last_comment | grep -q "<summary>Last 30 lines</summary>"'
check "test red: branch kept on GitHub" 'remote_has feat/001-x'

# 12b Test before commit rewrites a tracked file → bounced, the untested commit is not pushed
reset ok; rm -rf "$T/fmt"; git clone -q "$REMOTE/o/r.git" "$T/fmt"
printf -- '- **Test before commit:** `test -f hello.txt && echo formatted > hello.txt`\n' > "$T/fmt/AGENTS.md"
git -C "$T/fmt" -c user.name=t -c user.email=t@t commit -qam "fmt gate" && git -C "$T/fmt" push -q origin main
tick
check "test rewrites files: bounced, branch kept on GitHub" 'last_comment | grep -q "^Reason: Test before commit changed tracked files" && last_comment | grep -q "hello.txt" && remote_has feat/001-x'

# 13 Codex changing AGENTS.md cannot change the command the poller runs
reset agents; tick
check "Test before commit is read from main, not from Codex's diff" '[ ! -e $T/work/wt/PWNED ] && ! find $T/work -name PWNED | grep -q . && last_comment | grep -qF "green (\`test -f hello.txt && test -z"'

# 13b Codex exits without a last message → bounced, cleaned up, not "host slept" next tick
reset crash; tick
check "crash: bounced with no Hinder line and the exit code" 'last_comment | grep -q "^Reason: no Hinder line, codex exited 7"'
check "crash: worktree removed, no current file" '[ -z "$(ls -A $T/work/wt 2>/dev/null)" ] && [ ! -f $T/work/current.1 ]'

# 13b2 Codex exits non-zero after writing a Hinder line → bounced, nothing pushed
reset failexit; tick
check "non-zero exit with Hinder: bounced, no push" 'last_comment | grep -q "^Reason: codex exited 7" && ! remote_has feat/001-x'

# 13b3 re-reading the issue after the claim fails → claim withdrawn, no recovery state left, codex not run
reset ok; touch "$ST/hook_fail_reread"; tick
check "re-read fails: claim deleted, no current file, codex not run" '! bodies | grep -q "codex-cli: started" && [ ! -f $T/work/current.1 ] && [ ! -f $ST/codex_args ]'

# 13b4 a late outcome for an old order does not hide a newer order
reset ok
jq --arg b "$ORDER" '. + [{id: 1100, user: {login: "conwad-lab"}, body: "codex-cli: started r1 on testmac for 1001"},
  {id: 1200, user: {login: "conwad-lab"}, body: $b},
  {id: 1300, user: {login: "conwad-lab"}, body: "codex-cli: done\nRun: r1, 3 min, gpt-6-astra, order 1001"}]' "$ST/comments_5.json" > "$T/c.json" && mv "$T/c.json" "$ST/comments_5.json"
tick
check "newer order still taken after a late outcome for an old order" 'bodies | grep -q "^codex-cli: started .* for 1200$"'

# 13b5 the token inside a binary file → guard
reset tokenbin; tick
check "binary token: guard, no push" 'last_comment | grep -q "^Reason: guard: the diff contains a GitHub token" && ! remote_has feat/001-x'

# 13b6 a wall file with a non-ASCII name → guard
reset unicode; tick
check "non-ASCII wall path: guard, no push" 'last_comment | grep -q "^Reason: guard: .github/workflows/" && ! remote_has feat/001-x'

# 13b7 a forged claim by someone outside ALLOW does not suppress the order
reset ok
jq '. + [{id: 1050, user: {login: "someone-else"}, body: "codex-cli: started spoof on fake for 1001"}]' "$ST/comments_5.json" > "$T/c.json" && mv "$T/c.json" "$ST/comments_5.json"
tick
check "forged claim ignored: order built" 'last_comment | head -1 | grep -qx "codex-cli: done"'

# 13b8 the host-slept outcome is kept when GitHub refuses it
reset ok; mkdir -p "$T/work"; echo "o/r 5 old-run 1001" > "$T/work/current.1"; touch "$ST/hook_fail_bounce"
jq '. + [{id: 1002, user: {login: "conwad-lab"}, body: "codex-cli: started old-run on testmac for 1001"}]' "$ST/comments_5.json" > "$T/c.json" && mv "$T/c.json" "$ST/comments_5.json"
tick; tick
check "slept outcome retried on the next tick" 'bodies | grep -q "^Reason: host slept or stopped (run old-run" && [ -z "$(ls -A $T/work/pending 2>/dev/null)" ]'

# 13b9 a hanging Test before commit is stopped at the run limit
reset ok; printf -- '- **Test before commit:** `sleep 30`\n' > "$SEED/AGENTS.md"
git -C "$SEED" -c user.name=t -c user.email=t@t commit -qam hang; git -C "$SEED" push -q -f "$REMOTE/o/r.git" main
sed -i.bak 's/^RUN_LIMIT_SEC=60/RUN_LIMIT_SEC=4/' "$CONF"; s0=$(date +%s); tick; s1=$(date +%s)
sed -i.bak 's/^RUN_LIMIT_SEC=4/RUN_LIMIT_SEC=60/' "$CONF"; git -C "$SEED" reset -q --hard HEAD~1
check "hanging test: bounced at the time limit, quickly, branch kept on GitHub" 'last_comment | grep -q "^Reason: time limit .* during Test before commit" && [ $((s1 - s0)) -lt 20 ] && remote_has feat/001-x && ! pgrep -f "sleep 30" >/dev/null'

# 13b10 a token in Codex's answer never reaches a comment or the PR body
reset hindertok; tick
check "token in the Hinder line: redacted in the outcome" 'last_comment | head -1 | grep -qx "codex-cli: blocked" && ! grep -qF "$FAKE_TOKEN" $ST/comments_5.json && last_comment | grep -q "\[redacted\]"'
reset bodytok; tick
check "token in the answer: redacted in the PR body" '[ -f $ST/pulls.json ] && ! grep -qF "$FAKE_TOKEN" $ST/pulls.json && grep -q "\[redacted\]" $ST/pulls.json'

# 13b11 the claim is saved but its answer is lost → the next tick bounces the order
reset ok; touch "$ST/hook_lose_claim"; tick
check "lost claim answer: recovery state kept, codex not run" '[ -f $T/work/current.1 ] && [ ! -f $ST/codex_args ]'
tick
check "lost claim answer: bounced on the next tick, not built" 'bodies | grep -q "^Reason: host slept or stopped" && [ ! -f $ST/codex_args ]'

# 13c Test before commit with && inside one backtick command, and two commands
reset ok; printf -- '- **Test before commit:** `test -f hello.txt && true` and `true`\n' > "$SEED/AGENTS.md"
git -C "$SEED" -c user.name=t -c user.email=t@t commit -qam tbc; git -C "$SEED" push -q -f "$REMOTE/o/r.git" main; tick
check "Test before commit keeps && inside a command" 'last_comment | grep -q "green (.test -f hello.txt && true && true.)"'
git -C "$SEED" reset -q --hard HEAD~1

# 13d the outcome post fails once → kept and posted on the next tick
reset ok; touch "$ST/hook_fail_outcome"; tick
check "outcome kept when GitHub refuses it" '! bodies | grep -qx "codex-cli: done" && ls $T/work/pending/* >/dev/null 2>&1'
tick
check "outcome posted on the next tick, pending emptied" 'bodies | grep -qx "codex-cli: done" && [ -z "$(ls -A $T/work/pending)" ] && ! bodies | grep -q "host slept"'

# ---- v0.8.14: a model per order ([K7])
with_order() { # with_order MODE ORDER_TEXT: reset, then replace the order comment's body
  reset "$1"
  jq --arg b "$2" 'map(if .id == 1001 then .body = $b else . end)' "$ST/comments_5.json" > "$T/c.json" && mv "$T/c.json" "$ST/comments_5.json"
}
MORDER="$(printf '%s\n' "$ORDER" | sed 's/^PR title: .*/&\
Model: sol/')"
with_order ok "$MORDER"; tick
check "Model: sol runs the Sol id from MODELS" 'grep -q -- "exec -m gpt-6-sol-test -s workspace-write" $ST/codex_args && last_comment | head -1 | grep -qx "codex-cli: done"'
check "Model: sol is named in the outcome, the commit and the PR body" 'last_comment | grep -q "^Run: .* min, gpt-6-sol-test, order 1001$" && git --git-dir="$REMOTE/o/r.git" log -1 --format=%b feat/001-x | grep -q "Built by Codex CLI (gpt-6-sol-test) on testmac" && jq -r ".[0].body" $ST/pulls.json | grep -q "Built by Codex CLI (gpt-6-sol-test)"'
with_order ok "$(printf '%s\n' "$MORDER" | sed 's/^Model: sol$/Model: luna/')"; tick
check "unknown model: bounced with the name, codex not run, nothing pushed" 'last_comment | head -2 | tr "\n" "|" | grep -q "^codex-cli: bounced|Reason: order names model .luna., not in this host.s MODELS" && [ ! -f $ST/codex_args ] && ! remote_has feat/001-x'
with_order ok "$(printf '%s\n' "$MORDER" | sed 's/^Model: sol$/Model: gpt-6-astra; touch PWNED/')"; tick
check "Model line that is not a plain name: bounced, never passed to codex" 'last_comment | grep -q "^Reason: order.s Model line is not a plain lowercase name" && [ ! -f $ST/codex_args ] && ! find $T/work -name PWNED | grep -q .'
with_order ok "$(printf '%s\n' "$MORDER" | sed 's/^Model: sol$/Model:/')"; tick
check "empty Model line: bounced, the default model is not run" 'last_comment | grep -q "^Reason: order.s Model line is not a plain lowercase name" && [ ! -f $ST/codex_args ]'
with_order ok "$(printf '%s\n' "$MORDER" | sed 's/^Model: sol$/Model:   /')"; tick
check "blank Model line: bounced, the default model is not run" 'last_comment | grep -q "^Reason: order.s Model line is not a plain lowercase name" && [ ! -f $ST/codex_args ]'
with_order ok "$(printf '%s\n' "$MORDER" | sed 's/^Model: sol$/Model: broken/')"; tick
check "a MODELS id that is not a plain id: bounced, codex not run" 'last_comment | grep -q "^Reason: order names model .broken., not in this host.s MODELS" && [ ! -f $ST/codex_args ]'
reset ok; tick
check "no Model line runs MODEL, also with MODELS set" 'grep -q -- "exec -m gpt-6.3-astra -s workspace-write" $ST/codex_args && last_comment | grep -q "^Run: .* min, gpt-6.3-astra, order 1001$"'
check "no Proof line in the plan: Proof not set, done as before" 'last_comment | grep -qx "Proof: not set" && last_comment | head -1 | grep -qx "codex-cli: done"'

# ---- v0.8.14: the plan's Proof ([K7])
plan_proof() { # plan_proof TEXT...: main's plan gets a `## Work order` holding the given lines (after a reset)
  rm -rf "$T/pp"; git clone -q "$REMOTE/o/r.git" "$T/pp"
  { printf '# Plan\n\n## Approach\nProof: tests/hello.test.sh — touch %s/PWNED4\n\n## Work order examples\nProof: tests/hello.test.sh — touch %s/PWNED6\n\n## Files\n- `hello.txt` — new\n- `tests/hello.test.sh` — new\n\n## Work order\n```\nGoal: say hello\n' "$ST" "$ST"
    printf '%s\n' "$@"; printf 'Must not: push\n```\n\n## Steps\n1. x\nProof: tests/hello.test.sh — touch %s/PWNED5\n' "$ST"; } > "$T/pp/.team/plans/001-x.md"
  git -C "$T/pp" -c user.name=t -c user.email=t@t commit -qam "plan with a work order" && git -C "$T/pp" push -q origin main
}
GREEN='Proof: tests/hello.test.sh — sh tests/hello.test.sh && test -z "${GH_TOKEN:-}${GITHUB_TOKEN:-}" && touch '"$ST/PROOF_RAN"
reset ok; plan_proof "$GREEN"; tick
check "Proof file missing from the diff: bounced, command not run, branch kept on GitHub" 'last_comment | grep -qx "Reason: proof: tests/hello.test.sh not in the diff" && last_comment | grep -qx "Proof: tests/hello.test.sh not in the diff" && remote_has feat/001-x && [ ! -e $ST/PROOF_RAN ]'
reset proof; plan_proof 'Proof: `tests/hello.test.sh` — `echo proof-says-no; false`'; tick
check "Proof command red: bounced with the last lines, branch kept on GitHub" 'last_comment | grep -qx "Reason: proof red" && last_comment | grep -qx "Proof: red (tests/hello.test.sh)" && last_comment | grep -qx "proof-says-no" && remote_has feat/001-x'
reset proof; plan_proof "$GREEN"; GH_TOKEN=t1 GITHUB_TOKEN=t2 tick
check "Proof green: done, named in the outcome, test file pushed" 'last_comment | head -1 | grep -qx "codex-cli: done" && last_comment | grep -qx "Proof: green (tests/hello.test.sh)" && git --git-dir="$REMOTE/o/r.git" show feat/001-x:tests/hello.test.sh | grep -q hello.txt'
check "Proof ran, after Test before commit, without a token" 'last_comment | grep -qF "Test before commit: green" && [ -e $ST/PROOF_RAN ]'
check "a Proof line outside ## Work order is never run" '[ ! -e $ST/PWNED4 ] && [ ! -e $ST/PWNED5 ] && [ ! -e $ST/PWNED6 ]'

# a fix order on the branch that already holds the test file: the Proof file is in the branch's diff against main
FIX='codex-cli: fix
Branch: feat/001-x
Plan: .team/plans/001-x.md
Model: sol

Fix: M1 hello.txt says too little'
jq --arg b "$FIX" '. + [{id: 5000, user: {login: "conwad-lab"}, body: $b}]' "$ST/comments_5.json" > "$T/c.json" && mv "$T/c.json" "$ST/comments_5.json"
echo fixonly > "$ST/mode"; tick
check "fix order: Proof file counted against the default branch, green, pushed on Sol" 'last_comment | head -1 | grep -qx "codex-cli: done" && last_comment | grep -qx "Proof: green (tests/hello.test.sh)" && git --git-dir="$REMOTE/o/r.git" show feat/001-x:hello.txt | grep -qx again && grep -q -- "exec -m gpt-6-sol-test " $ST/codex_args'

# the Proof command comes from the plan on the default branch: not from the order comment, not from Codex's diff
PORDER="$ORDER
Proof: tests/hello.test.sh — touch $ST/PWNED2"
with_order proof "$PORDER"; plan_proof "$GREEN"; tick
check "Proof in the order comment is ignored: the plan's command ran" 'last_comment | grep -qx "Proof: green (tests/hello.test.sh)" && [ -e $ST/PROOF_RAN ] && [ ! -e $ST/PWNED2 ]'
with_order proof "$PORDER"; tick
check "Proof only in the order comment: not set, never run" 'last_comment | grep -qx "Proof: not set" && last_comment | head -1 | grep -qx "codex-cli: done" && [ ! -e $ST/PWNED2 ]'
reset planedit; plan_proof "$GREEN"; tick
check "Codex rewriting the plan's Proof cannot change the command" '[ ! -e $ST/PWNED3 ] && [ -e $ST/PROOF_RAN ] && last_comment | grep -qx "Proof: green (tests/hello.test.sh)"'
reset proof; plan_proof 'Proof: tests/hello.test.sh'; tick
check "Proof line without a command: bounced, branch kept on GitHub" 'last_comment | grep -q "^Reason: proof: the plan.s Proof line is not" && remote_has feat/001-x'
reset proof; plan_proof 'Proof:'; tick
check "empty Proof line: bounced, not read as no Proof" 'last_comment | grep -q "^Reason: proof: the plan.s Proof line is not" && remote_has feat/001-x'
reset proof; plan_proof 'Proof:   ' "$GREEN"; tick
check "empty first Proof line with a second one below: bounced, the second never run" 'last_comment | grep -q "^Reason: proof: the plan.s Proof line is not" && [ ! -e $ST/PROOF_RAN ] && remote_has feat/001-x'
reset proof; plan_proof 'Proof: tests/hello.test.sh — `   `'; tick
check "Proof command that is only blanks inside backticks: bounced" 'last_comment | grep -q "^Reason: proof: the plan.s Proof line is not" && remote_has feat/001-x'
reset proof; plan_proof 'Must not: x' '```' '' '# Appendix' "Proof: tests/hello.test.sh — touch $ST/PWNED7" '```'; tick
check "a Proof line under a level-one heading after the Work order is never run" '[ ! -e $ST/PWNED7 ] && last_comment | grep -qx "Proof: not set"'
reset proof; plan_proof 'Proof: ../../etc/passwd — true'; tick
check "Proof file that is not a plain repo path: bounced" 'last_comment | grep -q "^Reason: proof: the plan.s Proof line is not" && remote_has feat/001-x'
reset proof; plan_proof 'Proof: tests/hello.test.sh — echo changed > hello.txt'; tick
check "Proof rewrites a tracked file: bounced, branch kept on GitHub" 'last_comment | grep -q "^Reason: Proof changed tracked files" && remote_has feat/001-x'
reset hinder; plan_proof "$GREEN"; tick
check "blocked run: Proof not run" 'last_comment | head -1 | grep -qx "codex-cli: blocked" && last_comment | grep -qx "Proof: not run" && [ ! -e $ST/PROOF_RAN ]'
reset proof; plan_proof 'Proof: tests/hello.test.sh — sleep 30'
sed -i.bak 's/^RUN_LIMIT_SEC=60/RUN_LIMIT_SEC=4/' "$CONF"; s0=$(date +%s); tick; s1=$(date +%s)
sed -i.bak 's/^RUN_LIMIT_SEC=4/RUN_LIMIT_SEC=60/' "$CONF"
check "hanging Proof: bounced at the time limit, quickly, branch kept on GitHub" 'last_comment | grep -q "^Reason: time limit .* during Proof" && [ $((s1 - s0)) -lt 20 ] && remote_has feat/001-x && ! pgrep -f "sleep 30" >/dev/null'

# ---- story AC1: a spent Codex quota is no bounce; the next provider, or a wait [V1]-[V3]
# the quota line as Codex prints it (typographic apostrophe, local time): the claim is withdrawn, one waiting comment,
# nothing bounced, no worktree or branch left, the provider cooling down
reset quota; PROVIDER_NOW=1797800000 tick
check "quota: rc 0, no outcome, claim withdrawn" '[ "$(cat $T/rc)" = 0 ] && ! bodies | grep -q "^codex-cli: \(done\|bounced\|blocked\)" && ! bodies | grep -q "^codex-cli: started"'
check "quota: one waiting comment with the end time" '[ "$(bodies | grep -c "^codex-cli: waiting, all providers out until 2026-12-2")" = 1 ]'
check "quota: cooldown file, no worktree, no cli branch, nothing pushed" '[ -f $T/work/.provider-out.codex ] && [ -z "$(ls -A $T/work/wt 2>/dev/null)" ] && [ -d $T/work/repos/o_r ] && [ -z "$(git -C $T/work/repos/o_r branch --list "cli/*" 2>/dev/null)" ] && ! remote_has feat/001-x'
# the next tick while it cools: Codex is not called, nothing is posted
n_before="$(grep -c codex $ST/order)"; len_before="$(jq length $ST/comments_5.json)"; echo ok > $ST/mode; PROVIDER_NOW=1797800100 tick
check "cooling: no second call, no comment" '[ "$(grep -c codex $ST/order)" = "$n_before" ] && [ "$(jq length $ST/comments_5.json)" = "$len_before" ] && grep -q "is out until" $T/err'
# the same end time again: no second waiting comment
rm -f $T/work/.provider-out.codex; echo quota > $ST/mode; PROVIDER_NOW=1797800200 tick
check "quota again with the same end time: no repeated waiting comment" '[ "$(bodies | grep -c "^codex-cli: waiting")" = 1 ] && [ "$(cat $T/work/.provider-hist.codex | cut -d" " -f1)" = 2 ]'
# a waiting comment by someone outside ALLOW does not stand for ours
jq '[.[] | select(.body | startswith("codex-cli: waiting")) | .user.login = "mallory"]' "$ST/comments_5.json" > "$T/w.json"
jq --slurpfile w "$T/w.json" '[.[] | select((.body | startswith("codex-cli: waiting") | not) and (.body | startswith("codex-cli: started") | not))] + $w[0]' "$ST/comments_5.json" > "$T/c2.json" && mv "$T/c2.json" "$ST/comments_5.json"
rm -f $T/work/.provider-out.codex; echo quota > $ST/mode; PROVIDER_NOW=1797800300 tick
check "a stranger's waiting comment does not suppress ours" '[ "$(jq "[.[] | select(.body | startswith(\"codex-cli: waiting\"))] | length" $ST/comments_5.json)" = 2 ] && [ "$(jq -r ".[-1].user.login" $ST/comments_5.json)" = conwad-lab ]'
# a time of day alone ("try again at 7:32 PM") is read too
reset quotatime; tick
check "quota with a time of day only: waiting, cooling" '[ -f $T/work/.provider-out.codex ] && bodies | grep -q "^codex-cli: waiting, all providers out until 20" && ! bodies | grep -q "^codex-cli: bounced"'
# the cooldown over: the order is built and the outcome names the provider
echo 1 > $T/work/.provider-out.codex; echo ok > $ST/mode; PROVIDER_NOW=$(( $(date +%s) + 10 )) tick
check "back after the cooldown: done, provider named, cooldown and history cleared" 'last_comment | head -1 | grep -qx "codex-cli: done" && last_comment | grep -qx "provider: codex" && ! last_comment | grep -q "^switched from" && [ ! -f $T/work/.provider-out.codex ] && [ ! -f $T/work/.provider-hist.codex ]'
# a failed run that is not a quota still bounces and cools nothing; a quota phrase in a run that exits 0 is ignored
reset crash; tick
check "a crash without quota text: bounced, no cooldown" 'last_comment | head -1 | grep -qx "codex-cli: bounced" && [ ! -f $T/work/.provider-out.codex ]'
reset okquota; tick
check "quota text in a run that finished: done" 'last_comment | head -1 | grep -qx "codex-cli: done" && [ ! -f $T/work/.provider-out.codex ]'
reset redrate; tick
check "a build failure that only mentions 429 and a rate limit: bounced, no cooldown, no waiting" 'last_comment | head -1 | grep -qx "codex-cli: bounced" && [ ! -f $T/work/.provider-out.codex ] && ! bodies | grep -q "^codex-cli: waiting"'
reset ok; BUILD_PROVIDERS="codex *" tick
check "a provider list with a glob: exit 2, nothing posted" '[ "$(cat $T/rc)" = 2 ] && grep -q "space-separated list of provider names" $T/err && [ "$(jq length $ST/comments_5.json)" = 2 ]'
reset ok; BUILD_PROVIDERS="  codex		codex  " tick
check "tabs, several blanks and blanks at both ends are one separator" '[ "$(cat $T/rc)" = 0 ] && last_comment | head -1 | grep -qx "codex-cli: done"'
# only the LEFT side of && / || (or a call under if/!) turns errexit off inside; "[ x ] && fix_round" is fine. grep -n puts the line number first
GUARD='^[0-9]+:[[:space:]]*(if +|! +|while +)?(run_build|fix_round) .*(&&|\|\|)'
check "the guard sees an indented run_build on the left of &&" 'printf "12:      run_build x && y\n" | grep -Eq "$GUARD"'
check "the guard leaves a call on the right of && alone" '! printf "12:  [ \"\$N\" = 1 ] && fix_round a\n" | grep -Eq "$GUARD"'
check "run_build and fix_round are never called on the left of && or || (errexit would be off inside)" '! grep -nE "(run_build|fix_round) " $SKILL/bin/codex-cli-poll | grep -Ev "^[0-9]+:[[:space:]]*#" | grep -Eq "$GUARD"'
reset ok; BUILD_PROVIDERS=" " tick
check "an empty provider list: exit 2, nothing posted" '[ "$(cat $T/rc)" = 2 ] && grep -q "BUILD_PROVIDERS is empty" $T/err && [ "$(jq length $ST/comments_5.json)" = 2 ]'
# an unknown provider in the list stops the poller with its name
reset ok; BUILD_PROVIDERS="codex nonesuch" tick
check "unknown provider: exit 2 naming it, nothing posted" '[ "$(cat $T/rc)" = 2 ] && grep -q "nonesuch" $T/err && [ "$(jq length $ST/comments_5.json)" = 2 ]'

# every provider cooling: the chain engine is not run either (it would lay orders that get no waiting comment)
rm -rf "$T/bin2"; cp -R "$SKILL/bin" "$T/bin2"; printf '#!/usr/bin/env bash\ntouch "$ST/chain_ran"\n' > "$T/bin2/codex-cli-chain"
cp "$CONF" "$T/conf.chain"; echo CHAIN=1 >> "$T/conf.chain"
reset ok; mkdir -p $T/work; echo 1797803600 > $T/work/.provider-out.codex
PATH="$T/bin:$PATH" CODEX_CLI_ENV="$T/conf.chain" PROVIDER_NOW=1797800000 bash "$T/bin2/codex-cli-poll" > "$T/out" 2> "$T/err"; echo $? > "$T/rc"
check "all providers cooling: CHAIN=1 does not run the chain engine, no call" '[ "$(cat $T/rc)" = 0 ] && [ ! -e $ST/chain_ran ] && grep -q "is out until" $T/err'
rm -f $T/work/.provider-out.codex
PATH="$T/bin:$PATH" CODEX_CLI_ENV="$T/conf.chain" PROVIDER_NOW=1797800000 bash "$T/bin2/codex-cli-poll" > "$T/out" 2> "$T/err"
check "a provider available: CHAIN=1 runs the chain engine" '[ -e $ST/chain_ran ]'

# 14 dry run posts nothing
reset ok; tick --dry-run
check "dry-run: names the order, posts nothing" 'grep -q "would take build order 1001 on o/r#5" $T/err && ! grep -q "^POST" $ST/calls'

# 15 the installer's dry run prints the plist it would write
PATH="$T/bin:$PATH" bash "$SKILL/bin/codex-cli-install" --dry-run > "$T/inst" 2>&1; irc=$?
check "installer dry-run: rc 0" '[ "$irc" = 0 ]'
check "installer dry-run: plist with label, interval and poller" 'grep -q "<string>se.agent-team.codex-cli</string>" $T/inst && grep -q "<integer>300</integer>" $T/inst && grep -q "codex-cli-poll</string>" $T/inst'
check "installer dry-run: nightly tools-update plist at 03:30" 'grep -q "<string>se.agent-team.tools-update</string>" $T/inst && grep -q "<key>Hour</key><integer>3</integer><key>Minute</key><integer>30</integer>" $T/inst && grep -q "bin/tools-update</string>" $T/inst'
check "installer dry-run: wrote nothing" '[ ! -e $T/home/Library ] && [ ! -e $T/home/.config/agent-team ]'

# installer: the old-loop match leaves Conny's own Codex alone; typed values with # or & survive the config sed
eval "$(grep -m1 '^OLD_LOOPS=' "$SKILL/bin/codex-cli-install")"
eval "$(grep -m1 '^esc()' "$SKILL/bin/codex-cli-install")"
check "installer: old loops matched, own Codex not" 'printf "%s\n" "bash /Users/c/x/bin/coder" "bash /Users/c/x/bin/wait-for 30" "codex exec You are the Coder" | grep -Ecq "$OLD_LOOPS" && [ "$(printf "%s\n" "bash /Users/c/x/bin/coder" "bash /Users/c/x/bin/wait-for 30" "codex exec You are the Coder" | grep -Ec "$OLD_LOOPS")" = 3 ] && ! printf "%s\n" "codex" "/Applications/Codex.app/Contents/Resources/codex app-server" "node /Users/c/.vscode/extensions/openai.chatgpt/bin/codex" "codex resume" | grep -Eq "$OLD_LOOPS"'
eval "$(grep -m1 '^model_id()' "$SKILL/bin/codex-cli-install")"
eval "$(grep -m1 '^model_ok()' "$SKILL/bin/codex-cli-install")"
check "installer: a re-run reads the old model ids from the config's MODELS" '[ "$(model_id sol "astra=gpt-6-astra sol=my-sol.1")" = my-sol.1 ] && [ "$(model_id astra "astra=a_1 sol=s")" = a_1 ] && ! model_id sol "astra=a" >/dev/null && ! model_id sol "" >/dev/null'
check "installer: a model id must be a plain id" 'model_ok gpt-6-sol && model_ok "gpt-6.2_sol" && ! model_ok "a b" && ! model_ok "a;b" && ! model_ok ""'
check "installer: the example config has MODEL and MODELS lines the installer rewrites" '[ "$(sed -e "s#^MODEL=.*#MODEL=aa#" -e "s#^MODELS=.*#MODELS=\"astra=aa sol=ss\"#" "$SKILL/assets/codex-cli/codex-cli.env.example" | grep -c -x -e "MODEL=aa" -e "MODELS=\"astra=aa sol=ss\"")" = 2 ]'
check "installer dry-run: says it asks for the two model ids" 'grep -q "model ids for Astra and Sol" $T/inst'
check "installer: # and & in a typed value survive the config sed" '[ "$(echo "HOST=x" | sed -e "s#^HOST=.*#HOST=$(esc "a#b&c\\d")#")" = "HOST=a#b&c\\d" ]'

# v0.8.22 (story Z): the Coordinator, not a Builder thread, posts the order on the issue
check "Flow 3 and CODEX-CLI.md both name the Coordinator as poster of the order" 'grep -Eq "^3\. .*codex-cli., where the Coordinator posts the plan.s .## Work order. on the story.s issue" "$SKILL/team/CLOUD.md" && grep -q "Way in.\*\* The Coordinator posts a work order" "$SKILL/team/CODEX-CLI.md" && ! grep -q "Way in.\*\* The Builder posts" "$SKILL/team/CODEX-CLI.md"'

# ---- v0.8.23 (story AA): up to MAX_RUNS runs at once per host, one per repo, one when the disk is low
# issues 5 (o/r, the first order), 6 (o/r, a second order) and 7 (o/r2); `slow` holds a run until $ST/release exists
setup3() { # setup3 MODE
  reset "$1"
  git -C "$SEED" push -q -f "$REMOTE/o/r2.git" main
  git --git-dir="$REMOTE/o/r2.git" branch -D feat/002-y >/dev/null 2>&1 || true
  git --git-dir="$REMOTE/o/r.git" branch -D feat/002-y >/dev/null 2>&1 || true
  ORDER2="$(printf '%s' "$ORDER" | sed -e 's#feat/001-x#feat/002-y#' -e 's#001: say hello#002: say hello again#')"
  for iss in 6 7; do
    echo '{"number":'$iss',"state":"open","labels":[{"name":"codex-cli"}]}' > "$ST/issue_$iss.json"
    jq -n --arg b "$ORDER2" '[{id: 1000, user: {login: "someone"}, body: "story text"}, {id: 1001, user: {login: "conwad-lab"}, body: $b}]' > "$ST/comments_$iss.json"
  done
  echo o/r2 > "$ST/repo_7"
}
tickbg() { # tickbg N [args]: a tick in the background, output in $T/outN, $T/errN, $T/rcN
  local n="$1"; shift
  ( PATH="$T/bin:$PATH" bash "$SKILL/bin/codex-cli-poll" "$@" > "$T/out$n" 2> "$T/err$n"; echo $? > "$T/rc$n" ) &
}
waitfor() { local i=0; while ! eval "$1"; do i=$((i+1)); [ "$i" -lt 150 ] || return 1; sleep 0.2; done; }
claimed() { jq -e 'any(.[]; .body | startswith("codex-cli: started"))' "$ST/comments_$1.json" >/dev/null; }
outcome_of() { jq -r '[.[] | select(.body | test("^codex-cli: (done|blocked|bounced)"))] | last | (.body // "") | split("\n")[0]' "$ST/comments_$1.json"; }

setup3 slow; rm -f "$T"/rc1 "$T"/rc2
tickbg 1
waitfor 'claimed 5 && [ -f $ST/codex_args ]'
check "parallel: the first tick holds slot 1 and the repo lock of o/r, and has a recovery file" '[ -d $T/work/.lock.1 ] && [ -d $T/work/.repo-o-r ] && [ -f $T/work/current.1 ]'
tickbg 2
waitfor 'claimed 7'
check "parallel: a second order in the other repo is claimed while the first run is going" 'claimed 7 && ! [ -f $T/rc1 ]'
check "parallel: the second tick holds slot 2 and o/r2; the order in the busy repo o/r is skipped (not claimed)" '[ -d $T/work/.lock.2 ] && [ -d $T/work/.repo-o-r2 ] && [ -f $T/work/current.2 ] && ! claimed 6'
tickbg 3
waitfor '[ -f $T/rc3 ]'
check "parallel: both slots busy, a third tick starts nothing and says why" '[ "$(cat $T/rc3)" = 0 ] && ! claimed 6 && grep -q "no free slot (2 of 2 busy" $T/err3'
touch "$ST/release"
waitfor '[ -f $T/rc1 ] && [ -f $T/rc2 ]'
check "parallel: both runs finish done, each on its own PR" '[ "$(outcome_of 5)" = "codex-cli: done" ] && [ "$(outcome_of 7)" = "codex-cli: done" ] && jq -e ".[0].title == \"002: say hello again\"" $ST/pulls_r2.json >/dev/null && jq -e ".[0].title == \"001: say hello\"" $ST/pulls.json >/dev/null'
check "parallel: runs.log has both runs" '[ "$(grep -c "done" $T/work/runs.log)" = 2 ]'
check "parallel: locks and recovery files are gone" '[ -z "$(ls -A $T/work | grep -E "^(\.lock|\.repo|current)" || true)" ] && [ -z "$(ls -A $T/work/wt 2>/dev/null)" ]'
: > "$ST/calls"; rm -f "$ST/release" "$ST/codex_args" "$T"/rc*
echo ok > "$ST/mode"; tick
check "same repo, one after the other: the order that waited is claimed by the next tick" 'claimed 6 && [ "$(outcome_of 6)" = "codex-cli: done" ] && [ "$(cat $T/rc)" = 0 ]'

# MAX_RUNS=1 keeps today's behaviour: the second tick waits although another repo has an order
setup3 slow; sed -i.bak 's/^MAX_RUNS=2/MAX_RUNS=1/' "$CONF"; rm -f "$T"/rc*
tickbg 1; waitfor 'claimed 5 && [ -f $ST/codex_args ]'
tickbg 2; waitfor '[ -f $T/rc2 ]'
check "MAX_RUNS=1: the second tick starts nothing, o/r2's order waits" '[ "$(cat $T/rc2)" = 0 ] && ! claimed 7 && ! [ -d $T/work/.lock.2 ] && grep -q "no free slot (1 of 1 busy" $T/err2'
touch "$ST/release"; waitfor '[ -f $T/rc1 ]'
sed -i.bak 's/^MAX_RUNS=1/MAX_RUNS=2/' "$CONF"

# the disk guard: under MIN_FREE_GB one run at a time, whatever MAX_RUNS says
setup3 slow; echo 1048576 > "$ST/df_kb"; rm -f "$T"/rc*   # 1 GB free, MIN_FREE_GB is 10
tickbg 1; waitfor 'claimed 5 && [ -f $ST/codex_args ]'
tickbg 2; waitfor '[ -f $T/rc2 ]'
check "low disk: a run goes, the second tick waits although MAX_RUNS is 2" '[ "$(cat $T/rc2)" = 0 ] && ! claimed 7 && ! [ -d $T/work/.lock.2 ] && grep -q "no free slot (1 of 2 busy, 1048576 KB free" $T/err2'
touch "$ST/release"; waitfor '[ -f $T/rc1 ]'
setup3 ok; echo garbage > "$ST/df_kb"; rm -f "$T"/rc*; tick
check "low disk: a df answer nobody can read counts as low; the run still goes, in slot 1" '[ "$(outcome_of 5)" = "codex-cli: done" ] && [ -z "$(ls -A $T/work | grep -E "^\.lock" || true)" ]'
setup3 ok; echo 1048576 > "$ST/df_kb"; sed -i.bak 's/^MIN_FREE_GB=10/MIN_FREE_GB=1/' "$CONF"; tick
check "disk exactly at MIN_FREE_GB is enough" '[ "$(outcome_of 5)" = "codex-cli: done" ]'
sed -i.bak 's/^MIN_FREE_GB=1$/MIN_FREE_GB=10/' "$CONF"

# stale locks: a dead holder's slot and repo are taken over, a live holder's are not
setup3 ok; mkdir -p "$T/work/.lock.1" "$T/work/.repo-o-r"; echo 999999 > "$T/work/.lock.1/pid"; echo 999999 > "$T/work/.repo-o-r/pid"
tick
check "stale: a dead holder's slot and repo lock are taken over, the order in o/r is built" '[ "$(outcome_of 5)" = "codex-cli: done" ]'
setup3 ok; sleep 60 & live=$!; mkdir -p "$T/work/.lock.1" "$T/work/.repo-o-r"; echo "$live" > "$T/work/.lock.1/pid"; echo "$live" > "$T/work/.repo-o-r/pid"
tick
check "live slot 1 and live o/r lock: the tick takes slot 2 and o/r2's order, leaves o/r alone" '[ "$(outcome_of 7)" = "codex-cli: done" ] && ! claimed 5 && ! claimed 6 && [ -d $T/work/.lock.1 ] && kill -0 $live'
kill "$live" 2>/dev/null; wait "$live" 2>/dev/null
setup3 ok; mkdir -p "$T/work/.lock.1"; tick
check "a lock whose pid is not written yet is young, not stale: slot 1 is left alone, slot 2 is used" '[ -d $T/work/.lock.1 ] && [ "$(outcome_of 5)" = "codex-cli: done" ]'

# recovery per slot: a dead run's current.N is bounced by whichever tick comes first; a live run's is left alone
setup3 ok; mkdir -p "$T/work/repos" "$T/work/wt"
echo "o/r2 7 dead-run 1001" > "$T/work/current.2"
jq '. + [{id: 1002, user: {login: "conwad-lab"}, body: "codex-cli: started dead-run on testmac for 1001"}]' "$ST/comments_7.json" > "$T/c.json" && mv "$T/c.json" "$ST/comments_7.json"
sleep 60 & live=$!; mkdir -p "$T/work/.lock.1"; echo "$live" > "$T/work/.lock.1/pid"; echo "o/r 5 live-run 1001" > "$T/work/current.1"
tick
check "recovery: the dead slot 2 run is bounced, the live slot 1 run's recovery file is untouched" 'jq -r ".[].body" $ST/comments_7.json | grep -q "^Reason: host slept or stopped (run dead-run on testmac never finished)" && [ -f $T/work/current.1 ] && grep -q live-run $T/work/current.1 && ! bodies | grep -q live-run'
kill "$live" 2>/dev/null; wait "$live" 2>/dev/null
setup3 ok; mkdir -p "$T/work/pending"; echo "o/r2 7 dead-run 1001" > "$T/work/current.2"; printf 'o/r 5\ncodex-cli: done\nlate\n' > "$T/work/pending/old-run"
tick
check "recovery: a dead slot's file is bounced although another slot ran this tick; a kept outcome is delivered once" '[ ! -f $T/work/current.2 ] && [ ! -d $T/work/.lock.2 ] && [ "$(bodies | grep -c "^late$")" = 1 ] && [ ! -f $T/work/pending/old-run ]'

# Codex round 1 on #45: a failing df, a stalled run beside a busy one, a stale-lock race, files a dead tick held, v0.8.22's record
setup3 ok; cat > "$T/bin/df" <<'D'
#!/usr/bin/env bash
exit 1
D
tick
check "df exits non-zero: counted as low disk, the run still goes" '[ "$(outcome_of 5)" = "codex-cli: done" ]'
cat > "$T/bin/df" <<'D'
#!/usr/bin/env bash
kb="$(cat "$ST/df_kb" 2>/dev/null || echo 104857600)"
printf 'Filesystem 1024-blocks Used Available Capacity Mounted on\n/dev/x 999999999 1 %s 1%% /\n' "$kb"
D

# a silent run is stopped at STALL_SEC although another run keeps writing session output
setup3 stall; rm -f "$T"/rc*
tickbg 1; waitfor '[ -f $ST/codex_args ]'
echo slow > "$ST/mode"; tickbg 2; waitfor 'claimed 7'
waitfor '[ "$(outcome_of 5)" = "codex-cli: bounced" ]'
check "stall beside a busy run: the silent run is bounced as stalled while the other still goes" 'last_comment | grep -q "^Reason: stalled" && ! [ -f $T/rc2 ]'
touch "$ST/release"; waitfor '[ -f $T/rc1 ] && [ -f $T/rc2 ]'
check "stall beside a busy run: the busy run finishes done" '[ "$(outcome_of 7)" = "codex-cli: done" ]'

# twenty processes find the same stale lock: exactly one takes it
LF="$T/lockfuncs.sh"; { echo 'RUN_LIMIT_SEC=60; log() { :; }'; sed -n '/^mtime()/,/^repo_lock()/p' "$SKILL/bin/codex-cli-poll" | sed '$d'; } > "$LF"
rm -rf "$T/lk"; mkdir -p "$T/lk/.lock.1"; echo 999999 > "$T/lk/.lock.1/pid"
for i in $(seq 1 20); do ( bash -c '. "$1"; take_lock "$2" && { echo got; sleep 4; }' _ "$LF" "$T/lk/.lock.1" > "$T/lk/got.$i" 2>/dev/null ) & done
wait
check "stale lock race: of twenty simultaneous takers exactly one wins" '[ "$(cat $T/lk/got.* | grep -c got)" = 1 ]'
rm -rf "$T/lk"; mkdir -p "$T/lk/.lock.1.takeover"; touch -d '2 minutes ago' "$T/lk/.lock.1.takeover" 2>/dev/null || touch -t "$(date -u -d '2 minutes ago' +%Y%m%d%H%M 2>/dev/null || date -u -v-2M +%Y%m%d%H%M)" "$T/lk/.lock.1.takeover"
mkdir -p "$T/lk/.lock.1"; echo 999999 > "$T/lk/.lock.1/pid"
bash -c '. "$1"; take_lock "$2"; echo $? > "$3"' _ "$LF" "$T/lk/.lock.1" "$T/lk/rc1"; bash -c '. "$1"; take_lock "$2"; echo $? > "$3"; sleep 1' _ "$LF" "$T/lk/.lock.1" "$T/lk/rc2"
check "a takeover mutex left by a dead process is cleared after a minute; the lock is taken by the next try" '[ "$(cat $T/lk/rc1)" = 1 ] && [ "$(cat $T/lk/rc2)" = 0 ]'

# files a dead tick held come back; a live tick's stay
setup3 ok; mkdir -p "$T/work/pending"; sleep 60 & live=$!
printf 'o/r 5\ncodex-cli: done\nfrom-dead\n' > "$T/work/pending/.sending.999999.dead-run"
printf 'o/r 5\ncodex-cli: done\nfrom-live\n' > "$T/work/pending/.sending.$live.live-run"
echo "o/r2 7 dead2 1001" > "$T/work/.recovering.999999.2"; echo "o/r2 7 live2 1001" > "$T/work/.recovering.$live.2"
tick
check "dead tick's files: the kept outcome is posted, the recovery record is bounced; a live tick's are left" '[ "$(bodies | grep -c "^from-dead$")" = 1 ] && ! bodies | grep -q "^from-live$" && [ -f $T/work/pending/.sending.$live.live-run ] && [ -f $T/work/.recovering.$live.2 ] && jq -r ".[].body" $ST/comments_7.json | grep -q "run dead2 on testmac never finished" && ! jq -r ".[].body" $ST/comments_7.json | grep -q live2'
kill "$live" 2>/dev/null; wait "$live" 2>/dev/null

# v0.8.22's single record `current`: bounced when its .lock has no live holder, left alone otherwise
setup3 ok; mkdir -p "$T/work"; echo "o/r2 7 legacy-run 1001" > "$T/work/current"
tick
check "legacy current: bounced, then removed" 'jq -r ".[].body" $ST/comments_7.json | grep -q "run legacy-run on testmac never finished" && [ ! -f $T/work/current ] && [ ! -d $T/work/.lock ]'
setup3 ok; mkdir -p "$T/work/.lock"; sleep 60 & live=$!; echo "$live" > "$T/work/.lock/pid"; echo "o/r2 7 legacy-live 1001" > "$T/work/current"
tick
check "legacy current with a live v0.8.22 holder: left alone" '[ -f $T/work/current ] && ! jq -r ".[].body" $ST/comments_7.json | grep -q legacy-live'
kill "$live" 2>/dev/null; wait "$live" 2>/dev/null

# MAX_RUNS lowered while a run still holds a higher slot: that run still counts
setup3 ok; sed -i.bak 's/^MAX_RUNS=2/MAX_RUNS=1/' "$CONF"; sleep 60 & live=$!; mkdir -p "$T/work/.lock.2"; echo "$live" > "$T/work/.lock.2/pid"
tick
check "MAX_RUNS 2 -> 1 with a live run in slot 2: nothing new starts" '! claimed 5 && ! claimed 7 && grep -q "no free slot (1 of 1 busy" $T/err'
echo 1048576 > "$ST/df_kb"; sed -i.bak 's/^MAX_RUNS=1/MAX_RUNS=2/' "$CONF"; tick
check "low disk with a live run in slot 2: nothing new starts" '! claimed 5 && ! claimed 7'
echo 104857600 > "$ST/df_kb"; rm -f "$ST/df_kb"
kill "$live" 2>/dev/null; wait "$live" 2>/dev/null

# a bad MAX_RUNS or MIN_FREE_GB stops the poller before it touches anything
sed -i.bak 's/^MAX_RUNS=2/MAX_RUNS=0/' "$CONF"; reset ok; : > "$ST/calls"; tick
check "MAX_RUNS=0: refused, no call" '[ "$(cat $T/rc)" = 2 ] && grep -q "MAX_RUNS must be" $T/err && [ ! -s $ST/calls ]'
sed -i.bak 's/^MAX_RUNS=0/MAX_RUNS=2/; s/^MIN_FREE_GB=10/MIN_FREE_GB=ten/' "$CONF"; tick
check "MIN_FREE_GB=ten: refused" '[ "$(cat $T/rc)" = 2 ] && grep -q "MIN_FREE_GB must be" $T/err'
sed -i.bak 's/^MIN_FREE_GB=ten/MIN_FREE_GB=10/' "$CONF"

# the dry run reports a repo another run holds and a full host without posting anything
setup3 ok; sleep 60 & live=$!; mkdir -p "$T/work/.lock.1" "$T/work/.repo-o-r"; echo "$live" > "$T/work/.lock.1/pid"; echo "$live" > "$T/work/.repo-o-r/pid"
tick --dry-run
check "dry-run: skips the busy repo, names o/r2's order" 'grep -q "would take build order 1001 on o/r2#7" $T/err && ! grep -q "^POST" $ST/calls'
mkdir -p "$T/work/.lock.2"; echo "$live" > "$T/work/.lock.2/pid"; tick --dry-run
check "dry-run: both slots held, no free slot" 'grep -q "no free slot (2 of 2 busy" $T/err && ! grep -q "would take" $T/err'
kill "$live" 2>/dev/null; wait "$live" 2>/dev/null

# the installer: one launchd job per slot, MAX_RUNS and MIN_FREE_GB with defaults in the config it writes
check "installer: the example config has MAX_RUNS=2 and MIN_FREE_GB=10" 'grep -qx "MAX_RUNS=2" "$SKILL/assets/codex-cli/codex-cli.env.example" && grep -qx "MIN_FREE_GB=10" "$SKILL/assets/codex-cli/codex-cli.env.example"'
check "installer dry-run: says there is one job per slot and the second job's label" 'grep -q "se.agent-team.codex-cli.2" $T/inst && grep -qi "MAX_RUNS" $T/inst'

# AQ: dependencies are installed before Codex starts; a bounce after Codex's commit keeps the branch
cat > "$T/bin/npm" <<'N'
#!/usr/bin/env bash
echo "npm $*" >> "$ST/order"
N
chmod +x "$T/bin/npm"
seed_line() { printf -- '%s\n' "$1" >> "$SEED/AGENTS.md"; git -C "$SEED" -c user.name=t -c user.email=t@t commit -qam "seed: $1"; }
seed_undo() { git -C "$SEED" reset -q --hard HEAD~1; }
export ST
reset ok; seed_line '- **Install:** `echo install >> "$ST/order"`'; git -C "$SEED" push -q -f "$REMOTE/o/r.git" main; tick
check "install: runs before Codex, then Codex, then done" '[ "$(cat $ST/order)" = "$(printf "install\ncodex")" ] && last_comment | head -1 | grep -qx "codex-cli: done"'
seed_undo
reset ok; printf '{}' > "$SEED/package-lock.json"; git -C "$SEED" add -A; git -C "$SEED" -c user.name=t -c user.email=t@t commit -qm lock; git -C "$SEED" push -q -f "$REMOTE/o/r.git" main; tick
check "install: no Install line but a lockfile on main gives npm ci before Codex" '[ "$(cat $ST/order)" = "$(printf "npm ci\ncodex")" ]'
seed_line '- **Install:** `echo custom >> "$ST/order"`'; git -C "$SEED" push -q -f "$REMOTE/o/r.git" main; reset ok; tick
check "install: an Install line overrides npm ci" '[ "$(cat $ST/order)" = "$(printf "custom\ncodex")" ]'
seed_undo; seed_undo
reset ok; tick
check "install: no lockfile and no line gives no install" '[ "$(cat $ST/order)" = "codex" ]'
seed_line '- **Install:** `echo bad >&2; exit 1`'; git -C "$SEED" push -q -f "$REMOTE/o/r.git" main; reset ok; tick
check "install red: bounced as install failed, Codex never called, nothing pushed" 'last_comment | grep -q "^Reason: install failed" && [ ! -e $ST/codex_args ] && ! remote_has feat/001-x && last_comment | grep -q "bad"'
seed_undo
reset red; tick
check "test red bounce: the branch is pushed and the outcome names it" 'remote_has feat/001-x && last_comment | grep -qx "Reason: test red" && last_comment | grep -q "^Branch: feat/001-x pushed, head [0-9a-f]\{40\}"'
reset redtoken; tick
check "test red with a token in the diff: the guard stops the push, reason stays test red" '! remote_has feat/001-x && last_comment | grep -qx "Reason: test red" && ! last_comment | grep -q "^Branch:" && [ ! -e $T/work/kept ]'
reset red; printf '#!/bin/sh\nexit 1\n' > "$REMOTE/o/r.git/hooks/pre-receive"; chmod +x "$REMOTE/o/r.git/hooks/pre-receive"; tick
rm -f "$REMOTE/o/r.git/hooks/pre-receive"
check "test red, push refused: the work is kept as a patch and the outcome says where" '! remote_has feat/001-x && last_comment | grep -q "^Reason: test red; push failed, work kept at $T/work/kept/.*\.patch" && ls $T/work/kept/*.patch >/dev/null && grep -q "other.txt" $T/work/kept/*.patch && ! last_comment | grep -q "^Branch:"'

# AQ review P1: the install only ever sees the default branch's tree; a fix order installs in a snapshot of main
seed_line '- **Install:** `pwd >> "$ST/instdir"; mkdir -p node_modules; echo m > node_modules/m`'; reset ok; tick
check "install in a build run: in the run's own worktree, node_modules never committed" 'tail -1 $ST/instdir | grep -q "/wt/[^/]*$" && ! tail -1 $ST/instdir | grep -q "\.inst$" && ! git --git-dir="$REMOTE/o/r.git" show feat/001-x:node_modules/m >/dev/null 2>&1 && remote_has feat/001-x'
jq --arg b "$FIX" '. + [{id: 5000, user: {login: "conwad-lab"}, body: $b}]' "$ST/comments_5.json" > "$T/c.json" && mv "$T/c.json" "$ST/comments_5.json"
echo fixonly > "$ST/mode"; : > "$ST/instdir"; tick
check "install in a fix run: in a throwaway snapshot of main, then moved over and removed" 'tail -1 $ST/instdir | grep -q "\.inst$" && last_comment | head -1 | grep -qx "codex-cli: done" && ! git --git-dir="$REMOTE/o/r.git" show feat/001-x:node_modules/m >/dev/null 2>&1 && [ -z "$(ls -A $T/work/wt 2>/dev/null)" ]'
seed_undo

# AR: container mode. A fake docker records every call, then runs the command the way the container would: in the
# directory mounted at /work, with HOME's .codex being the mounted codex-home, and an environment of only what -e gave.
cat > "$T/docker.fake" <<'D'
#!/usr/bin/env bash
set -u
{ printf 'docker'; printf ' %s' "$@"; echo; } >> "$ST/docker"
env > "$ST/docker_client_env"
case "$1" in
  info) [ ! -f "$ST/docker_down" ] || exit 1; exit 0 ;;
  build) [ ! -f "$ST/docker_nobuild" ] || exit 1; exit 0 ;;
  image) echo "sha256:$(printf '%064d' 7)"; exit 0 ;;
  ps) # with $ST/docker_ps: answer the name filter the way docker does, by a part of the name
      if [ -f "$ST/docker_ps" ]; then for a in "$@"; do case "$a" in name=*) f="${a#name=}"; printf 'id1 %s\nid2 %s4\nid3 /%s-g1\nid4 x%s\n' "$f" "$f" "$f" "$f" ;; esac; done; fi
      exit 0 ;;
  run) shift ;;
  *) exit 0 ;;
esac
work=""; chome=""; ghome=""; detached=0; envs=()
while [ $# -gt 0 ]; do
  case "$1" in
    --rm|--init|-i|-it) shift ;;
    -d) detached=1; shift ;;
    -e) envs+=("$2"); shift 2 ;;
    -v) src="${2%%:*}"; dst="${2#*:}"
        case "$dst" in /work) work="$src" ;; /home/codex/.codex) chome="$src" ;; /home/codex/.gemini) ghome="$src" ;; /proxy:ro) cp "$src"/* "$ST/" ;; esac
        shift 2 ;;
    -*) shift 2 ;;
    *) break ;;
  esac
done
shift   # the image
[ "$detached" = 0 ] || exit 0
bh="$ST/boxhome.$$"; mkdir -p "$bh"
if [ -n "$chome" ]; then ln -s "$chome" "$bh/.codex"; fi
if [ -n "$ghome" ]; then ln -s "$ghome" "$bh/.gemini"; fi
args=(); for a in "$@"; do case "$a" in /home/codex/.codex/*) a="$chome/${a#/home/codex/.codex/}" ;; esac; args+=("$a"); done
cd "$work" || exit 125
exec env -i PATH="$PATH" ST="$ST" FAKE_TOKEN="$FAKE_TOKEN" HOME="$bh" IN_BOX=1 ${envs[@]+"${envs[@]}"} "${args[@]}"
D
chmod +x "$T/docker.fake"
box_on() { cp "$T/docker.fake" "$T/bin/docker"; printf 'CODEX_CONTAINER=1\nCODEX_IMAGE=sha256:feed\n' >> "$CONF"; echo AUTH > "$T/home/.codex/auth.json"; }
box_off() { sed -i.bak -e '/^CODEX_CONTAINER/d' -e '/^CODEX_IMAGE/d' -e '/^CODEX_EGRESS/d' "$CONF"; }
runs() { grep "^docker run" "$ST/docker"; }
cat >> "$T/bin/codex" <<'C'
case "$mode" in
  round*)
    n=0; [ ! -f "$ST/count" ] || n="$(cat "$ST/count")"
    echo "$((n+1))" > "$ST/count"
    echo "$n" > hello.txt
    if [ "$n" -gt 0 ]; then
      case "$mode" in
        roundstall) sleep 30 ;;
        roundguard) mkdir -p .github; echo x > .github/bad ;;
        roundblocked) echo "Hinder: missing choice" > "$last"; exit 0 ;;
        roundsilent) exit 0 ;;
        roundquota) printf 'ERROR: You\xe2\x80\x99ve hit your usage limit. try again at Dec 22nd, 2026 12:21 AM.\n'; exit 1 ;;
        roundgit) mkdir -p sub/.git ;;
      esac
    fi
    echo "Hinder: inga" > "$last" ;;
  linkout) echo hi > hello.txt; ln -s /etc/passwd out; printf 'Hinder: inga\n' > "$last" ;;
  linkup)  echo hi > hello.txt; mkdir -p d; ln -s ../../x d/up; printf 'Hinder: inga\n' > "$last" ;;
  linkin)  mkdir -p d; ln -s ../hello.txt d/in; echo hi > hello.txt; printf 'Hinder: inga\n' > "$last" ;;
  linkvia) echo hi > hello.txt; mkdir -p a; ln -s .. a/up; ln -s a/up/../outside out; printf 'Hinder: inga\n' > "$last" ;;
  linkloop) echo hi > hello.txt; ln -s l2/x l1; ln -s l1/y l2; printf 'Hinder: inga\n' > "$last" ;;
  lastlink) echo hi > hello.txt; echo "HOSTSECRET" > "$ST/hostsecret"; printf 'Hinder: inga\n' >> "$ST/hostsecret"; rm -f "$last"; ln -s "$ST/hostsecret" "$last" ;;
  sessonly) mkdir -p "$(dirname "$sess")"; n=0; while [ "$n" -lt 8 ]; do echo x >> "$sess"; sleep 1; n=$((n+1)); done; echo hi > hello.txt; printf 'Hinder: inga\n' > "$last" ;;
  dotgit)  echo hi > hello.txt; mkdir -p sub/.git; printf 'Hinder: inga\n' > "$last" ;;
esac
C

# with docker on the PATH but CODEX_CONTAINER off, nothing changes: Codex on the host, in its sandbox
cp "$T/docker.fake" "$T/bin/docker"; reset ok; tick
check "container off: codex exec -s workspace-write on the host, docker never called" 'grep -q -- " -s workspace-write " $ST/codex_args && [ ! -e $ST/docker ] && ! grep -q "^IN_BOX=" $ST/codex_env && last_comment | head -1 | grep -qx "codex-cli: done"'

box_on
seed_line '- **Install:** `echo "install in $PWD" >> "$ST/order"`'; reset ok; GH_TOKEN=t1 GITHUB_TOKEN=t2 tick
check "container: done, branch pushed with Codex's file, Test before commit green" 'last_comment | head -1 | grep -qx "codex-cli: done" && git --git-dir="$REMOTE/o/r.git" show feat/001-x:hello.txt | grep -qx hi && last_comment | grep -qF "Test before commit: green"'
check "container: Codex ran inside, with full access there and no sandbox flag of the host's" 'grep -q "^IN_BOX=1$" $ST/codex_env && grep -q -- "exec -m gpt-6.3-astra -s danger-full-access --skip-git-repo-check -o " $ST/codex_args && ! grep -q workspace-write $ST/docker'
check "container: every run is non-root, without capabilities or new privileges, limited, the image by id and never pulled" '[ "$(runs | count)" = 2 ] && [ "$(runs | grep -c -- "--user 1000:1000 --cap-drop ALL --security-opt no-new-privileges --memory 8g --cpus 4 --pids-limit 4096 .* sha256:feed ")" = 2 ] && [ "$(runs | grep -c -- "--pull never")" = 2 ]'
check "container: no -e, no token, no Keychain, no config and no home folder in any docker call" '! grep -q -- " -e " $ST/docker && ! sed "s/ sha256:feed .*//" $ST/docker | grep -qE "GH_TOKEN|GITHUB_TOKEN|Keychain|\.config|find-generic-password" && ! grep -qF "$FAKE_TOKEN" $ST/docker && ! grep -q -- "-v $T/home" $ST/docker && ! grep -Eq "^(GH_|GITHUB_)(ENTERPRISE_)?TOKEN=" $ST/docker_client_env'
check "container: the only mounts are the run's tree, its codex-home and a read-only copy of auth.json; the gates get the tree alone" '[ "$(runs | grep "codex exec" | grep -o -- " -v [^ ]*" | count)" = 3 ] && runs | grep "codex exec" | grep -q -- "-v $T/work/wt/[^ /]*\.box/auth\.json:/home/codex/\.codex/auth\.json:ro" && [ "$(runs | grep -v "codex exec" | grep -o -- " -v [^ ]*" | count)" = 1 ] && [ "$(runs | grep -v "codex exec" | grep -o -- " -v [^ ]*" | grep -c -v -- "-v $T/work/wt/[^ /]*\.box/[a-z.0-9]*:/work$")" = 0 ] && [ "$(grep -o -- " -v [^ ]*" $ST/docker | grep -c -v "^ -v $T/work/wt/")" = 0 ]'
check "container: install then Codex in one container, then install and the gate in one container on a fresh export of the commit" '[ "$(sed -e "s#$T/work/wt/[^/]*\.box/##" $ST/order)" = "$(printf "install in tree\ncodex\ninstall in gate.1")" ] && runs | sed -n 1p | grep -q "codex exec" && runs | sed -n 2p | grep -q "gate\.1:/work .* test -f hello.txt"'
check "container: the run's directory, the sign-in copy and the worktree are gone; the token is in no log" '[ -z "$(ls -A $T/work/wt 2>/dev/null)" ] && ! grep -rqF "$FAKE_TOKEN" $T/work $T/out $T/err && grep -q "^docker ps -a --filter name=cli-" $ST/docker'
seed_undo

reset red; tick
check "container, test red: the gate ran in the container, the host pushed the branch" 'last_comment | grep -qx "Reason: test red" && remote_has feat/001-x && runs | grep -v "codex exec" | grep -q "test -f hello.txt"'
reset token; tick
check "container: the push guard still runs on the host and stops a token in the diff" 'last_comment | grep -q "^Reason: guard: the diff contains a GitHub token" && ! remote_has feat/001-x'
reset linkout; tick
check "container: a new symlink to an absolute path is refused, nothing pushed" 'last_comment | grep -q "^Reason: guard: the symlink out points outside the repo" && ! remote_has feat/001-x'
reset linkup; tick
check "container: a new symlink that climbs out of the repo is refused" 'last_comment | grep -q "^Reason: guard: the symlink d/up points outside the repo" && ! remote_has feat/001-x'
reset linkin; tick
check "container: a symlink that stays inside the repo is pushed as a link" 'last_comment | head -1 | grep -qx "codex-cli: done" && git --git-dir="$REMOTE/o/r.git" ls-tree feat/001-x d/in | grep -q "^120000 "'
reset linkvia; tick
check "container: a symlink that leaves the repo through another symlink is refused" 'last_comment | grep -q "^Reason: guard: the symlink out points outside the repo" && ! remote_has feat/001-x'
reset linkloop; tick
check "container: symlinks that never settle are refused" 'last_comment | grep -q "^Reason: guard: the symlink .* points outside the repo" && ! remote_has feat/001-x'
reset lastlink; tick
check "container: a last message that is a symlink is not read on the host" 'last_comment | grep -q "^Reason: no Hinder line" && ! bodies | grep -q HOSTSECRET && ! grep -rq HOSTSECRET $T/work'
reset dotgit; tick
check "container: a .git entry made in the tree is refused before git reads it" 'last_comment | grep -q "^Reason: guard: the container left a .git entry in the tree" && ! remote_has feat/001-x'

# the gate rewrites a tracked file: seen on the gate's export, bounced, the commit kept
reset ok; rm -rf "$T/fmt"; git clone -q "$REMOTE/o/r.git" "$T/fmt"
printf -- '- **Test before commit:** `test -f hello.txt && echo formatted > hello.txt`\n' > "$T/fmt/AGENTS.md"
git -C "$T/fmt" -c user.name=t -c user.email=t@t commit -qam "fmt gate" && git -C "$T/fmt" push -q origin main
tick
check "container: a gate that rewrites a tracked file is bounced" 'last_comment | grep -q "^Reason: Test before commit changed tracked files" && last_comment | grep -q "hello.txt" && git --git-dir="$REMOTE/o/r.git" show feat/001-x:hello.txt | grep -qx hi'

# what the install leaves outside /work (pip --user, a module cache) is there for Codex and for the gate: same container
reset ok; rm -rf "$T/fmt"; git clone -q "$REMOTE/o/r.git" "$T/fmt"
printf -- '- **Test before commit:** `test -f hello.txt && test -f "$HOME/dep"`\n- **Install:** `echo dep > "$HOME/dep"`\n' > "$T/fmt/AGENTS.md"
git -C "$T/fmt" -c user.name=t -c user.email=t@t commit -qam "home install" && git -C "$T/fmt" push -q origin main
tick
check "container: an install that writes outside /work still serves the gate" 'last_comment | head -1 | grep -qx "codex-cli: done" && last_comment | grep -qF "Test before commit: green"'
reset ok; rm -rf "$T/fmt"; git clone -q "$REMOTE/o/r.git" "$T/fmt"
printf -- '- **Test before commit:** `test -f hello.txt`\n- **Install:** `echo no registry >&2; exit 3`\n' > "$T/fmt/AGENTS.md"
git -C "$T/fmt" -c user.name=t -c user.email=t@t commit -qam "bad install" && git -C "$T/fmt" push -q origin main
tick
check "container: a failing install is bounced as install failed with its output, Codex never called" 'last_comment | grep -q "^Reason: install failed" && last_comment | grep -q "no registry" && [ ! -e $ST/codex_args ] && ! remote_has feat/001-x'

# Docker down, no sign-in file, a stalled run
# the container's install failing with a 429 from the registry is an install failure, not Codex's quota (NOT_QUOTA)
seed_line '- **Install:** `echo "npm ERR! 429 Too Many Requests"; exit 1`'; reset ok; tick
check "container: an install that fails with a 429 is bounced as install failed, Codex is not cooled" 'last_comment | head -1 | grep -qx "codex-cli: bounced" && last_comment | grep -q "^Reason: install failed" && [ ! -f $T/work/.provider-out.codex ] && ! bodies | grep -q "^codex-cli: waiting"'
seed_undo
reset ok; touch "$ST/docker_down"; tick
check "container: Docker not answering is bounced as container host down, Codex never called" 'last_comment | grep -q "^Reason: container host down" && [ ! -e $ST/codex_args ] && ! runs >/dev/null'
reset ok; mv "$T/home/.codex/auth.json" "$T/auth.away"; tick; mv "$T/auth.away" "$T/home/.codex/auth.json"
check "container: no Codex sign-in file is a bounce that says so" 'last_comment | grep -q "^Reason: container: no Codex sign-in file" && [ ! -e $ST/codex_args ]'
reset sessonly; tick
check "container: session files are the container's and are not what the stall watch reads" 'last_comment | grep -q "^Reason: stalled"'
reset stall; tick
check "container: a stalled run is stopped by removing its container" 'last_comment | grep -q "^Reason: stalled" && grep -q "^docker rm -f cli-[0-9TZ-]*$" $ST/docker && ! pgrep -f "sleep 30" >/dev/null'

# an egress allowlist: an internal network, the proxy sidecar, and only the proxy's address in the environment
echo 'CODEX_EGRESS="registry.npmjs.org openai.com"' >> "$CONF"; reset ok; tick
check "egress list: internal network, sidecar on it and on the bridge, removed afterwards" 'grep -q "^docker network create --internal cli-[^ ]*-net$" $ST/docker && grep -q "^docker run -d .*--cap-drop ALL .*--network cli-[^ ]*-net -v [^ ]*/proxy:/proxy:ro sha256:feed tinyproxy -d -c /proxy/tinyproxy.conf$" $ST/docker && grep -q "^docker network connect bridge cli-[^ ]*-proxy$" $ST/docker && grep -q "^docker network rm cli-[^ ]*-net$" $ST/docker'
check "egress list: every container is on the internal network and gets only the proxy variables" '[ "$(runs | grep -v " -d " | grep -c -- "--network cli-[^ ]*-net ")" = "$(runs | grep -vc " -d ")" ] && [ "$(grep -o -- " -e [A-Za-z_]*=" $ST/docker | sort -u | tr -d "\n")" = " -e HTTPS_PROXY= -e HTTP_PROXY= -e NO_PROXY= -e http_proxy= -e https_proxy= -e no_proxy=" ] && last_comment | head -1 | grep -qx "codex-cli: done"'
check "egress list: the filter lets the listed domains and their subdomains through, nothing else" '[ "$(cat $ST/filter)" = "$(printf "(^|\\\\.)registry\\\\.npmjs\\\\.org\$\n(^|\\\\.)openai\\\\.com\$")" ] && grep -qx "FilterDefaultDeny Yes" $ST/tinyproxy.conf'
sed -i.bak '/^CODEX_EGRESS/d' "$CONF"

# AT: only listed container builds can spend a fix round.
cp "$CONF" "$T/before-rounds"
echo 'POLL_SEC=0.1' >> "$CONF"
unchanged_red() { last_comment | grep -qx "Reason: test red" && ! last_comment | grep -q "^Fix rounds:"; }
reset red; CODEX_FIX_REPOS=o/r2 tick
check "rounds: unlisted repo" 'unchanged_red'
export CODEX_FIX_REPOS="o/r2 o/r"
reset red; CODEX_FIX_ROUNDS=0 tick
check "rounds: zero" 'unchanged_red'
reset red; CODEX_FIX_ROUNDS=bad tick
check "rounds: invalid limit" 'unchanged_red'
box_off; reset red; tick
check "rounds: host mode" 'unchanged_red && [ ! -e "$ST/docker" ]'
box_on
round_gate() {
  printf -- '- **Test before commit:** `%s`\n' "$1" > "$SEED/AGENTS.md"
  seed_line '- **Install:** `echo installed >> "$ST/order"`'
}
round_gate 'grep -qx 1 hello.txt || { for i in {1..61}; do echo line-$i; done; echo "failure $FAKE_TOKEN"; false; }'
reset round; GH_TOKEN=t1 tick
check "round: done with two commits" 'last_comment | grep -qx "codex-cli: done" && last_comment | grep -qx "Fix rounds: 1" && [ "$(git --git-dir="$REMOTE/o/r.git" rev-list --count main..feat/001-x)" = 2 ] && git --git-dir="$REMOTE/o/r.git" log -1 --format=%s feat/001-x | grep -qx "001: say hello (fix round 1)"'
check "round: logged once, both installs repeated on fresh exports" '[ "$(grep -c "fix round 1 of 3 on o/r#5: Test before commit red" "$T/err")" = 1 ] && [ "$(grep -c installed "$ST/order")" = 4 ] && runs | grep -q "gate.2:/work"'
first="$(runs | grep "codex exec" | head -1)"
second="$(runs | grep "codex exec" | tail -1)"
check "round: same three mounts and arguments except the name" '[[ "$second" == *-f1\ * ]] && [ "${second/-f1 / }" = "$first" ] && [ "$(echo "$second" | grep -o -- " -v " | count)" = 3 ] && ! echo "$second" | grep -Eq "GH_TOKEN|$T/home|$FAKE_TOKEN"'
check "round: only the redacted tail and original order on stdin" 'grep -qx -- "--- FIX ROUND 1 OF 3 ---" "$ST/prompt" && grep -qx "line-3" "$ST/prompt" && ! grep -qx "line-2" "$ST/prompt" && grep -Fxq "failure [redacted]" "$ST/prompt" && ! grep -qF "$FAKE_TOKEN" "$ST/prompt" && grep -qx "Goal: write hello.txt." "$ST/prompt"'
reset roundstall; tick
check "round: stall removes its own container" 'last_comment | grep -q "^Reason: stalled" && grep -q "^docker rm -f cli-.*-f1$" "$ST/docker"'
reset roundguard; CODEX_FIX_ROUNDS=1 tick
check "round: final guard refuses push" 'last_comment | grep -q "^Reason: guard" && ! remote_has feat/001-x'
reset roundgit; tick
check "round: tree checked again" 'last_comment | grep -q "left a .git entry" && ! remote_has feat/001-x'
reset roundblocked; tick
check "round: blocked keeps first commit" 'last_comment | grep -qx "Reason: fix round 1 blocked: Hinder: missing choice" && remote_has feat/001-x'
reset roundsilent; tick
check "round: cannot reuse a stale Hinder line" 'last_comment | grep -qx "Reason: no Hinder line"'
check "round: missing Hinder bounces and keeps the first commit" 'last_comment | grep -qx "codex-cli: bounced" && last_comment | grep -qx "Reason: no Hinder line" && git --git-dir="$REMOTE/o/r.git" show feat/001-x:hello.txt | grep -qx 0'
seed_undo
round_gate 'false'
reset round; CODEX_FIX_ROUNDS=2 tick
check "rounds: exhausted, work kept" 'last_comment | grep -qx "Reason: test red after 2 fix rounds" && remote_has feat/001-x && [ "$(cat "$ST/count")" = 3 ]'
seed_undo
round_gate 'grep -qx 1 hello.txt || echo dirty > hello.txt'
reset round; tick
check "round: green but dirty retried" 'last_comment | grep -qx "codex-cli: done" && last_comment | grep -qx "Fix rounds: 1"'
seed_undo
# Codex's quota is spent in a fix round: the work is kept and pushed, the outcome is a bounce that says why, no waiting comment
round_gate 'grep -qx 1 hello.txt || false'
reset roundquota; tick
check "round: quota spent in a fix round: bounced with the work kept, no waiting comment" 'last_comment | head -1 | grep -qx "codex-cli: bounced" && last_comment | grep -q "^Reason: fix round 1: every provider is out (quota)" && remote_has feat/001-x && ! bodies | grep -q "^codex-cli: waiting" && [ -f $T/work/.provider-out.codex ]'
rm -f $T/work/.provider-out.codex
seed_undo
reset round; plan_proof 'Proof: hello.txt — grep -qx 1 hello.txt'; tick
check "round: red proof reruns both gates" 'last_comment | grep -qx "codex-cli: done" && [ "$(runs | grep -vc "codex exec")" = 4 ] && grep -q "The gate Proof is red" "$ST/prompt"'
# Advance the fake clock only once the first gate runs.
round_gate 'touch "$ST/late"; false'
export REAL_DATE="$(command -v date)"
cat > "$T/bin/date" <<'D'
#!/usr/bin/env bash
if [ "$1" = +%s ] && [ -f "$ST/late" ]; then echo $(( $("$REAL_DATE" +%s) + 50 ))
else exec "$REAL_DATE" "$@"; fi
D
chmod +x "$T/bin/date"
reset round; tick
check "round: under a fifth left" 'unchanged_red && [ "$(cat "$ST/count")" = 1 ]'
rm -f "$T/bin/date"; seed_undo
unset CODEX_FIX_REPOS REAL_DATE
mv "$T/before-rounds" "$CONF"

# ---- story AF1: agy (Gemini) as the second provider, only in the container, off unless BUILD_PROVIDERS lists it [V5] [V6]
# fake agy: `usage` prints $ST/agy_usage; `login --status` exits $ST/agy_login; a prompt run acts per $ST/agymode and
# records its argv, its environment, its directory and what its ~/.gemini holds
cat > "$T/bin/agy" <<'A'
#!/usr/bin/env bash
set -u
echo "agy $*" >> "$ST/agy_calls"
case "${1:-}" in
  usage) cat "$ST/agy_usage" 2>/dev/null || echo "Weekly Limit Remaining: 88% (resets Dec 28)"; exit "$(cat "$ST/agy_usage_rc" 2>/dev/null || echo 0)" ;;
  login) exit "$(cat "$ST/agy_login" 2>/dev/null || echo 0)" ;;
esac
echo "$*" > "$ST/agy_args"; env > "$ST/agy_env"; pwd > "$ST/agy_pwd"; ls -A "$HOME/.gemini" > "$ST/agy_home_ls" 2>&1
echo agy >> "$ST/order"
case "$*" in *"Reply with exactly: OK"*) echo '{"status":"SUCCESS","response":"OK"}'; exit 0 ;; esac
case "$(cat "$ST/agymode" 2>/dev/null || echo ok)" in
  ok)      echo hi > hello.txt; echo scribble > "$HOME/.gemini/refreshed"
           printf '{\n  "conversation_id": "c1",\n  "status": "SUCCESS",\n  "response": "- AC1: hello.txt written\\n\\nHinder: inga",\n  "num_turns": 3\n}\n' ;;
  quota)   echo junk > agyjunk.txt; echo "error: Individual quota reached. Please upgrade your subscription to increase your limits. Resets in 2h0m0s." >&2; exit 3 ;;
  jsonquota) echo '{"status":"ERROR","error":"Individual quota reached. Resets in 1h0m0s."}'; exit 3 ;;
  failed)  echo hi > hello.txt; echo '{"status":"FAILED","response":"Hinder: inga","error":"tool call denied"}' ;;
  nohinder) echo hi > hello.txt; echo '{"status":"SUCCESS","response":"all done"}' ;;
  nojson)  echo hi > hello.txt; echo "Hinder: inga" ;;
  leakmsg) echo hi > hello.txt; printf '{"status":"SUCCESS","response":"saw rt-0123456789abcdefXYZ and bare-0123456789abcdefXYZ and ya29.A0abcdefghijklmnopqrstuvwxyz\\n\\nHinder: inga"}\n' ;;
  leakfile) cat "$HOME/.gemini/antigravity-cli/antigravity-oauth-token" > hello.txt; echo '{"status":"SUCCESS","response":"Hinder: inga"}' ;;
  leakjson) echo "x rt-0123456789abcdefXYZ y" > hello.txt; echo '{"status":"SUCCESS","response":"Hinder: inga"}' ;;
  leakquoted) echo '{"refresh_token":"1//0abcdefghijklmnopqrstuvwxyz"}' > hello.txt; echo '{"status":"SUCCESS","response":"Hinder: inga"}' ;;
  leakline) printf 'x\n1//0abcdefghijklmnopqrstuvwxyz\n' > hello.txt; echo '{"status":"SUCCESS","response":"Hinder: inga"}' ;;
  leakshape) echo "t=1//0abcdefghijklmnopqrstuvwxyz" > hello.txt; echo '{"status":"SUCCESS","response":"Hinder: inga"}' ;;
esac
A
chmod +x "$T/bin/agy"
AGYH="$T/agy-home"; mkdir -p "$AGYH/antigravity-cli"; echo CONTAINER-LOGIN > "$AGYH/antigravity-cli/antigravity-oauth-token"
agy_runs() { grep "^docker run" "$ST/docker" | grep -- " agy --model "; }
NOW0=1797800000

# off by default: with the sign-in in place and Codex out of quota, agy is not called and the order waits
reset quota; AGY_HOME="$AGYH" PROVIDER_NOW=$NOW0 tick
check "agy not listed: never called, the order waits for Codex" '[ ! -e $ST/agy_calls ] && bodies | grep -q "^codex-cli: waiting, all providers out until" && ! bodies | grep -q "^codex-cli: bounced"'
rm -f $T/work/.provider-out.* $T/work/.provider-hist.*

# listed: Codex's quota is spent, agy builds in the same claim from a clean tree
reset quota; BUILD_PROVIDERS="codex agy" AGY_HOME="$AGYH" PROVIDER_NOW=$NOW0 tick
check "agy: Codex out of quota, agy builds: done, provider and switch named, agy's model on the Run line" 'last_comment | head -1 | grep -qx "codex-cli: done" && last_comment | grep -qx "provider: agy" && last_comment | grep -qx "switched from codex: quota" && last_comment | grep -q "^Run: .*, gemini-helium-medium, order 1001$"'
check "agy: its file is pushed, Codex's half-built file is not, Codex is cooling and agy is not" 'git --git-dir="$REMOTE/o/r.git" show feat/001-x:hello.txt | grep -qx hi && ! git --git-dir="$REMOTE/o/r.git" cat-file -e feat/001-x:junk.txt 2>/dev/null && [ -f $T/work/.provider-out.codex ] && [ ! -f $T/work/.provider-out.agy ]'
check "agy: the commit and the PR body carry the line Built-by: agy, so a Gemini review does not count on it" 'git --git-dir="$REMOTE/o/r.git" log -1 --format=%B feat/001-x | grep -qx "Built-by: agy (gemini-helium-medium)" && jq -r .body $ST/pr_new_77.json | grep -qx "Built-by: agy (gemini-helium-medium)"'
check "agy: ran in the container on the run's tree, with the model, the flags, JSON output and its own time limit" 'grep -q "^IN_BOX=1$" $ST/agy_env && grep -q "/wt/[^/]*\.box/tree$" $ST/agy_pwd && grep -q -- "^--model gemini-helium-medium --mode accept-edits --dangerously-skip-permissions --output-format json --print-timeout 20m -p You are the Coder" $ST/agy_args'
check "agy: non-root, no capabilities, limits, image by id; its only mounts are the tree and a copy of the container sign-in" '[ "$(agy_runs | count)" = 1 ] && agy_runs | grep -q -- "--user 1000:1000 --cap-drop ALL --security-opt no-new-privileges --memory 8g --cpus 4 --pids-limit 4096 .* sha256:feed " && [ "$(agy_runs | sed "s/ sha256:feed .*//" | grep -o -- " -v [^ ]*" | count)" = 2 ] && agy_runs | grep -q -- "-v $T/work/wt/[^ /]*\.box/agy-home:/home/codex/\.gemini sha256:feed"'
check "agy: the sign-in it saw is the copy; what it wrote there is gone and AGY_HOME is untouched" 'grep -qx antigravity-cli $ST/agy_home_ls && [ ! -e "$AGYH/refreshed" ] && [ "$(cat "$AGYH/antigravity-cli/antigravity-oauth-token")" = CONTAINER-LOGIN ] && [ -z "$(ls -A $T/work/wt 2>/dev/null)" ]'
check "agy: no token, Keychain, Codex sign-in or home folder in its container, no -e, and the usage was read first" '! agy_runs | grep -q -- " -e " && ! agy_runs | grep -qE "auth\.json|codex-home|-v $T/home" && ! grep -qF "$FAKE_TOKEN" $ST/docker && ! grep -Eq "^(GH_|GITHUB_)" $ST/agy_env && grep -q "^TZ=UTC$" $ST/agy_env && grep -q "^GEMINI_FORCE_FILE_STORAGE=true$" $ST/agy_env && head -1 $ST/agy_calls | grep -qx "agy usage"'
rm -f $T/work/.provider-out.* $T/work/.provider-hist.* $T/work/.provider-usage.agy

# the threshold: at 10 per cent left or less agy is not called (the order waits for Codex); 11 is enough
for pct in 9 10; do
  reset quota; echo "Weekly Limit Remaining: $pct% (resets Dec 28)" > "$ST/agy_usage"; BUILD_PROVIDERS="codex agy" AGY_HOME="$AGYH" PROVIDER_NOW=$NOW0 tick
  check "agy at $pct per cent left: not called, the order waits" '[ ! -e $ST/agy_args ] && bodies | grep -q "^codex-cli: waiting, all providers out until" && ! bodies | grep -q "^codex-cli: bounced" && grep -q "agy is not called" $T/err'
  rm -f $T/work/.provider-out.* $T/work/.provider-hist.* $T/work/.provider-usage.agy
done
reset quota; echo "Weekly Limit Remaining: 11%" > "$ST/agy_usage"; BUILD_PROVIDERS="codex agy" AGY_HOME="$AGYH" PROVIDER_NOW=$NOW0 tick
check "agy at 11 per cent left: called" 'last_comment | grep -qx "provider: agy"'
# one reading is trusted for AGY_USAGE_TTL_MIN: the next tick inside it asks nothing, a tick after it asks again
reset ok; mkdir -p $T/work; echo $((NOW0 + 9000)) > $T/work/.provider-out.codex; echo "$NOW0 50" > $T/work/.provider-usage.agy
BUILD_PROVIDERS="codex agy" AGY_HOME="$AGYH" PROVIDER_NOW=$((NOW0 + 60)) tick
check "agy: a fresh usage reading is reused" 'last_comment | grep -qx "provider: agy" && ! grep -qx "agy usage" $ST/agy_calls && ! last_comment | grep -q "^switched from"'
reset ok; mkdir -p $T/work; echo $((NOW0 + 9000)) > $T/work/.provider-out.codex; echo "$NOW0 50" > $T/work/.provider-usage.agy; echo "5h Limit Remaining 4 %" > "$ST/agy_usage"
BUILD_PROVIDERS="codex agy" AGY_HOME="$AGYH" PROVIDER_NOW=$((NOW0 + 1000)) tick
check "agy: an old usage reading is read again, and the new one decides" 'grep -qx "agy usage" $ST/agy_calls && [ ! -e $ST/agy_args ] && [ "$(cat $T/work/.provider-usage.agy)" = "$((NOW0 + 1000)) 4" ]'
rm -f $T/work/.provider-out.* $T/work/.provider-hist.* $T/work/.provider-usage.agy
# a usage answer that cannot be read is not a go
reset quota; echo "something changed in this version" > "$ST/agy_usage"; BUILD_PROVIDERS="codex agy" AGY_HOME="$AGYH" PROVIDER_NOW=$NOW0 tick
check "agy: usage unreadable: not called" '[ ! -e $ST/agy_args ] && grep -q "nothing readable" $T/err && bodies | grep -q "^codex-cli: waiting"'
rm -f $T/work/.provider-out.* $T/work/.provider-hist.* $T/work/.provider-usage.agy

# agy's own quota: both are out, the claim is withdrawn, one waiting comment, agy cools for the span it named
reset quota; echo quota > "$ST/agymode"; BUILD_PROVIDERS="codex agy" AGY_HOME="$AGYH" PROVIDER_NOW=$NOW0 tick
check "agy quota after Codex quota: waiting, no bounce, agy cooling until its Resets-in span, nothing pushed" 'bodies | grep -q "^codex-cli: waiting, all providers out until" && ! bodies | grep -q "^codex-cli: bounced" && [ "$(cat $T/work/.provider-out.agy)" = "$((NOW0 + 7260))" ] && ! remote_has feat/001-x && [ -z "$(ls -A $T/work/wt 2>/dev/null)" ]'
rm -f $T/work/.provider-out.* $T/work/.provider-hist.* $T/work/.provider-usage.agy
reset quota; echo jsonquota > "$ST/agymode"; BUILD_PROVIDERS="codex agy" AGY_HOME="$AGYH" PROVIDER_NOW=$NOW0 tick
check "agy quota reported only in its JSON: read the same way" '[ "$(cat $T/work/.provider-out.agy)" = "$((NOW0 + 3660))" ] && ! bodies | grep -q "^codex-cli: bounced"'
rm -f $T/work/.provider-out.* $T/work/.provider-hist.* $T/work/.provider-usage.agy
# only status SUCCESS with exit 0 is a finished run
reset quota; echo failed > "$ST/agymode"; BUILD_PROVIDERS="codex agy" AGY_HOME="$AGYH" PROVIDER_NOW=$NOW0 tick
check "agy exits 0 without status SUCCESS: bounced, its Hinder line not believed, no cooldown for agy" 'last_comment | head -1 | grep -qx "codex-cli: bounced" && last_comment | grep -q "^Reason: no Hinder line, agy exited 1" && [ ! -f $T/work/.provider-out.agy ] && ! remote_has feat/001-x'
rm -f $T/work/.provider-out.* $T/work/.provider-hist.* $T/work/.provider-usage.agy
reset quota; echo nojson > "$ST/agymode"; BUILD_PROVIDERS="codex agy" AGY_HOME="$AGYH" PROVIDER_NOW=$NOW0 tick
check "agy output that is no JSON result: bounced" 'last_comment | head -1 | grep -qx "codex-cli: bounced" && ! remote_has feat/001-x'
rm -f $T/work/.provider-out.* $T/work/.provider-hist.* $T/work/.provider-usage.agy
reset quota; echo nohinder > "$ST/agymode"; BUILD_PROVIDERS="codex agy" AGY_HOME="$AGYH" PROVIDER_NOW=$NOW0 tick
check "agy without a Hinder line: bounced as for Codex" 'last_comment | grep -q "^Reason: no Hinder line$"'
rm -f $T/work/.provider-out.* $T/work/.provider-hist.* $T/work/.provider-usage.agy
# Codex available: agy is not asked and not called
reset ok; BUILD_PROVIDERS="codex agy" AGY_HOME="$AGYH" tick
check "agy listed, Codex available: Codex builds, agy not touched, no Built-by line" 'last_comment | grep -qx "provider: codex" && [ ! -e $ST/agy_calls ] && ! git --git-dir="$REMOTE/o/r.git" log -1 --format=%B feat/001-x | grep -q "^Built-by:"'

# the sign-in must be the container's own; a bad setting stops the poller before it touches anything
reset ok; : > "$ST/calls"; BUILD_PROVIDERS="codex agy" tick
check "agy listed without AGY_HOME: exit 2, no call" '[ "$(cat $T/rc)" = 2 ] && grep -q "AGY_HOME is not set" $T/err && [ ! -s $ST/calls ]'
mkdir -p "$T/home/.gemini/antigravity-cli" "$T/home/Library/Keychains"; echo x > "$T/home/.gemini/antigravity-cli/t"; echo x > "$T/home/Library/Keychains/k"
for bad in "$T/home" "$T/home/.gemini" "$T/home/.gemini/antigravity-cli" "$T/home/Library/Keychains"; do
  BUILD_PROVIDERS="codex agy" AGY_HOME="$bad" tick
  check "AGY_HOME ${bad#$T/} is the host's own: exit 2" '[ "$(cat $T/rc)" = 2 ] && grep -q "is the host.s own" $T/err && [ ! -s $ST/calls ]'
done
# the same check by where the path leads, not by its text (#98 M1): a symlink, a doubled slash, a `..`, a `.`, the
# host's codex profile and a parent of the home folder are all refused before anything is copied, mounted or called
mkdir -p "$T/home/x" "$T/home/.codex"; echo x > "$T/home/.codex/auth.json"
ln -s "$T/home/.gemini" "$T/ln-gemini"; ln -s "$T/home/Library" "$T/ln-library"; ln -s "$T/home" "$T/ln-home"; ln -s "$T/nowhere" "$T/ln-dangling"
for bad in "$T/ln-gemini" "$T/ln-library" "$T/ln-library/Keychains" "$T/ln-home" "$T/home//Library" "$T/home/x/../Library/Keychains" "$T/home/x/../.gemini" "$T/home/." "$T/home/.codex" "$T/ln-home/.gemini/antigravity-cli" "$T" "$T/ln-dangling" "agy-home"; do
  reset quota; : > "$ST/docker"; rm -f "$ST/agy_calls" "$ST/agy_home_ls"
  BUILD_PROVIDERS="codex agy" AGY_HOME="$bad" PROVIDER_NOW=$NOW0 tick
  check "AGY_HOME ${bad#$T/} leads to the host's own or nowhere: exit 2, nothing mounted, agy never run" '[ "$(cat $T/rc)" = 2 ] && grep -q -e "is the host.s own" -e "missing or empty" $T/err && [ ! -s $ST/calls ] && [ ! -s $ST/docker ] && [ ! -e $ST/agy_calls ] && [ ! -e $ST/agy_home_ls ]'
done
check "the refused paths left the host's own untouched" '[ ! -e "$T/home/.gemini/refreshed" ] && [ ! -e "$T/home/Library/refreshed" ] && [ "$(ls -A "$T/home/.gemini")" = antigravity-cli ] && [ "$(ls -A "$T/home/Library")" = Keychains ]'
# a symlink to a good directory is followed once, at the check: the run still gets a throwaway copy of the directory,
# never the link and never the directory itself
ln -s "$AGYH" "$T/ln-good"
reset quota; : > "$ST/docker"; BUILD_PROVIDERS="codex agy" AGY_HOME="$T/ln-good" PROVIDER_NOW=$NOW0 tick
check "AGY_HOME as a symlink to a good directory: agy runs on a copy, and neither the link nor the directory is mounted" '[ "$(cat $T/rc)" = 0 ] && [ "$(agy_runs | count)" = 1 ] && agy_runs | grep -q -- "-v $T/work/wt/[^ /]*\.box/agy-home:/home/codex/\.gemini sha256:feed" && ! grep -q -e "-v $T/ln-good" -e "-v $AGYH[:/]" $ST/docker'
check "AGY_HOME as a symlink to a good directory: what agy wrote is gone and the directory is untouched" 'grep -qx antigravity-cli $ST/agy_home_ls && [ ! -e "$AGYH/refreshed" ] && [ "$(ls -A "$AGYH")" = antigravity-cli ] && [ "$(cat "$AGYH/antigravity-cli/antigravity-oauth-token")" = CONTAINER-LOGIN ] && [ -L "$T/ln-good" ]'
# a tick killed in a side run leaves a copy of the sign-in behind; the next tick removes the old ones only (#98 N1)
reset ok
mkdir -p "$T/work/.agy-side.old/agy-home" "$T/work/.agy-side.new/agy-home"; echo x > "$T/work/.agy-side.old/agy-home/t"; echo x > "$T/work/.agy-side.new/agy-home/t"
touch -t 202001010000 "$T/work/.agy-side.old"
BUILD_PROVIDERS="codex agy" AGY_HOME="$AGYH" tick
check "an old .agy-side directory is swept at the start of a tick, a fresh one is left" '[ ! -e "$T/work/.agy-side.old" ] && [ -e "$T/work/.agy-side.new/agy-home/t" ]'
rm -rf "$T/work/.agy-side.new"
reset ok; : > "$ST/calls"
BUILD_PROVIDERS="codex agy" AGY_HOME="$T/none" tick
check "AGY_HOME missing: exit 2" '[ "$(cat $T/rc)" = 2 ] && grep -q "missing or empty" $T/err'
BUILD_PROVIDERS="codex agy" AGY_HOME="$AGYH" AGY_FLAGS="--mode auto --add-dir /" tick
check "AGY_FLAGS with a path or a refused flag: exit 2" '[ "$(cat $T/rc)" = 2 ] && grep -q "AGY_FLAGS" $T/err'
BUILD_PROVIDERS="codex agy" AGY_HOME="$AGYH" AGY_MIN_LEFT=x tick
check "AGY_MIN_LEFT not a number: exit 2" '[ "$(cat $T/rc)" = 2 ] && grep -q "AGY_MIN_LEFT" $T/err'
reset ok; BUILD_PROVIDERS="codex agy" AGY_HOME="$AGYH" tick --dry-run --container
check "dry-run --container with agy listed: prints agy's docker line too, asks no usage" 'grep -q "^docker run --rm .*agy-home:/home/codex/\.gemini sha256:feed bash -c .* agy --model gemini-helium-medium " $T/out && [ ! -e $ST/agy_calls ]'

# agy's Google sign-in never leaves the host (#98, Gemini S2): out of the PR text by value and by shape, and a diff
# that holds it is stopped by the push guard
AGYL="$T/agy-leak"; mkdir -p "$AGYL/antigravity-cli"; echo 'bare-0123456789abcdefXYZ' > "$AGYL/antigravity-cli/antigravity-oauth-token"
echo '{"client":"x","token_uri":"https://oauth2.googleapis.com/token","refresh_token": "rt-0123456789abcdefXYZ","scope":"https://www.googleapis.com/auth/cloud-platform"}' > "$AGYL/creds.json"
reset quota; echo leakmsg > "$ST/agymode"; BUILD_PROVIDERS="codex agy" AGY_HOME="$AGYL" PROVIDER_NOW=$NOW0 tick
check "agy's sign-in in its last message: the PR text holds neither the values nor a Google token by shape" 'last_comment | head -1 | grep -qx "codex-cli: done" && [ "$(jq -r .body $ST/pr_new_77.json | grep -o "\[redacted\]" | count)" = 3 ] && ! jq -r .body $ST/pr_new_77.json | grep -q -e "rt-0123" -e "bare-0123" -e "ya29"'
for m in leakfile leakjson leakshape leakquoted leakline; do
  reset quota; echo $m > "$ST/agymode"; BUILD_PROVIDERS="codex agy" AGY_HOME="$AGYL" PROVIDER_NOW=$NOW0 tick
  check "agy's sign-in in a built file ($m): bounced by the guard, no push" 'last_comment | grep -q "^Reason: guard: the diff contains agy.s Google sign-in" && ! remote_has feat/001-x && ! grep -rq -e "rt-0123" -e "bare-0123" $ST/comments_5.json'
done
reset quota; echo ok > "$ST/agymode"; echo "see https://www.googleapis.com/auth/cloud-platform" > "$T/scope.txt"
BUILD_PROVIDERS="codex agy" AGY_HOME="$AGYL" PROVIDER_NOW=$NOW0 tick
check "a plain build with that sign-in is not stopped: only token values count, not every long string in AGY_HOME" 'last_comment | head -1 | grep -qx "codex-cli: done" && remote_has feat/001-x'
# the guard for Google's sign-in does not stop a plain Codex build (#98 round 2, S1): `1//` inside base64 (an integrity
# line) is no refresh token, and an address under a key named like a token (token_uri) is no secret
reset lockfile; AGY_HOME="$AGYL" tick
check "AGY_HOME set, agy off, Codex writes an integrity line with 1// in its base64 and the token_uri address: pushed, nothing redacted" 'last_comment | head -1 | grep -qx "codex-cli: done" && remote_has feat/001-x && git --git-dir="$REMOTE/o/r.git" show feat/001-x:hello.txt | grep -q "Zk3b1//0abc" && jq -r .body $ST/pr_new_77.json | grep -q "sha512-Zk3b1//0abcdefghijklmnopqrstuvwxyzABCDEFGH" && ! jq -r .body $ST/pr_new_77.json | grep -qF "[redacted]"'
# the mark follows the work that is kept (#98, Gemini M4): agy stopped on its quota is reset, Codex's build is Codex's
reset ok; echo quota > "$ST/agymode"; BUILD_PROVIDERS="agy codex" AGY_HOME="$AGYH" PROVIDER_NOW=$NOW0 tick
check "agy first and out of quota, Codex builds: no Built-by: agy on the commit or in the PR text" 'last_comment | head -1 | grep -qx "codex-cli: done" && grep -q "^agy " $ST/agy_calls && ! git --git-dir="$REMOTE/o/r.git" log --format=%B feat/001-x | grep -q "^Built-by:" && ! jq -r .body $ST/pr_new_77.json | grep -q "^Built-by:" && ! git --git-dir="$REMOTE/o/r.git" show feat/001-x:agyjunk.txt >/dev/null 2>&1'
rm -f "$T"/work/.provider-*
# a host that lists agy alone needs no Codex sign-in file
reset ok; echo ok > "$ST/agymode"; mv "$T/home/.codex/auth.json" "$T/auth.keep"; BUILD_PROVIDERS="agy" AGY_HOME="$AGYH" PROVIDER_NOW=$NOW0 tick; mv "$T/auth.keep" "$T/home/.codex/auth.json"
check "agy alone, no Codex sign-in file: agy builds" 'last_comment | head -1 | grep -qx "codex-cli: done" && git --git-dir="$REMOTE/o/r.git" log -1 --format=%B feat/001-x | grep -qx "Built-by: agy (gemini-helium-medium)"'
# the sweep takes this run's containers only, by whole name (#98, Gemini M3)
reset quota; touch "$ST/docker_ps"; BUILD_PROVIDERS="codex agy" AGY_HOME="$AGYH" PROVIDER_NOW=$NOW0 tick
check "sweep: of the containers docker lists for a part of the name, only this run's own are removed" 'grep -q "^docker rm -f id1 id3$" $ST/docker && ! grep "^docker rm " $ST/docker | grep -q -e id2 -e id4'
rm -f "$ST/docker_ps"
# the trial: --agy-check says whether the container's own sign-in works, what the usage reads as and whether a prompt answers
reset ok; : > "$ST/calls"; AGY_HOME="$AGYH" tick --agy-check
check "agy-check: three green lines, exit 0, no GitHub call, no token read, agy not in BUILD_PROVIDERS" '[ "$(cat $T/rc)" = 0 ] && grep -q "^1 sign-in: agy is signed in inside the container" $T/out && grep -q "read as 88 per cent left" $T/out && grep -q "^3 prompt: gemini-helium-medium answered with AGY_FLAGS .* status SUCCESS" $T/out && grep -q "all three hold" $T/out && [ ! -s $ST/calls ]'
check "agy-check: each step in its own container with a copy of the sign-in, nothing left behind" '[ "$(grep -c "^docker run .*/\.agy-side\.[^/]*/agy-home:/home/codex/\.gemini sha256:feed " $ST/docker)" = 3 ] && [ "$(grep -c "^docker run .*/\.agy-side\.[^/]*/agy-home:/home/codex/\.gemini sha256:feed env TZ=UTC GEMINI_FORCE_FILE_STORAGE=true AGY_CLI_DISABLE_AUTO_UPDATE=1 agy " $ST/docker)" = 2 ] && [ -z "$(ls -A $T/work | grep -v "^\.provider" || true)" ]'
check "agy-check: the prompt goes the way a build's does: the wrapper, the prompt on stdin, AGY_FLAGS, the model and the limit" 'grep -q "^docker run .* -i -v [^ ]*/\.agy-side\.[^/]*/agy-home:/home/codex/\.gemini sha256:feed bash -c .* env TZ=UTC GEMINI_FORCE_FILE_STORAGE=true AGY_CLI_DISABLE_AUTO_UPDATE=1 agy --model gemini-helium-medium --mode accept-edits --dangerously-skip-permissions --output-format json --print-timeout 20m$" $ST/docker && grep -q -- "--mode accept-edits --dangerously-skip-permissions --output-format json --print-timeout 20m -p Reply with exactly: OK$" $ST/agy_args'
reset ok; echo 1 > "$ST/agy_usage_rc"; AGY_HOME="$AGYH" tick --agy-check; rm -f "$ST/agy_usage_rc"
check "agy-check: agy usage exits non-zero with a readable text: not ready, as a tick would not use it" '[ "$(cat $T/rc)" = 1 ] && grep -q "NOT usable" $T/out && grep -q "NOT ready" $T/out'
reset ok; echo nojson > "$ST/agymode"; AGY_HOME="$AGYH" AGY_FLAGS="--mode plan" tick --agy-check
check "agy-check: other flags are passed on" 'grep -q -- " agy --model gemini-helium-medium --mode plan --output-format json " $ST/docker'
reset ok; echo 1 > "$ST/agy_login"; echo "no numbers here" > "$ST/agy_usage"; AGY_HOME="$AGYH" tick --agy-check
check "agy-check: not signed in and usage unreadable: says so, exit 1" '[ "$(cat $T/rc)" = 1 ] && grep -q "^1 sign-in: NOT signed in" $T/out && grep -q "NOT readable" $T/out && grep -q "NOT ready" $T/out'
tick --agy-check --dry-run
check "--agy-check with --dry-run: usage" '[ "$(cat $T/rc)" = 2 ]'

# the dry run prints the docker lines; bad container settings stop the poller before it touches anything
reset ok; tick --dry-run --container
check "dry-run --container: prints the docker run lines and still names the order, posts nothing" 'grep -q "^docker run --rm .*--user 1000:1000 --cap-drop ALL .* sha256:feed codex exec -m gpt-6.3-astra -s danger-full-access" $T/out && grep -q "bash -c" $T/out && grep -q "Egress: open" $T/out && grep -q "would take build order 1001" $T/err && ! grep -q "^POST" $ST/calls'
tick --container
check "--container without --dry-run: usage" '[ "$(cat $T/rc)" = 2 ]'
echo 'CODEX_CONTAINER_USER=0:0' >> "$CONF"; : > "$ST/calls"; tick
check "container user root: refused, no call" '[ "$(cat $T/rc)" = 2 ] && grep -q "CODEX_CONTAINER_USER" $T/err && [ ! -s $ST/calls ]'
sed -i.bak '/^CODEX_CONTAINER_USER/d' "$CONF"; echo 'CODEX_CONTAINER_LIMITS="--memory 8g --privileged"' >> "$CONF"; tick
check "a docker flag smuggled into the limits: refused" '[ "$(cat $T/rc)" = 2 ] && grep -q "CODEX_CONTAINER_LIMITS" $T/err'
sed -i.bak '/^CODEX_CONTAINER_LIMITS/d' "$CONF"; sed -i.bak 's/^CODEX_IMAGE=.*/CODEX_IMAGE=/' "$CONF"; tick
check "container on without an image: refused" '[ "$(cat $T/rc)" = 2 ] && grep -q "CODEX_IMAGE" $T/err'
box_off
reset ok; : > "$ST/calls"; BUILD_PROVIDERS="codex agy" AGY_HOME="$AGYH" tick
check "agy listed without container mode: exit 2, never run on the host" '[ "$(cat $T/rc)" = 2 ] && grep -q "only in the poller.s container" $T/err && [ ! -s $ST/calls ] && [ ! -e $ST/agy_calls ]'

# the installer's --container: builds, pins the image id, turns the mode on; a second run leaves one line of each
mkdir -p "$T/home/.config/agent-team"; printf 'ENABLED=1\nWORK_DIR=%s/work\nCODEX_CONTAINER=0\nCODEX_IMAGE=\n' "$T" > "$T/home/.config/agent-team/codex-cli.env"
: > "$ST/docker"
(cd "$T" && PATH="$T/bin:$PATH" bash "$SKILL/bin/codex-cli-install" --container > "$T/instc" 2>&1 && PATH="$T/bin:$PATH" bash "$SKILL/bin/codex-cli-install" --container >> "$T/instc" 2>&1); irc=$?
check "installer --container: docker build of assets/codex-cli, then the image id and CODEX_CONTAINER=1 once each in the config" '[ "$irc" = 0 ] && grep -q "^docker build --pull -t agent-team-codex-cli:latest --build-arg CODEX_VERSION=[^ ]* $SKILL/assets/codex-cli$" $ST/docker && [ "$(grep -c "^CODEX_CONTAINER=1$" $T/home/.config/agent-team/codex-cli.env)" = 1 ] && [ "$(grep -c "^CODEX_IMAGE=sha256:[0-9a-f]\{64\}$" $T/home/.config/agent-team/codex-cli.env)" = 1 ] && grep -qx "ENABLED=1" $T/home/.config/agent-team/codex-cli.env'
touch "$ST/docker_nobuild"; (cd "$T" && PATH="$T/bin:$PATH" bash "$SKILL/bin/codex-cli-install" --container > "$T/instc" 2>&1); irc=$?
check "installer --container, build fails: prints the one docker build line to run by hand" '[ "$irc" = 1 ] && grep -q "^  docker build --pull -t agent-team-codex-cli:latest .*assets/codex-cli$" $T/instc'
# the installer's --agy: the image with agy, a sign-in made inside the container into a directory of its own, the trial,
# and BUILD_PROVIDERS left alone; a later plain --container keeps agy in the image
rm -f "$ST/docker_nobuild" "$ST/agy_login" "$ST/agy_usage"; : > "$ST/docker"; ICONF="$T/home/.config/agent-team/codex-cli.env"
printf 'HOST=testmac\nREPOS="o/r"\nALLOW="conwad-lab"\nBUILD_PROVIDERS="codex"\n' >> "$ICONF"
(cd "$T" && unset CODEX_CLI_ENV && PATH="$T/bin:$PATH" bash "$SKILL/bin/codex-cli-install" --agy > "$T/insta" 2>&1); irc=$?
check "installer --agy: image built with agy, AGY_HOME written once as a directory of its own, BUILD_PROVIDERS untouched" '[ "$irc" = 0 ] && grep -q "^docker build --pull -t agent-team-codex-cli:latest --build-arg CODEX_VERSION=[^ ]* --build-arg AGY=1 $SKILL/assets/codex-cli$" $ST/docker && [ "$(grep -c "^AGY_HOME=\"$T/home/.config/agent-team/agy-home\"$" $ICONF)" = 1 ] && [ -d $T/home/.config/agent-team/agy-home ] && grep -qx "BUILD_PROVIDERS=\"codex\"" $ICONF'
check "installer --agy: the sign-in line runs agy login inside the container, with only its own directory mounted and no Keychain (no terminal here: printed)" 'grep -q "^  docker run --rm -it --pull never --user 1000:1000 --cap-drop ALL --security-opt no-new-privileges -v $T/home/.config/agent-team/agy-home:/home/codex/.gemini sha256:[0-9]* env TZ=UTC GEMINI_FORCE_FILE_STORAGE=true AGY_CLI_DISABLE_AUTO_UPDATE=1 agy login --no-browser$" $T/insta && ! grep -q -e "Keychain" -e "find-generic-password" -e "-v $T/home/\.gemini" -e "-v $T/home:" $ST/docker && ! grep "docker run" $T/insta | grep -q -e "Keychain" -e "-v $T/home/\.gemini" -e "-v $T/home:"'
check "installer --agy: an empty sign-in directory fails the trial, and the installer says agy is not ready" 'grep -q "missing or empty" $T/insta && grep -q "agy är inte redo" $T/insta'
echo TOKEN > "$T/home/.config/agent-team/agy-home/t"
(cd "$T" && unset CODEX_CLI_ENV && PATH="$T/bin:$PATH" bash "$SKILL/bin/codex-cli-install" --agy > "$T/insta" 2>&1); irc=$?
check "installer --agy with a sign-in in place: the trial is green and agy is still not switched on" '[ "$irc" = 0 ] && grep -q "all three hold" $T/insta && grep -q "INTE påslagen" $T/insta && grep -qx "BUILD_PROVIDERS=\"codex\"" $ICONF && [ "$(grep -c "^AGY_HOME=" $ICONF)" = 1 ]'
{ cat "$ICONF"; echo 'CODEX_CONTAINER_USER=0:0'; } > "$T/iconf.root"; cp "$ICONF" "$T/iconf.user"; cp "$T/iconf.root" "$ICONF"
(cd "$T" && unset CODEX_CLI_ENV && PATH="$T/bin:$PATH" bash "$SKILL/bin/codex-cli-install" --agy > "$T/insta" 2>&1); irc=$?
check "installer --agy with CODEX_CONTAINER_USER=0:0: refused, agy is not signed in as root" '[ "$irc" = 1 ] && grep -q "aldrig 0" $T/insta && ! grep -q "agy login" $T/insta'
cp "$T/iconf.user" "$ICONF"
# the installer's --reviews: the job is loaded, REVIEW_REPOS is left to the human, --uninstall takes the job away
mkdir -p "$T/rev/bin" "$T/rev/home/.config/agent-team" "$T/rev/work"; ln -s "$SKILL" "$T/rev/work/agent-team"
printf '#!/bin/sh\necho "$*" >> "%s"\n' "$T/rev/launchctl" > "$T/rev/bin/launchctl"; printf '#!/bin/sh\nexit 0\n' > "$T/rev/bin/agy"; printf '#!/bin/sh\necho tok\n' > "$T/rev/bin/security"
printf '#!/bin/sh\necho "$*" >> "%s"; echo "{}"\n' "$T/rev/gh" > "$T/rev/bin/gh"; chmod +x "$T/rev/bin/"*
RCONF="$T/rev/home/.config/agent-team/codex-cli.env"; RPL="$T/rev/home/Library/LaunchAgents/se.agent-team.model-review.plist"
printf 'ENABLED=1\nWORK_DIR="%s"\nREPOS="o/r o/r2"\nALLOW="conwad-lab"\n' "$T/rev/work" > "$RCONF"; cp "$RCONF" "$T/rev/conf.before"
rinst() { (cd "$T" && unset CODEX_CLI_ENV && HOME="$T/rev/home" PATH="$T/rev/bin:$PATH" bash "$SKILL/bin/codex-cli-install" "$1" > "$T/instr" 2>&1); irc=$?; }
rinst --reviews
check "installer --reviews: the job runs model-review-poll every 10 minutes and is loaded" '[ "$irc" = 0 ] && grep -q "<string>se.agent-team.model-review</string>" $RPL && grep -q "<string>$T/rev/work/agent-team/bin/model-review-poll</string>" $RPL && grep -q "<integer>600</integer>" $RPL && ! grep -q "__" $RPL && grep -q "^bootstrap gui/.*se.agent-team.model-review.plist$" $T/rev/launchctl'
check "installer --reviews: Actions read is checked, the config is untouched and the two manual steps are printed" 'grep -q "^api repos/o/r/actions/runs" $T/rev/gh && cmp -s "$RCONF" $T/rev/conf.before && grep -q "off: REVIEW_REPOS is empty" $T/instr && grep -q "GEMINI_REVIEWER" $T/instr && grep -q "REVIEW_REPOS=" $T/instr'
rinst --uninstall
check "installer --uninstall: the reviews job is stopped and its plist removed" '[ "$irc" = 0 ] && [ ! -e $RPL ] && grep -q "^bootout gui/.*se.agent-team.model-review.plist$" $T/rev/launchctl'
check "installer: a re-run keeps REVIEW_REPOS, and the example leaves it off" 'grep -m1 "OLD_BOX=.*grep" "$SKILL/bin/codex-cli-install" | grep -q "|REVIEW_REPOS|" && ! grep -q "^REVIEW_REPOS" "$SKILL/assets/codex-cli/codex-cli.env.example"'
check "installer dry-run: shows the reviews job as a separate step" 'grep -q "<string>se.agent-team.model-review</string>" $T/inst'
# the installer uses the same check, before it makes, chmods or mounts anything (#98 M1)
cp "$ICONF" "$T/iconf.keep"; mkdir -p "$T/home/x"; ln -s "$T/home/Library" "$T/ln-ilib"
for bad in "$T/home/x/../.gemini" "$T/home//Library/agy" "$T/ln-ilib/agy" "$T/home/.codex/agy" "$T/home/." "$T/home/Library/Keychains" "$T"; do
  { grep -v '^AGY_HOME=' "$T/iconf.keep"; printf 'AGY_HOME="%s"\n' "$bad"; } > "$ICONF"; : > "$ST/docker"
  (cd "$T" && unset CODEX_CLI_ENV && PATH="$T/bin:$PATH" bash "$SKILL/bin/codex-cli-install" --agy > "$T/insta" 2>&1); irc=$?
  check "installer --agy with AGY_HOME ${bad#$T/}: refused before anything is built, made or mounted" '[ "$irc" = 1 ] && grep -q "egen mapp" $T/insta && ! grep -q -e "^docker build" -e "^docker run" $ST/docker && [ ! -e "$T/home/Library/agy" ] && [ ! -e "$T/home/.codex/agy" ] && ! grep -q "agy login" $T/insta'
done
mkdir -p "$T/own"; ln -s "$T/own" "$T/ln-own"
{ grep -v '^AGY_HOME=' "$T/iconf.keep"; printf 'AGY_HOME="%s"\n' "$T/ln-own/new/agy"; } > "$ICONF"
(cd "$T" && unset CODEX_CLI_ENV && PATH="$T/bin:$PATH" bash "$SKILL/bin/codex-cli-install" --agy > "$T/insta" 2>&1); irc=$?
TP="$(cd "$T" && pwd -P)"
check "installer --agy with a new AGY_HOME through a symlink: the resolved path is made, written and mounted" '[ -d "$T/own/new/agy" ] && [ "$(grep -c "^AGY_HOME=\"$TP/own/new/agy\"$" $ICONF)" = 1 ] && grep -q -- "-v $TP/own/new/agy:/home/codex/.gemini " $T/insta && ! grep -q -- "-v [^ ]*ln-own" $T/insta'
cp "$T/iconf.keep" "$ICONF"
: > "$ST/docker"; (cd "$T" && unset CODEX_CLI_ENV && PATH="$T/bin:$PATH" bash "$SKILL/bin/codex-cli-install" --container > "$T/instc" 2>&1); irc=$?
check "installer --container after --agy: the image keeps agy, no sign-in is asked for" '[ "$irc" = 0 ] && grep -q "^docker build .* --build-arg AGY=1 " $ST/docker && ! grep -q "agy login" $ST/docker'
printf 'ENABLED=1\nWORK_DIR=%s/work\nCODEX_CONTAINER=0\nCODEX_IMAGE=\n' "$T" > "$ICONF"
(cd "$T" && unset CODEX_CLI_ENV && PATH="$T/bin:$PATH" bash "$SKILL/bin/codex-cli-install" --agy > "$T/insta" 2>&1); irc=$?
check "installer --agy without container mode: refused, nothing built" '[ "$irc" = 1 ] && grep -q "bara i containern" $T/insta && ! grep -q "^AGY_HOME=" $ICONF'
check "the image: agy only on the build argument, installed as the container's user, no sign-in baked in" 'D="$SKILL/assets/codex-cli/Dockerfile"; grep -q "^ARG AGY=0$" $D && sed -n "/^USER codex$/,\$p" $D | grep -q "antigravity.google/cli/install.sh" && ! grep -qi -e "oauth" -e "token=" $D'
check "the image: Node 22, Go, Python 3, git, jq and chromium; no gh, no sudo, not root" 'D="$SKILL/assets/codex-cli/Dockerfile"; grep -q "^FROM node:22" $D && grep -q "go.dev/dl" $D && grep -qw python3 $D && grep -qw jq $D && grep -qw chromium $D && grep -q "^USER codex$" $D && ! grep -v "^#" $D | grep -qwE "gh|sudo"'

# every order that waits says so: a second repo's order too, not only the first one found (the watchdog reads each)
setup3 ok; mkdir -p $T/work; echo 1797803600 > $T/work/.provider-out.codex; PROVIDER_NOW=1797800000 tick
check "all out: each pending order, in both repos, gets one waiting comment and nothing is claimed" '[ "$(cat $T/rc)" = 0 ] && for iss in 5 6 7; do jq -e "[.[] | select(.body | startswith(\"codex-cli: waiting\"))] | length == 1" $ST/comments_$iss.json >/dev/null || exit 1; ! claimed $iss || exit 1; done'
: > "$ST/calls"; PROVIDER_NOW=1797800100 tick
check "all out, a second tick: no new comment on any issue" '[ "$(cat $T/rc)" = 0 ] && ! grep -q "^POST" $ST/calls'
rm -f $T/work/.provider-out.codex
# errexit stays on inside the chain: a git reset that fails after a quota hit stops the run (it is recovered by the next
# tick), it is not skipped on the way to a waiting comment
reset quotalock; PROVIDER_NOW=1797800000 tick
check "a failing reset in the chain stops the poller, no waiting comment" '[ "$(cat $T/rc)" != 0 ] && ! bodies | grep -q "^codex-cli: waiting"'
rm -f "$T"/work/wt/*/.git 2>/dev/null; true


echo
[ "$fail" = 0 ] && echo "all $n passed" || echo "FAILED"
exit "$fail"
