---
id: rulebook-AJ
verdict: plan
---

# Plan AJ (next free patch, v0.8.27 as of 2026-12-05): the host asks the human on GitHub when the cloud Coordinator is out

Story: `backlog/story-AJ-fragor-och-svar-utan-projects.md`. Repo conwad-lab/agent-team, base main 6d095cb. Branch `rulebook/v0.8.27-decisions-on-github` (the number follows whatever #49 and #50 leave free).

## Approach
- **One script, no model, no clone.** `bin/decide` is one tick with three phases: answer, ask, digest. It reads and writes `.team/ORDER.md` through GitHub's contents API (read, new branch ref, one file write, PR), so it needs no clone, no worktree and no `git`. Everything it reads from GitHub goes to `jq` or a file; nothing is evaluated ([A1]).
- **Its own launchd job**, `se.agent-team.decide`, every 15 minutes, installed by `bin/codex-cli-install` beside the poller. It uses the poller's config file and GitHub token and nothing from the Claude loops, so it runs when the API credits are out too.
- **The row is pinned by a hash.** The issue body carries each offered row and, in an HTML comment, the SHA-256 of the row's bytes. An answer moves a row only when exactly one row under **Förslag** on the default branch still has that hash.
- **The answer can do one thing.** A letter moves one row from **Förslag** to **Kö** in a `board:` PR that the judge loop takes (§ Judge 0), or `V` closes the question. The script holds no code path that posts a merge line, labels a PR other than its own board PR, or writes another file.
- **The digest is copied, not written.** The script posts the file the routine already writes when its content changed, to a private repo.

## Estimate
size: M
risk: human-merge
files: 12
codex-rounds: 3
builder: codex-cli — Conny's standing choice 2026-11-23 while Claude's Max is tight; the work order settles every choice. Falls back to `claude` if the host poller does not list agent-team
codex-model: astra — human-merge risk, a new host script that writes to team repos
model: standard — the Claude thread only answers findings

## Baseline
Run 2026-12-05 at 6d095cb.
- `wc -w team/CLOUD.md` = 3 429. `tests/*.test.sh`: 12 files, all pass.
- **The routine's host job is not in the rulebook.** `grep -rn 'routine-daily\|routine-digest' .` finds nothing in `bin/`, `assets/` or `team/`. The project's memory says a launchd job `se.agent-team.routine-daily` was set up by hand on the MacBook 2026-12-01 (05:47, API key) and writes `~/Library/Logs/agent-team/routine-digest.md`. Not checked on the host: the job's script, whether it writes the digest file on a quiet day, and the file's size. The plan therefore does not hook into that job; it reads the digest file only.
- **No agent account.** `assets/team/team.md` and tb-site's `.team/team.md` say `agent-account: none`; the pollers' `ALLOW` is `conwad-lab` alone. The repo variable `AGENT_ACCOUNT` could not be read from the cloud session (Actions paths are blocked there). So every host and cloud comment is posted by the human's own login.
- **GitHub does not notify a user of their own activity.** An issue the host opens as `conwad-lab` gives Conny no push in the app. Until an agent account posts it, the question is found by looking (the app's issue list, filter `label:decision is:open`), not by a notification.
- **agent-team is public** (`gh api repos/conwad-lab/agent-team --jq .private` = false), so it cannot be `DIGEST_REPO`. It has an unused label `routine-digest` and no issue with it.
- Labels `decision` and `decision-wait` exist in no repo yet.
- Open rulebook PRs: #49 (AC, v0.8.25) and #50 (AD, v0.8.26). AJ shares `bin/codex-cli-install`, `assets/codex-cli/codex-cli.env.example`, `team/CODEX-CLI.md` and `team/WHY.md` with #49: AJ is built after #49 merges.

## Files
- `bin/decide`: new
- `assets/codex-cli/se.agent-team.decide.plist`: new, every 900 seconds
- `bin/codex-cli-install`: the config keys when absent, the plist, the labels, the uninstall
- `assets/codex-cli/codex-cli.env.example`: the keys with comments
- `bin/watch`: the stall `decision-waiting`
- `team/DECISIONS.md`: new, [G1]–[G6]
- `team/ROUTINE-ORDERS.md`: rule 6 points to it
- `team/CODEX-CLI.md`: one line under Install
- `team/WHY.md`: [G1]–[G6]
- `AGENTS.md`: **Guard paths** gains `bin/decide` and `team/DECISIONS.md`
- `tests/decide.test.sh`: new; `tests/watch.test.sh`: two cases
- `assets/cloud/project-instructions.md` (version line), `README.md` (one sentence)

## Work order
```
Goal: a host script bin/decide that asks the human which Förslag row to queue through a GitHub issue, moves the chosen row to Kö in a board PR on a one-letter answer, and posts the routine's digest file to a private repo; no model, no clone.
May touch:
bin/decide
assets/codex-cli/se.agent-team.decide.plist
bin/codex-cli-install
assets/codex-cli/codex-cli.env.example
bin/watch
team/DECISIONS.md
team/ROUTINE-ORDERS.md
team/CODEX-CLI.md
team/WHY.md
AGENTS.md
tests/decide.test.sh
tests/watch.test.sh
assets/cloud/project-instructions.md
README.md
Steps:
1. bin/decide (Bash 3.2, `set -euo pipefail`, usage `bin/decide [--dry-run]`). Read the config ${CODEX_CLI_ENV:-~/.config/agent-team/codex-cli.env} the way bin/codex-cli-poll does. Exit 0 unless ENABLED=1 and DECIDE=1. Keys: DECIDE_REPOS (default $REPOS), DECIDE_ALLOW (default $ALLOW), DECIDE_QUIET_DAYS (default 7, whole number), DECIDE_SKIP_RE (default below), DECIDE_KEYCHAIN_ITEM (default $KEYCHAIN_ITEM), DIGEST_REPO (default empty: digest phase off), DIGEST_FILE (default $HOME/Library/Logs/agent-team/routine-digest.md), HOST, HUMAN, WORK_DIR. Token from `security find-generic-password -s "$DECIDE_KEYCHAIN_ITEM" -w`; none: log and exit 2. Copy from bin/claude-api-poll, unchanged in behaviour: the mkdir lock ($WORK_DIR/.decide.lock, stale after 600 s), ghx, redact, post, comments, log, mtime. Signature line: `— Coordinator (decide, $HOST) on behalf of $HUMAN`. With --dry-run nothing is posted or written; each would-be action is logged.
2. Default DECIDE_SKIP_RE (extended regex, case ignored): `rulebook|regelbok|retro:|minne:|migration|migrering|data change|dataändring|human-only|AGENTS\.md|REVIEW\.md|\.team/|\.github/`. A row is never offered when it matches DECIDE_SKIP_RE, or holds a literal path prefix from the repo's AGENTS.md line beginning `- **Human-only paths:**` (each backticked token on that line, cut at its first `*`; a prefix shorter than 3 characters is ignored; AGENTS.md read through the contents API, a missing line means no prefixes).
3. Reading ORDER.md: GET repos/R/contents/.team/ORDER.md on the default branch; write the `content` field to a file and decode it with `base64 --decode` from that file to a second file (no pipe into base64); keep the blob `sha`. A row is a line that begins with `- ` together with the lines directly after it that begin with a space or a tab. The section **Kö** is the lines after the line `## Kö` up to the next line beginning `## `; **Förslag** likewise after `## Förslag`. A missing file or section: log, skip the repo.
4. Ask phase, per repo in DECIDE_REPOS, in order. Skip the repo when any holds: Kö has a row beginning `- [ ] `; an issue labelled `decision` is open; a pull request whose title begins `board:` is open; an issue labelled both `decision` and `decision-wait` was closed less than DECIDE_QUIET_DAYS days ago; Förslag has no row that may be offered. Else open one issue titled `Beslut: nästa rad i <repo name without owner>?`, label `decision`. Body, in this order: one line `Svara med en bokstav som första rad i en kommentar.`; then for the first three rows that may be offered, top down, a paragraph `A: <row text as it stands, first line without its leading "- " or "- [ ] ", continuation lines unchanged>` (then `B:`, `C:`); then `V: vänta (frågan ställs igen om <DECIDE_QUIET_DAYS> dagar)`; then `Inget svar: inget händer, frågan står kvar.`; then one HTML comment per offered row, `<!-- decide A <sha256 hex of the row's exact bytes, every line of the row with its newline> -->`; then the signature. sha256 with `shasum -a 256`, falling back to `sha256sum`. At most one issue is opened per repo per tick.
5. Answer phase, before the ask phase, per repo: for each open issue labelled `decision` whose title begins `Beslut: ` and whose body holds at least one `<!-- decide ` line. Take the comments created after the issue; the answer is the newest comment whose author login, lowercased, is in DECIDE_ALLOW lowercased, and whose first line, with trailing spaces and a trailing carriage return removed, is exactly one character among the letters the body's `<!-- decide X` lines offer or `V`, case ignored. Comments whose first line is anything else are skipped, never an error. No answer: next issue.
6. Answer `V`: add the label `decision-wait`, comment `Väntar` with the signature, close the issue.
7. Answer A, B or C: if a pull request titled `board:` is open in the repo, log and leave the issue for a later tick. Read ORDER.md as in step 3. Find the rows under Förslag whose sha256 equals the hash the body gives for that letter. Not exactly one: comment `Raden står inte längre under Förslag som den citerades; inget ändrat.` with the signature, close the issue, change nothing. Exactly one: build the new file: that row removed from Förslag; the same row appended after the last non-blank line of the Kö section (if Kö has no rows, after the line `## Kö` and one blank line, followed by one blank line), with its first line's leading `- ` replaced by `- [ ] ` unless it already begins `- [ ] `, every other byte of the row unchanged. Verify before writing: the new file differs from the old only by those removed and added lines (compare with `diff`; any other difference: log, change nothing, leave the issue). Create the ref `refs/heads/board/<UTC date>-decide-<issue number>` at the default branch's head sha (a ref that already exists: log, leave the issue); PUT the file to that branch with the blob sha from the read and the message `board: Kö från Förslag (beslut #<issue number>)`; open a PR to the default branch with that title and a body of one line `Flyttar en rad från Förslag till Kö på svar i #<issue number>.` plus the signature; add the label `judge-claude` to the PR; post the comment `judge-claude: review` plus the signature on the PR; comment the PR's link on the issue with the signature; close the issue. If any call after the ref was created fails: log it with the repo and issue, leave the issue open, and do not retry in this tick (the next tick finds the ref and stops there: the Coordinator or the human removes the branch).
8. Digest phase, last. Off when DIGEST_REPO is empty or DIGEST_FILE is missing or empty. If `repos/$DIGEST_REPO` does not report `"private": true`: log `DIGEST_REPO is not private: digest not posted` and skip the phase with exit status 2 at the end of the tick (the other phases still ran). Compute the sha256 of DIGEST_FILE; equal to the content of $WORK_DIR/.digest-posted: nothing. Else find the open issue titled exactly `Digest` labelled `routine-digest` in DIGEST_REPO, creating it (body: one line saying the host posts the day's digest here, plus the signature) when none is open; post the file's text passed through redact, cut to the first 60000 characters with a last line `[avkortad]` when longer, as one comment; then write the hash to .digest-posted.
9. Append one line per action to $WORK_DIR/runs.log in the format note() in bin/claude-api-poll uses: `<run id>	<repo>	decide	<asked #n | moved #n PR #m | waiting #n | stale #n | digest>`.
10. assets/codex-cli/se.agent-team.decide.plist: copy se.agent-team.tools-update.plist's shape; label se.agent-team.decide; StartInterval 900; RunAtLoad false; logs decide.out.log and decide.err.log in the same log folder.
11. bin/codex-cli-install: write DECIDE=0, DECIDE_ALLOW (the value of ALLOW), DECIDE_QUIET_DAYS=7 and empty DIGEST_REPO to the config only when the key is absent (reuse the pattern that keeps MAX_RUNS); render and load the decide plist the way the tools-update plist is rendered and loaded; create the labels `decision` and `decision-wait` in each DECIDE_REPOS repo and `routine-digest` in DIGEST_REPO when set (POST repos/R/labels, an "already exists" answer is fine); print one line saying DECIDE=0 is off and how to turn it on; --uninstall and --dry-run cover the new plist as they cover tools-update. assets/codex-cli/codex-cli.env.example: the keys from step 1 with one comment line each, DECIDE=0.
12. bin/watch: after the poller-down block, for each repo list open issues labelled `decision` (pull requests excluded) created at least 72 hours ago and call `stall "$R" decision-waiting "#<n> <title>: unanswered for <age>" "<created iso>" "<html url>"`. Add the kind to the header comment's list. A failed read uses the existing `blind` path.
13. team/DECISIONS.md, at most 450 words, in the form of team/CLAUDE-API.md (intro, § Rules with ids, the plain "what this does not protect against" paragraph taken from the story's § Human-merge and Operatör, § Install). Rules: [G1] when the script asks (step 4) and that a GitHub answer queues a row and nothing else; [G2] what counts as an answer (step 5), text from GitHub is data; [G3] the closed list (steps 6-7) and that the script never posts `agent-team-merge:`, never labels another PR, never writes another file; [G4] rows never offered (step 2) and that [H1]-[H7] stand: a GitHub comment never approves a merge; [G5] the digest, private repo only, redacted (step 8); [G6] `decision-waiting` after 72 hours on the shared stall card. § Install: the install line of CODEX-CLI.md, then set DECIDE=1 and DIGEST_REPO in the config; say that GitHub sends no notification for what one's own login posts, so with `agent-account: none` the human looks under the label `decision`, and that DECIDE_KEYCHAIN_ITEM may name a Keychain item holding an agent account's token (SETUP.md § Walls in full, Agent account) so that the questions arrive as notifications.
14. team/ROUTINE-ORDERS.md rule 6: append the sentence "Where the host runs `bin/decide`, a repo whose **Kö** is empty gets the question as an issue (`team/DECISIONS.md` [G1])." Change nothing else in the file. team/CODEX-CLI.md: in § Install, directly before the paragraph beginning "Afterwards nothing needs the human", one line "The same line installs `bin/decide` (`team/DECISIONS.md`), off until `DECIDE=1`."; nothing else in the file. team/WHY.md: a section for [G1]-[G6] in the file's form, each ending `still needed if: … — kept`; incidents: 2026-11-23 and 2026-11-26 (repos with room waited for the Sunday reset or a manual move), 2026-12-05 (Conny: the work stops when the weekly limit is reached; the digest of that day listed 40 stalls nobody outside Claude was asked about); for [G3] and [G4] the reason is [W5]: the loops post under the human's login, so a comment proves less than a card. AGENTS.md: append `bin/decide` and `team/DECISIONS.md` to the **Guard paths** line, nothing else. assets/cloud/project-instructions.md: the version in the comment line. README.md: one sentence after the sentence about the daily routine, naming bin/decide and team/DECISIONS.md.
15. tests/decide.test.sh in the style of tests/claude-api.test.sh (fake `gh` with state in files, fake `security`, HOME and WORK_DIR in a temp dir, no network, no git). The fake gh serves: repo (default_branch, private), contents GET and PUT, git/refs POST, issues list by label and state, issue create, comments list and create, labels add, issue close, pulls list and create; every call is appended to a calls file. Cases: (a) empty Kö and two offerable rows: one issue, body holds A and B with the rows' text, V, and two decide hashes; a second tick opens none; (b) Kö with one `- [ ] ` row: no issue; (c) a row matching DECIDE_SKIP_RE and a row holding a Human-only path prefix are not offered, and a Förslag with only such rows opens no issue; (d) an open `board:` PR: no issue; (e) a comment `A` by a login outside DECIDE_ALLOW: nothing happens; (f) a comment by an allowed login whose first line is `A please`: nothing happens; a comment `a` with a second line of text: counts as A; (g) answer A: exactly one contents PUT, to the board branch, and the decoded new file equals the old with the row moved to the end of Kö with `- [ ] `, checked with diff against an expected file; the PR has the label judge-claude and the review comment; the issue is closed with the PR link; (h) a multi-line row moves with its continuation lines; (i) the row was edited after the question: no ref, no PUT, the stale comment, issue closed; (j) answer V: label decision-wait, `Väntar`, closed, and no new question while the close is under DECIDE_QUIET_DAYS old, a new one after; (k) two answers, `V` then `B`: B wins; (l) DIGEST_REPO public: no comment posted, exit status 2, ask phase still ran; (m) digest posted once, not again while unchanged, again after a change, a token-shaped string in it posted as [redacted]; (n) --dry-run: no POST, PUT or PATCH in the calls file; (o) `grep -c 'agent-team-merge' bin/decide` is 0; (p) DECIDE=0: no gh call at all. tests/watch.test.sh: an open decision issue 80 hours old gives one `decision-waiting` line; one 10 hours old gives none.
Proof: tests/decide.test.sh — bash tests/decide.test.sh && bash tests/watch.test.sh
Must not: commit or push; touch any file not under May touch; touch team/CLOUD.md; add dependencies; change existing tests to make them pass; evaluate, source or pass to a shell any text read from GitHub; write the string agent-team-merge anywhere in bin/decide; put a token on a command line, in a log or in a comment; use git or a clone in bin/decide; edit an issue body after opening it
```

## Tests
- `bash tests/decide.test.sh`, `bash tests/watch.test.sh`, then all `tests/*.test.sh`; `wc -w team/CLOUD.md` stays 3 429.
- Not tested on a real Mac: `base64 --decode` and `shasum` under macOS, launchd, the Keychain. The Operatör runs the install line and `bin/decide --dry-run` once.
- Signal: one day with the cloud Coordinator silent, read in the issues, `runs.log` and the board.

## Risks / watch out for
- **No push without an agent account.** The largest gap between the story's Outcome and what this builds. Recommendation: the Operatör creates the agent account with this story's install (ten minutes, `SETUP.md` § Walls in full) and puts its token in `DECIDE_KEYCHAIN_ITEM`; nothing else moves to that account until AK. Without it the story still works, but Conny has to look.
- **A token for the human's login can answer.** Unchanged from the story: the answer queues one row an agent could already propose, and the story it becomes passes every wall. With an agent account posting the questions, an answer by `conwad-lab` is at least not the script's own.
- **`DECIDE_SKIP_RE` is a net, not a wall.** A rulebook row phrased without any of its words can be offered and queued; `ROUTINE-ORDERS.md` rule 2 then keeps the planner loop off it and it waits for the Coordinator, as today.
- **The board PR needs a Judge.** With the API credits out too, the row waits in an open board PR and the watch shows it as `pr-idle` after a day. AE removes this.
- **The empty-queue trigger asks ahead of room.** A repo with a story in flight and an empty queue is asked; the chosen row then waits in **Kö**. Intended: the queue should not run dry. A repo that should stay idle is left out of `DECIDE_REPOS`.
- **Digest on a quiet day.** If the hand-made routine job rewrites the file with a new date on a quiet day, the script posts it. Checked by the Operatör after the first week; the fix is in the routine job, which is outside the rulebook until a later story takes it in.
- **A half-made board branch** (step 7's failure path) stops that question until someone deletes the branch. Chosen over a retry that could open two PRs.
- **Guard paths and AGENTS.md change**: the PR gets a merge card that names it, whatever class the merge workflow gives it.

## Operatör (after merge)
1. Run the install line of `CODEX-CLI.md` once.
2. In `~/.config/agent-team/codex-cli.env`: `DECIDE=1`, and `DIGEST_REPO=` a private repo the poller's token reaches.
3. Recommended: create the agent account, invite it with Write to the team repos, store its token in a Keychain item and name the item in `DECIDE_KEYCHAIN_ITEM`.
4. On the phone: in GitHub's app, save the filter `is:issue is:open label:decision`.

## Out of scope
See the story: AE, AK, AL, AM (proposals, none planned here), voice, more than one host. Also: taking the hand-made routine job into the rulebook (a row for **Förslag**: `Rutinjobbet på värd-Macen in i regelboken: skript, plist och installationsrad`).

## Suggestions for PO
- Build after #49 (shared files). If the Operatör does not want an agent account now, say so on the merge card: the story then delivers pull, not push.

## Plan attack
Rulebook story: Codex attacks the story and the plan on the PR that adds them (`@codex review`). The Coordinator answers each M and S here.
