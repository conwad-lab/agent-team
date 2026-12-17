---
id: rulebook-AV
title: "Rulebook story. v0.8.34: the chain engine, the Codex CLI poller lays the order for the next planned story when none is in flight"
repo: conwad-lab/agent-team (main)
---

Rulebook story.

Lives in `backlog/` of agent-team. Patch version v0.8.34. Asked for by Conny 2026-12-17 20:42Z: "Det känns som vårt system inte funkar om jag hela tiden måste sitta och passa den".

## Outcome
No human and no Claude thread lays the next order: when no story of a repo is in flight, the poller lays the order for the next planned `builder: codex-cli` story of that repo, Codex builds it, and the PR waits for review as any other. One story at a time per repo. The board is read from git and GitHub (`bin/status`), the same way `bin/wait-for` finds work for a role; no list is kept by hand.

What this story does not settle: who merges. Under `Auto-merge: agreed` a PR still needs a Judge review on its head ([J10]); only `codex-judged` paths ([W8]) merge with no Claude thread. A night with several merged stories in one repo needs, besides this story, either `Codex-judged paths` covering the stories' files or a Judge started per PR. That is a separate settings decision per repo (see § Dependencies).

## Why
- Today every step (order → PR → Judge → merge → next order) goes through the Coordinator and a cloud thread. When none is awake the chain stops after one story. AT (fix rounds) cut the bounces but lays no orders.
- Upstream (fltman/agent-team) solves the same problem with a role that blocks in `bin/wait-for` until `bin/status` shows work, then does it and waits again. This story takes that pattern: status derived from git and GitHub, never written by hand.

## Signal
Baseline 2026-12-17: every Codex CLI order in all repos was laid by hand (the Coordinator or a thread). After merge and `CHAIN=1` on the mini: in a repo with two planned `codex-cli` stories, the second story's order is laid within two ticks of the first story's PR merging, with no order laid by hand. Merged stories per night are counted separately, since they also depend on § Dependencies. The daily digest names each chain step and each stop.

## Acceptance criteria
- [ ] **`bin/codex-cli-chain`** (new, bash 3.2), called once per poller tick when `CHAIN=1`, for each repo in `REPOS`:
  - **Board.** Makes sure the poller's clone of the repo exists and is fetched (the poller's own token helpers, token never exported), then runs agent-team's own `bin/status --tsv` (the poller's checkout, not the repo's submodule) with the clone as working directory and the token set only for that one call. Rc not 0, any `warning` line on stderr, or any row `unknown`: nothing for that repo this tick.
  - **In flight.** Nothing when any row is `in-progress`, `in-review`, `changes-requested`, `approved`, `escalated` or `needs-replan`, when any PR is open in the repo, or when an open issue labelled `codex-cli` exists. Issues and PRs are read with the list API, never the search index.
  - **Pick.** Otherwise the first `planned` row in `bin/status --tsv` order (the order the board prints, so ids with letters need no sort rule) whose plan's `## Estimate` has `builder: codex-cli`, read from the default branch. Skipped: a file starting with `_`, a story or plan with `parked-until:` naming a story not done, a plan whose story needs a Plan attack ([F5]: Adversarial or Human-merge paths, or `Rulebook story.`) with no `## Plan attack` section, a plan whose `## Files` touch a Human-only path of the repo, and a plan whose `## Estimate` `risk:` names data, a migration or Human-only.
  - **The order.** Opens the issue `<id>: <story title>` with label `codex-cli` and posts the order comment: `codex-cli: build`, `Branch: feat/<id>-<slug>` (slug from the plan's file name), `PR title: <id>: <story title>`, `Plan:` the plan path, `Model:` the first word of the plan's `codex-model:` (else `astra`), a line `Chain: 1`, then the plan's `## Work order` unchanged. Plan text is data and is never evaluated by the shell. It refuses to run when the poller's login (`ME`) is not in `ALLOW`, since the poller ignores orders from anyone else ([K1]).
  - **One at a time.** At most one order per repo per tick. Right after posting, it lists the repo's open `codex-cli` issues again; if an older one exists it closes its own as a duplicate. `CHAIN=1` is set on one host only (stated in the env example and in `team/CODEX-CLI.md`).
- [ ] **The poller** calls the chain at the start of each tick under the existing `take_lock` with its dead-holder rule ([K9]), on `$WORK_DIR/.chain.lock`; a failure in the chain never stops a build run.
- [ ] **Issue lifecycle.** For an order with `Chain: 1`, the PR body gets `Closes #<issue>` so the merge closes the issue. On a `bounced` or `blocked` outcome the poller removes the `codex-cli` label from a chain issue and leaves it open, so the repo is not locked and the issue shows the stop. The chain counts `bounced` and `blocked` outcomes for a story id across open and closed issues; at two it lays no more orders for that story and writes one line to `runs.log` that the digest names.
- [ ] **Review.** A chain PR stays draft while Codex attacks ([Q2]); the poller posts `@codex review` once when it opens the draft and once after each push that changes code. Ready and the Judge go as for any other PR.
- [ ] **Docs.** `team/CODEX-CLI.md` gets a § Chain with rules [K14] board, pick and one order per repo per tick, [K15] stops and issue lifecycle, [K16] one host only; `assets/codex-cli/codex-cli.env.example` names `CHAIN=0|1` (default 0); `team/WHY.md` new ids; version v0.8.34 in `assets/cloud/project-instructions.md`; `bin/reading` rc 0.
- [ ] **Tests.** `tests/codex-cli-chain.test.sh` with stub `gh` and a fixture repo: lays the order for the first planned story; nothing while a row is in flight or `needs-replan`, while a PR or a `codex-cli` issue is open, or when status warns; skips `_` files, `parked-until:`, a plan with no `builder: codex-cli`, a plan touching a Human-only path, a data or migration plan, and a Plan-attack plan with no attack; `Model:` is one word; refuses when `ME` is not in `ALLOW`; stops after two bounces; closes its own issue when an older one is open; one order per repo per tick; a stale `.chain.lock` from a dead process is taken over; `--dry-run` prints the order and writes nothing.

## Dependencies
- After AT (PR #80): the chain is called from the poller as AT leaves it.
- For merges without a thread: `Codex-judged paths` per repo, or a Judge started per PR. Decided outside this story.
- Guard: `bin/codex-cli-chain` joins the Guard paths in agent-team's `AGENTS.md` by a separate Förslag row (Team settings), not here.

## Out of scope
- Starting Judge threads, and any change to `Auto-merge`, `Codex-judged paths` or Human-only paths.
- Writing stories and plans (the Coordinator does; the chain only runs what is planned on main).

## Log
- 2026-12-17: written on the Coordinator's instruction; first load mondmodel 140 and 141. Redesigned the same evening after reading `bin/wait-for` and `bin/status`: no separate list, the board is the list.
- 2026-12-17 22:05 (svensk tid): revised after the Judge's comment on #83 and a v0.3 panel (Codex, Gemini, Mistral; method ai-insikter 9497c3f), all three "håller inte" on the first version. Fixed: the claim that `agreed` merges without a Judge, the open issue that would lock the repo after the first story, where `bin/status` runs and with which token, `parked-until:`, `ALLOW`, the `Model:` word, the stale lock, two hosts, draft during the attack, rule ids and the version owner.
