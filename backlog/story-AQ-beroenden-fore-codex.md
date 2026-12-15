---
id: rulebook-AQ
title: "Rulebook story. v0.8.30: the poller installs dependencies before Codex starts, so Codex can run the tests offline, and a bounced run keeps its branch"
repo: conwad-lab/agent-team (main)
---

Rulebook story.

Lives in `backlog/` of agent-team. Patch version v0.8.30, base main @ 66a826b (v0.8.29). Asked for by Conny 2026-12-15 (thread "Utred varför Astra kör utan nät"), on the investigation's result: Codex builds blind because its sandbox has no network and no installed dependencies.

## Outcome
Astra writes code, runs the repo's tests in its own offline sandbox against already installed dependencies, and fixes red before it finishes. A run that still bounces after Codex wrote code leaves the branch on GitHub with the reason, instead of throwing the work away.

## Why
- [K5]/[K10] (story AO) keep Codex offline and forbid it to run `npm ci`, the tests or **Test before commit**. Result 2026-12-15: three bounces in an afternoon (mondmodel 133: 42 minutes of work discarded; "test red" after Astra guessed; a Proof that rewrote tracked files). Each bounce costs a whole run, and the first sight of a red test is after the run.
- Upstream (fltman/agent-team `bin/reviewer`) runs Codex with network and lets it run the tests; the Coder there also runs tests before every commit. We keep the offline sandbox, but give it what it was missing: installed dependencies.
- Installing is safe to do outside the sandbox: it runs the lockfile of the default branch, before any Codex code exists, with no token in the environment: the same trust as **Test before commit** on main.

## Signal
Baseline 2026-12-15: an order in an npm repo whose first red test appears only in the poller's Test before commit gives `bounced: test red`; no branch on GitHub. After merge: Codex's last message says which tests it ran, and a run that still bounces at Test before commit, Proof or the size guard has `Branch: <branch> pushed` in the outcome comment.

## Acceptance criteria
- [ ] After the worktree exists and before Codex starts, the poller runs the repo's install command outside the sandbox without the token (`$NO_GH_TOKENS`, the same `gate` helper, same time limit): the line `**Install:**` in `AGENTS.md` § Team settings on the default branch (never from Codex's diff), else `npm ci` when `package-lock.json` exists, else nothing (Go and Python repos need none). Install red or timed out: `bounced: install failed`, no Codex run.
- [ ] The Codex prompt changes from "do not run the tests" to: dependencies are installed, there is no network, run the repo's tests and **Test before commit** commands you can run offline and fix what is red before you finish; a test that needs network is no Hinder item. `npm ci`, `npm install` and anything that fetches stay forbidden. Order template `templates/codex.md` footer follows.
- [ ] The poller's own **Test before commit** and Proof still run afterwards and still decide (Codex's own run is a convenience, not a gate). [K10]'s network-only Hinder rule stays.
- [ ] Bounce after a commit: when a bounce happens after the poller committed Codex's work (test red, proof red, test or proof changed tracked files, time limit during a gate, "no PR opened"), and the push guard (token scan, wall files) is clean, the poller pushes `HEAD:refs/heads/$BRANCH` (never force) and the outcome comment says `Branch: $BRANCH pushed, head <sha>` next to the reason only when the push succeeded; a failed push keeps the work as a patch under `$WORK_DIR/kept/` and says where. A guard failure, a removed label or a failed claim never pushes. Time limit or stall during Codex itself: pushes only what is committed (nothing is).
- [ ] Tests in `tests/codex-cli.test.sh`: install step runs before Codex (order of calls), `**Install:**` overrides `npm ci`, no lockfile and no line gives no install, install red gives `bounced: install failed` and no Codex call, test-red bounce pushes the branch, guard bounce does not push, prompt text no longer forbids tests. All `tests/*.test.sh` pass.
- [ ] `team/CODEX-CLI.md` [K3]/[K5]/[K10] text and `team/WHY.md` ([K10] amended, one new id for the kept branch) updated; version line v0.8.30; `team/CLOUD.md` not longer than on main ([C1]).

## Out of scope
- Opening the network in Codex's sandbox (story AR moves Codex into a container instead).
- Installing for non-npm toolchains beyond the `**Install:**` line (Go modules and Python wheels are fetched by the repo's own test command, which then needs network: stays a poller gate).
- Opening a PR from a bounced branch (the Coordinator or Builder does that when it reads the outcome).

## Log
- 2026-12-15: written by the thread "Utred varför Astra kör utan nät" on the Coordinator's note after Conny's ja.
