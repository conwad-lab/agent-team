---
id: rulebook-AV
verdict: plan
---

# Plan AV (v0.8.34): the chain engine in the Codex CLI poller

Story: `backlog/story-AV-kedjemotor.md`. Repo conwad-lab/agent-team, base main after AU and AT. Branch `feat/NNN-slug` from the order.

## Estimate
size: M
risk: human-merge on paper (`bin/codex-cli-poll` and `team/CODEX-CLI.md` are Guard paths); merges on agreement since v0.8.33.
files: 7
codex-rounds: 3
builder: codex-cli
codex-model: astra — shell and `gh` logic with a stub test; attack the claim that the chain never lays two orders at once
model: standard

## Approach
A new script `bin/codex-cli-chain`, bash 3.2, called by `bin/codex-cli-poll` at the start of a tick. It lays orders only; the poller still runs them. The next story comes from `bin/status --tsv` run in the poller's own clone (the `planned` rows, as `bin/wait-for coder` sees them), so there is no list to keep. State lives on GitHub and in git, so a second tick or a second host sees the same picture; one `mkdir` lock keeps two ticks of one host apart.

## Upstream check (fltman/agent-team main, 3d523bf, 2026-09-05)
Upstream's loop is the role itself: a long-lived session in its own clone runs `bin/wait-for <role>` (blocks up to 540 s on `bin/status --tsv`, exit 2 = board unreliable, stop), does the work, and calls wait-for again. The fork's `bin/wait-for` is identical. The chain engine is the unattended form of the same loop: the poller tick replaces the blocked session, `bin/status --tsv` is the signal, exit-2 behaviour is mirrored (no order on an unreliable board). Difference kept on purpose: the poller starts a one-shot Codex run per order instead of keeping a model session open all night, so no subscription is held between orders.

## Files
- `bin/codex-cli-chain` (new)
- `bin/codex-cli-poll`
- `assets/codex-cli/codex-cli.env.example`
- `team/CODEX-CLI.md`
- `team/WHY.md`
- `tests/codex-cli-chain.test.sh` (new)
- `tests/codex-cli.test.sh` (only if the poller's call needs a stub)

## Work order
Goal: add `bin/codex-cli-chain` so the poller lays the order for the next planned `builder: codex-cli` story of a repo when none of its stories is in flight, and marks chain PRs ready with one `@codex review`.
May touch:
bin/codex-cli-chain
bin/codex-cli-poll
assets/codex-cli/codex-cli.env.example
team/CODEX-CLI.md
team/WHY.md
tests/codex-cli-chain.test.sh
tests/codex-cli.test.sh
Steps:
1. Read bin/status (statuses and `--tsv` columns), bin/wait-for, bin/codex-cli-poll (config, locks, how it reads orders and posts outcomes), team/CODEX-CLI.md, team/templates/codex.md § CLI work order and tests/codex-cli.test.sh (how gh is stubbed).
2. Write bin/codex-cli-chain per the story's acceptance criteria. For each repo in REPOS (only when CHAIN=1): run bin/status --tsv in the poller's clone of that repo; stop for that repo if status prints the unreliable-board warning, if any story is in-progress, in-review, changes-requested, approved or escalated, or if an open codex-cli issue or open PR exists; else take the lowest id with status planned whose plan's Estimate says `builder: codex-cli`, skipping parked files; read its plan with `gh api` as data; open the issue `<id>: <story title>` with label `codex-cli` and post the order comment (plan's Work order unchanged plus `codex-cli: build`, `Branch: feat/<id>-<slug>`, `PR title:`, `Plan:`, `Model:`). One order per repo per tick. Support `--dry-run`.
3. Stop rule: two bounced or blocked outcomes on a story's issue stop that repo's chain with one stderr line; never retry.
4. In bin/codex-cli-poll call bin/codex-cli-chain at the start of each tick under `mkdir "$WORK_DIR/.chain.lock"`, ignore its failure, and after the poller opens a draft PR for an issue that the chain opened, run `gh pr ready` and post `@codex review` once (and once after each push that changes code).
5. Docs: team/CODEX-CLI.md § Chain with rules [K13] one order per repo per tick and none while a story is in flight, [K14] stop rules, [K15] chain PRs are marked ready and get `@codex review`; the env example names CHAIN; team/WHY.md new ids; leave the version bump to the Coordinator.
6. tests/codex-cli-chain.test.sh with stub gh and a fixture repo and the cases in the story's Tests criterion.
7. Run Proof, then every tests/*.test.sh.
Proof: tests/codex-cli-chain.test.sh — bash tests/codex-cli-chain.test.sh
Must not: write to GitHub from the tests; evaluate text from GitHub in the shell; add dependencies; touch `.github/`, the submodule or any file not listed; lay an order for a repo not in REPOS or when CHAIN is not 1.
