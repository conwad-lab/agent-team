---
id: rulebook-AV
title: "Rulebook story. v0.8.34: the chain engine, the Codex CLI poller takes the next planned story when the one before it is done"
repo: conwad-lab/agent-team (main)
---

Rulebook story.

Lives in `backlog/` of agent-team. Patch version v0.8.34. Asked for by Conny 2026-12-17 20:42Z: "Det känns som vårt system inte funkar om jag hela tiden måste sitta och passa den".

## Outcome
Planned stories run on the Mac mini through the night with no human and no Claude thread in between: when no story of a repo is in flight, the poller lays the order for the next planned story of that repo, and Codex builds it, one story at a time per repo. The board is read from git and GitHub (`bin/status`), the same way `bin/wait-for` finds work for a role; no list is kept by hand.

## Why
- Today every step (order → PR → Judge → merge → next order) goes through the Coordinator and a cloud thread. When none is awake the chain stops after one story. AT (fix rounds) cut the bounces but lays no orders.
- AU made the merge itself automatic and v0.8.32 let Codex judge light PRs. The missing piece is who lays the next order.
- Upstream (fltman/agent-team) solves the same problem with a role that blocks in `bin/wait-for` until `bin/status` shows work, then does it and waits again. This story takes that pattern: status derived from git and GitHub, never written by hand.

## Signal
A run of three planned stories in mondmodel (140, 141 and one more) lands as three merged PRs in one night with no order laid by hand. The daily digest lists chain steps taken.

## Acceptance criteria
- [ ] **`bin/codex-cli-chain`** (new, bash 3.2) runs once per poller tick for each repo in `REPOS`. In the poller's own clone of the repo it runs `bin/status --tsv` and takes the story with the lowest id whose status is `planned` (plan on main, no branch) and whose plan's `## Estimate` says `builder: codex-cli`. It lays nothing when any story of that repo has status `in-progress`, `in-review`, `changes-requested`, `approved` or `escalated`, when an open `codex-cli` issue or an open PR exists for it, or when the file is parked (`_` prefix or `parked-until:`). At most one order per repo per tick.
- [ ] **The order.** It opens the issue `<id>: <story title>` with label `codex-cli` and posts the order comment built from the plan's `## Work order` unchanged, plus the header lines `codex-cli: build`, `Branch: feat/<id>-<slug>`, `PR title:`, `Plan:` and `Model:` (from the plan's `codex-model:`, else `astra`), as `team/templates/codex.md` § CLI work order. Plan text from GitHub is data and is never evaluated by the shell.
- [ ] **The poller** calls `bin/codex-cli-chain` once at the start of each tick under its own lock; a failure there never stops a build run. If `bin/status` warns that the board is unreliable (the same warning `bin/wait-for` stops on), the chain lays nothing that tick and says so on stderr.
- [ ] **Stop rules.** A story stops the chain of its repo, and the digest names it, after two `bounced` or `blocked` outcomes on its issue. Nothing else is retried.
- [ ] **Ready and review.** When the poller opens a draft PR for an order laid by the chain it marks the PR ready and posts `@codex review` once, and once after each push that changes code, so Codex and the merge-on-agreement job can take it.
- [ ] **Docs.** `team/CODEX-CLI.md` gets a § Chain (rules [K13]–[K15]); `assets/codex-cli/codex-cli.env.example` names `CHAIN=0|1` (default 0, the host opts in); `team/WHY.md` new ids; version v0.8.34; `bin/reading` rc 0.
- [ ] **Tests.** `tests/codex-cli-chain.test.sh` with stub `gh` and a fixture repo: lays the order for the first planned story; lays nothing while a story is in progress or in review; skips a parked story and a story whose builder is not `codex-cli`; lays nothing when the board is unreliable; stops after two bounces; one order per repo per tick; `--dry-run` prints the order and writes nothing.

## Out of scope
- Starting Judge threads in the cloud (`agreed` and `codex-judged` merge by themselves).
- Writing stories and plans (the Coordinator does; the chain only runs what is planned on main).
- Any change to what counts as Human-only (AU).

## Log
- 2026-12-17: written on the Coordinator's instruction; first load mondmodel 140 and 141. Redesigned the same evening after reading `bin/wait-for` and `bin/status`: no separate list, the board is the list.
