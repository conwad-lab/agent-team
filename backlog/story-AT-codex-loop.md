---
id: rulebook-AT
title: "Rulebook story. v0.8.33: Codex is the Coder on the mini, iterating in its own clone until Test before commit is green (pilot: mondmodel)"
repo: conwad-lab/agent-team (main)
---

Rulebook story.

Lives in `backlog/` of agent-team. Patch version v0.8.33, `parked-until: AR merged and its Operatör row done` (the loop runs in AR's container; AS is independent). Asked for by Conny 2026-12-16 on the card in the thread "Gör Codex till teamets utvecklare" (answer: Codex loop on the mini, pilot mondmodel). Evidence: memory note `codex-som-utvecklare-2026-12-16`.

## Outcome
In mondmodel, a story whose plan says `builder: codex-loop` is taken by Codex on the mini, which works in its own clone, runs the repo's tests itself, fixes red and keeps going until **Test before commit** is green, and a PR is open with Codex's commits. Claude plans, attacks the plan, and judges; it builds only on a stated reason.

## Why
- Measured 2026-12-16 (36 `codex-cli:` runs since 12-01 in mondmodel and relationsmodellen-site): 2 PRs. Of the 34 that did not reach one, about 22 were pipe and order-format failures (no network or dependencies, a Proof line, files the run changed, a May touch list too narrow), not Codex's ability. The same Codex given full access by hand (#1069, #1072, #1073) made 38+ commits.
- The one-shot order (read, write, stop, gates decide) cannot recover from its own red test. Upstream (fltman/agent-team) runs the Coder as a loop in its own clone with `bin/wait-for`, and our fork's `bin/coder` already does.
- AQ (install before Codex) and AR (container, network on, no secrets inside) remove the two biggest causes; this story gives Codex the loop.

## Signal
Baseline: 2 of 36 runs reached a PR (6 %). After a pilot week in mondmodel: at least 60 % of the stories with `builder: codex-loop` reach an open PR with no Claude commit on the branch (counted by `bin/watch --estimates` from the commit trailer), and no secret is readable from inside the container.

## Acceptance criteria
- [ ] `bin/codex-loop` (new, Guard path) on the mini, launchd job `se.agent-team.codex-loop`, one repo per config line (`CODEX_LOOP_REPOS`, pilot: `conwad-lab/mondmodel` only). It keeps its own clone per repo under `$WORK_DIR/loop/<repo>` and uses the fork's `bin/wait-for coder` to learn there is a planned story with `builder: codex-loop` in its plan's Estimate. Roles other than Coder stay as today.
- [ ] The Codex run happens in AR's container (`CODEX_IMAGE`, no token, no Keychain, network on, full access inside) against the clone mounted at `/work` with its `.git`, so Codex commits itself. It iterates: tests, fix, tests, until the repo's **Test before commit** is green, with a time limit and a stall watch as in AR; the prompt is the coder role's "Fresh work" and "Finish the work" text for cloud mode plus one line: no push, no credentials.
- [ ] Host side, never in the container: the wrapper re-runs **Test before commit** in a fresh container export (as AR's gates), runs the push guard (token scan, wall files, size), pushes `feat/NNN-slug` without force, opens the PR as a draft with the plan's attribution, and posts the outcome comment (`done` or `bounced: <reason>` with `Branch: … pushed` when work exists, as AQ). Opening the PR is the wrapper's act with the agent token, on Codex's final message; Codex itself holds no token.
- [ ] A `changes-requested` round (Judge or Codex findings) is picked up by the same loop on the same branch, up to two rounds; the third goes to a Claude Builder. A story that bounces twice from the loop takes `builder: claude` on the issue with the reason, as [B4].
- [ ] `team/CLOUD.md`: [T2] names `codex-loop` where the host lists the repo; [B4] points to it; no net growth ([C1]). `team/CODEX-CLI.md` gets § Loop (run, limits, container, what is checked on the host); `team/WHY.md` new ids; version v0.8.33.
- [ ] If the container does not work on the mini after the AR Operatör row, the Coordinator may set `CODEX_LOOP_HOST=1` for mondmodel only, for the pilot week only: `danger-full-access` on the host, token-free environment, worktree outside the vault. The wrapper refuses it in any other repo and after the pilot date in the config.
- [ ] Tests in `tests/codex-loop.test.sh` with fake `docker`, `codex` and `gh`: container args hold no token or home mount; host re-gate and guard run after the container, never inside; a red gate bounces and keeps the branch; `CODEX_LOOP_HOST=1` refused outside mondmodel; a guard failure never pushes. All `tests/*.test.sh` pass.
- [ ] Operator rows after merge (Conny, on the mini): `bin/codex-loop-install`, `bin/codex-loop --dry-run`, then one real story; the pilot's end date goes in the Coordinator's Log.

## Out of scope
- Replacing `bin/codex-cli-poll`: one-shot orders (S stories, fix orders, review runs) keep using it.
- Other repos than mondmodel until the pilot week's Signal is read.
- Codex as Judge: story AS (light paths only).
- A Claude fallback inside the loop beyond [B4].

## Log
- 2026-12-16: written by the thread "Flytta domar- och byggarbete till Codex" on the Coordinator's note after Conny's card answer. Deviation from the note, for the Coordinator: Codex does not open the PR itself, since AR keeps every token out of the container; the wrapper opens it on Codex's last message.
