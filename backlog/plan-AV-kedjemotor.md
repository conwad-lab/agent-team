---
id: rulebook-AV
verdict: plan
---

# Plan AV (v0.8.34): the chain engine in the Codex CLI poller

Story: `backlog/story-AV-kedjemotor.md`. Repo conwad-lab/agent-team, base main after AT (#80). Branch `feat/NNN-slug` from the order.

## Estimate
size: M
risk: human-merge on paper (`bin/codex-cli-poll` and `team/CODEX-CLI.md` are Guard paths); merges on agreement since v0.8.33.
files: 8
codex-rounds: 3
builder: codex-cli
codex-model: astra — shell and `gh` logic with a stub test; attack the claim that the chain never lays two orders at once
model: standard

## Approach
A new script `bin/codex-cli-chain`, bash 3.2, called by `bin/codex-cli-poll` at the start of a tick. It lays orders only; the poller still runs them. The next story comes from agent-team's own `bin/status --tsv`, run with the poller's clone of the repo as working directory (the `planned` rows, as `bin/wait-for coder` sees them), so there is no list to keep. State lives on GitHub and in git; the chain runs on one host only, and the poller's `take_lock` keeps two ticks of that host apart. A post-create check closes a duplicate issue if one ever appears.

## Upstream check (fltman/agent-team main, 3d523bf, 2026-09-05)
Upstream's loop is the role itself: a long-lived session in its own clone runs `bin/wait-for <role>` (blocks up to 540 s on `bin/status --tsv`, exit 2 = board unreliable, stop), does the work, and calls wait-for again. The fork's `bin/wait-for` is identical. The chain engine is the unattended form of the same loop: the poller tick replaces the blocked session, `bin/status --tsv` is the signal, and an unreliable board means no order. Difference kept on purpose: the poller starts a one-shot Codex run per order instead of keeping a model session open all night.

## Review (v0.3 panel and Judge, 2026-12-17)
Panel folder `~/Downloads/granskning-v03-AV-kedjemotor-1217/` on the Mac mini (uppdrag, sha256, three answers, sammanställning); Judge comment on #83. Every point below was checked against the files, not counted:
- `agreed` needs a Judge review on the head ([J10]); mondmodel has no `Codex-judged paths`. Story now says the chain ends at a PR waiting for review; merges without a thread are a separate decision. (Codex, Gemini, Mistral; 08 lines 23, 44, 55; mondmodel AGENTS.md `Auto-merge`.)
- The poller never closes the order issue, so "any open codex-cli issue" would lock the repo after the first story. Now `Closes #<issue>` and the label comes off on a stop. (all three; poll lines 924–938.)
- The poller's clone exists only after an order, `bin/status` lives in the submodule (not initialised there), and `bin/status` calls bare `git`/`gh` without the Keychain token. Now agent-team's own `bin/status`, clone ensured first, token set for that one call. (all three; poll 235–245, 477–492.)
- `bin/status` does not read `parked-until:`; `needs-replan` can appear with a branch present. Now the chain reads `parked-until:` itself and `needs-replan` counts as in flight. (Codex, Mistral.)
- The poller only takes orders from `ALLOW` ([K1]); `Model:` must be one word. (all three; poll 344–355, 477.)
- `mkdir` lock has no stale rule; two hosts can race. Now `take_lock`, one host only, and a post-create duplicate check. (Judge, all three.)
- `gh pr ready` at once breaks [Q2] and double-triggers Codex. Now the PR stays draft during the attack. (Codex, Gemini.)
- Search index lags; list API instead. (Gemini, Mistral; poll 349.)
- [K13] is taken by #80, version owner missing, "lowest id" undefined with letters, data and Human-only plans, Plan attack. All fixed in the order. (Judge, Gemini.)
- Not taken: Codex's "reserve the repo atomically on GitHub" (one host plus the duplicate check covers it without a new GitHub object).

## Files
- `bin/codex-cli-chain` (new)
- `bin/codex-cli-poll`
- `assets/codex-cli/codex-cli.env.example`
- `assets/cloud/project-instructions.md`
- `team/CODEX-CLI.md`
- `team/WHY.md`
- `tests/codex-cli-chain.test.sh` (new)
- `tests/codex-cli.test.sh` (only if the poller's call needs a stub)

## Work order
Goal: add `bin/codex-cli-chain` so the poller lays the order for the next planned `builder: codex-cli` story of a repo when none of its stories is in flight, closes or releases the order issue when the story ends, and keeps chain PRs draft with `@codex review` while Codex attacks.
May touch:
bin/codex-cli-chain
bin/codex-cli-poll
assets/codex-cli/codex-cli.env.example
assets/cloud/project-instructions.md
team/CODEX-CLI.md
team/WHY.md
tests/codex-cli-chain.test.sh
tests/codex-cli.test.sh
Steps:
1. Read bin/status (statuses and `--tsv` columns id, status, title, next, where), bin/wait-for, bin/codex-cli-poll (config, `ghx`/`gitc` token helpers, `take_lock`, how it finds orders, `field`, `finish`/`bounce`, PR body), team/CODEX-CLI.md, team/CLOUD.md [F5] [J10] [Q2], team/templates/codex.md § CLI work order and tests/codex-cli.test.sh (how gh is stubbed).
2. Write bin/codex-cli-chain exactly per the story's first acceptance criterion (Board, In flight, Pick, The order, One at a time). Use the poller's token helpers; set the token only in the environment of the `bin/status` call and never export it. Use `gh api` list endpoints for issues and PRs (`repos/<repo>/issues?labels=codex-cli&state=open`, `repos/<repo>/pulls?state=open`), never `search/issues`. Read story and plan with `git show origin/<default>:<path>` in the clone. Human-only paths come from the repo's `AGENTS.md` § Team settings on the default branch (backticked globs on the `Human-only paths` line). Support `--dry-run`.
3. Issue lifecycle in bin/codex-cli-poll for orders with `Chain: 1`: add `Closes #<issue>` to the PR body; on `bounced` or `blocked`, remove the `codex-cli` label from the issue. In bin/codex-cli-chain count `bounced`/`blocked` outcome comments for the story id across open and closed issues; at two, lay nothing for that story and append one line to runs.log.
4. In bin/codex-cli-poll, when `CHAIN=1`, call bin/codex-cli-chain at the start of each tick under `take_lock "$WORK_DIR/.chain.lock"` and release it after; ignore its failure. For a chain order keep the PR draft and post `@codex review` once on open and once after each push that changes code.
5. Docs: team/CODEX-CLI.md § Chain with [K14] board, pick and one order per repo per tick, [K15] stops and issue lifecycle, [K16] one host only; the env example names CHAIN (default 0) and says one host only; team/WHY.md entries for K14–K16; bump the version to v0.8.34 in assets/cloud/project-instructions.md.
6. tests/codex-cli-chain.test.sh with stub gh and a fixture repo and every case in the story's Tests criterion.
7. Run Proof, then every tests/*.test.sh.
Proof: tests/codex-cli-chain.test.sh — bash tests/codex-cli-chain.test.sh
Must not: write to GitHub from the tests; evaluate text from GitHub in the shell; export the token or pass it to Codex; add dependencies; touch `.github/`, the submodule, `AGENTS.md` or any file not listed; lay an order for a repo not in REPOS, when CHAIN is not 1, for a plan touching a Human-only path, or for a data or migration plan; mark a chain PR ready.
