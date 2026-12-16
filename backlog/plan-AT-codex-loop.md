---
id: rulebook-AT
verdict: plan
---

# Plan AT (v0.8.33): the Codex loop on the mini

Story: `backlog/story-AT-codex-loop.md`. Repo conwad-lab/agent-team, base main after AR (v0.8.31) and AS if merged. Branch `rulebook/v0.8.33-codex-loop`. `parked-until: AR`.

## Estimate
size: L
risk: human-merge (new Guard path script that runs code Codex wrote and holds the agent token on the host; a card names the PR and Conny reads the host/container split)
files: 10
codex-rounds: 3
builder: codex-cli — Astra builds first; Claude only after two failed attempts, reason on the issue
codex-model: astra — security boundary, long script
model: light

## Approach
1. **Reuse, do not fork.** `bin/codex-loop` sources the helper functions that AR put in `bin/codex-cli-poll` (container run, gate, guard, push, outcome comment). Move them to `bin/lib/codex-run.sh` in the same PR and have both scripts source it; the poller's tests must stay green unchanged.
2. **Loop.** Per repo: clone, `bin/wait-for coder 3300 120` (exit 1 loops, exit 2 posts one poller-down-style line), pick the first `planned` story with `builder: codex-loop`, claim by pushing `feat/NNN-slug`, run the container (prompt: coder role text, cloud mode, no push, no credentials), then the host gates and push as the story says.
3. **Rounds.** `changes-requested` on the branch re-enters the loop on the same clone; a counter in `$WORK_DIR/loop/<repo>/.rounds/NNN` caps it at two.
4. **Pilot switch.** `CODEX_LOOP_HOST=1` honoured only when `CODEX_LOOP_REPOS` is exactly `conwad-lab/mondmodel` and `CODEX_LOOP_HOST_UNTIL` is in the future.
5. **Install.** `bin/codex-loop-install` writes the config next to `codex-cli.env`, loads the launchd job, runs one dry tick.
6. **Docs.** `team/CODEX-CLI.md` § Loop, [T2]/[B4] one sentence each in `team/CLOUD.md` (net words ≤ main, detail to CODEX-CLI.md), `team/WHY.md`, version.

## Files
- `bin/codex-loop`
- `bin/codex-loop-install`
- `bin/lib/codex-run.sh`
- `bin/codex-cli-poll`
- `tests/codex-loop.test.sh`
- `tests/codex-cli.test.sh`
- `team/CODEX-CLI.md`
- `team/CLOUD.md`
- `team/WHY.md`
- `AGENTS.md` (Guard paths: add `bin/codex-loop` `bin/codex-loop-install` `bin/lib/codex-run.sh`; tightening, merges as such)

## Tests
- Story's cases fail before and pass after; `tests/codex-cli.test.sh` unchanged and green after the move; all `tests/*.test.sh` pass; `wc -w team/CLOUD.md` ≤ main; `bin/reading` rc 0.
- Not provable in the cloud: a real container loop. The Operatör row on the mini stands for it; the PR says so.

## Plan attack
Rulebook story: Codex attacks plan and diff on the PR. Expected points: Codex's commits in a clone with a full `.git` can plant hooks or change `.git/config` that the host later runs (answer: the host runs git with `-c core.hooksPath=/dev/null`, `safe.directory` off, and takes only the branch objects through a fresh fetch into a clean clone); the host re-gate must run on an export of the pushed commit, not the working tree; `CODEX_LOOP_HOST=1` widening beyond mondmodel.

## Work order
(Written when AS has merged and AR (#66) is merged and its Operatör row is done. Until then this story is parked and no order is posted.)
Proof: tests/codex-loop.test.sh — bash tests/codex-loop.test.sh
Test before commit: all `tests/*.test.sh`, `bin/reading`, and `wc -w team/CLOUD.md` no higher than on main.
