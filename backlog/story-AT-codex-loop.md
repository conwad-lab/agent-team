---
id: rulebook-AT
title: "Rulebook story. v0.8.33: a red gate sends Codex back into the same run to fix it (fix rounds), pilot in mondmodel"
repo: conwad-lab/agent-team (main)
---

Rulebook story.

Lives in `backlog/` of agent-team. Patch version v0.8.33, base main after AS (v0.8.32). Unparked 2026-12-16: AR is merged (aebcebf) and its Operatör row is done (container mode on the mini). Asked for by Conny 2026-12-16 on the card in the thread "Gör Codex till teamets utvecklare" (answer: a Codex loop on the mini, pilot mondmodel). Evidence: memory note `codex-som-utvecklare-2026-12-16`.

## Outcome
In mondmodel, a Codex CLI order whose Test before commit or Proof goes red does not end `bounced: test red`. The poller hands Codex the failure output in the same run, in the same container tree, and Codex fixes it, up to a set number of rounds; the PR opens when the gates are green. Claude plans, attacks the plan and judges; it builds only on a stated reason.

## Why
- Measured 2026-12-16 (36 `codex-cli:` runs since 12-01 in mondmodel and relationsmodellen-site): 2 PRs. About 22 of the 34 that did not reach one were pipe and order-format failures; test red was 8 of them (some from Node 26 on the mini). By hand, with full access, the same Codex made 38+ commits.
- AQ (install first) and AR (container, network on) removed the two biggest causes. What is left is the shape of the run: Codex gets one turn, the gates run after it, and a red gate ends the run. The loop is that missing step: red gate, back to Codex with the output, gate again.
- Design change from the first draft of this story (a new `bin/codex-loop` daemon with its own launchd job and a shared library): after AR the poller already owns everything the loop needs (claim, container, install, gates, guard, push, PR, comments, time limit, stall watch, locks). A second daemon would copy 900 lines of the most security-sensitive script. Fix rounds inside the poller add one loop and no new place that holds the token.

## Signal
Baseline: 2 of 36 runs reached a PR (6 %), 8 of 36 ended `test red`. After a pilot week in mondmodel (`CODEX_FIX_REPOS`): at least 60 % of its codex-cli build orders reach an open PR whose commits are all Codex CLI's (the Coordinator counts commit authors on each PR in the week's Log line), and the outcome comments show `Fix rounds: n` where a round ran.

## Acceptance criteria
- [ ] Config `CODEX_FIX_REPOS` (space-separated `owner/repo`, default empty = off) and `CODEX_FIX_ROUNDS` (default 3, 1 to 5) in `codex-cli.env` and `assets/codex-cli/codex-cli.env.example`. Fix rounds run only when the order's repo is listed and `CODEX_CONTAINER=1`; everywhere else every path is unchanged, byte for byte in the outcome comments.
- [ ] A fix round starts when Test before commit or the Proof is red, or green but changed tracked files, and fewer than `CODEX_FIX_ROUNDS` rounds ran and at least a fifth of the run's time limit is left. Not for a guard failure, a stall or time limit, a missing Hinder line, a Codex exit code, an unreadable Proof line or a Proof file missing from the diff: those bounce as today.
- [ ] A round runs Codex again in its own container on the same `$RUN_DIR/tree` (same image, mounts, limits, network and the same install-first start as the first run), with the original order and a short prompt: the gate that was red, the last 60 lines of its output (token shapes redacted, handed over as data), "fix what is red inside May touch, do not commit or push, end with the Hinder line". Each round's container has its own name under the run's prefix so `box_sweep` and the time limit stop it too.
- [ ] After a round the host does exactly what it did after the first run: refuses a `.git` entry in the tree, stages from the tree into the worktree's index, refuses a nested repository, commits (message names the round), resets the worktree to the commit, and runs the gates again on a fresh export of that commit. The push guard runs once, after the last round, on the whole diff against the default branch, as today. A `Hinder:` item in a fix round's last message that is not network-only ends the run `bounced: fix round <n> blocked: <the Hinder line>`, work kept as in K11.
- [ ] Still red after the last round: `bounced: test red after <n> fix rounds` (or `proof red after …`), work kept as in K11 (pushed when the guard is clean, else a patch).
- [ ] The outcome comment gets one line `Fix rounds: <n>` when `n > 0`; a fix round's start is one line in the poller's log.
- [ ] Tests in `tests/codex-cli.test.sh` with the fake `docker` and fake Codex: red then green after one round gives `done`, two commits, `Fix rounds: 1`; red through all rounds bounces with the kept work; a repo not in `CODEX_FIX_REPOS`, `CODEX_CONTAINER=0` and `CODEX_FIX_ROUNDS=0` keep today's `bounced: test red`; the round's docker arguments hold no token, no home mount and no extra mount; the prompt holds the log tail and not the token; a stalled or timed-out round bounces; a guard failure after the last round never pushes. All `tests/*.test.sh` pass.
- [ ] `team/CODEX-CLI.md` new § Fix rounds (what triggers one, what never does, what the host checks, where it is switched on); `team/WHY.md` one new id; version v0.8.33; `team/CLOUD.md` unchanged.
- [ ] Operator row after merge (Conny, on the mini): add `CODEX_FIX_REPOS="conwad-lab/mondmodel"` to `codex-cli.env` (the pilot week starts then; the Coordinator writes the end date in the Log), then one real mondmodel order. No installer change: the next tick reads the file.

## Out of scope
- A second daemon, the fork's `bin/coder` and `bin/wait-for`, and a shared `bin/lib`: dropped, see Why.
- Danger-full-access on the host (the earlier fallback): the container works, so there is none.
- Other repos than mondmodel until the pilot week's Signal is read.
- `codex exec resume` across rounds (a fresh session per round keeps each container simple).
- Fix rounds for `blocked` runs and for `codex-cli: fix` orders (build orders first).

## Log
- 2026-12-16: first written (new `bin/codex-loop`, shared library) by the thread "Flytta domar- och byggarbete till Codex" on the Coordinator's note after Conny's card.
- 2026-12-16 (late): rewritten as fix rounds inside the poller, the work order written, after reading `bin/codex-cli-poll` on main with AR in it. Deviation for the Coordinator: Conny's card said "Codex-loop på minin, pilot mondmodel"; this keeps that outcome and pilot with a smaller change.
