---
id: rulebook-AS
title: "Rulebook story. v0.8.32: Codex judges the light PRs and threads end when they have delivered"
repo: conwad-lab/agent-team (main)
---

Rulebook story.

Lives in `backlog/` of agent-team. Patch version v0.8.32, `parked-until: AR` (AR, PR #66, changes `team/WHY.md` and the version line; this story changes `team/CLOUD.md`, `team/SETUP.md`, `team/WHY.md` and the merge workflow). Asked for by Conny 2026-12-16 ("Granska vad som drar tokens denna vecka i claude. Kan vi ämna över mer till Codex?", then "ja" to the Coordinator's recommendation).

## Outcome
Claude's weekly use falls without a weaker gate: a PR that touches only light paths (content, queue rows, alt texts, board files of a product repo) is judged by Codex and merged by the merge workflow with no Claude Judge thread; Builder and Judge threads end when they have delivered. Who builds is story AT's (the Codex loop); this story leaves [T2] as it is.

## Why
- 2026-12-14..16 thread count (Coordinator, 2026-12-16): 18 Judge threads in two days, many on alt texts, queue rows and board PRs; AQ, AR and the restaurant cards built by Claude with no Codex attempt first; the driving, design and rehearsal threads open for more than a day, each turn re-reading a large context.
- The build side is left to story AT: Conny chose 2026-12-16 (card in the thread "Gör Codex till teamets utvecklare") to fix Codex's working form first (36 poller runs since 12-01, 2 PRs) rather than tighten [T2] into a pipe that mostly bounces.
- Codex already reviews every PR on GitHub (a finished review of the last commit, no P0/P1 or M/S). For a PR that changes only light paths, a second Claude read adds little; the weekly sample ([R13]) keeps a Claude eye on what merged.

## Signal
Baseline 2026-12-14..16: 18 Judge threads in two days. After merge, `bin/watch` (or the routine's digest) counts Judge threads per week; the next full week has at most 9, none for a PR whose paths were all light; no thread older than 24 hours without a PR or card it waits for.

## Acceptance criteria
- [ ] **Codex-judged paths.** New Team settings line `- **Codex-judged paths:**` (backticked globs, default `none`). `team/CLOUD.md` § Judge and § Flow 4: a PR whose every path, rename sources included, is on that line, and on no **Human-merge**, **Human-only**, **Adversarial** or **Guard** path, that is not a `Rulebook story.` or a data change, gets no Judge thread. The Coordinator marks it ready when the Builder's Outcome holds and Codex's review is clean.
- [ ] **Merge.** A new job class `codex-judged` in `assets/root/.github/workflows/agent-team-merge.yml` (listed on the `- **Auto-merge:**` line like `release` and `rules`; off unless listed) merges under these conditions only: PR open, not draft, same repo, against the default branch; every path on the default branch's `Codex-judged paths` and on no wall path; Codex finished a review of the last commit outside `.team/reviews/**` with no P0/P1 badge and no M/S number (same reading as `release`); every check and status on the head green; head contains the default branch; no pause file in force. No review file or Judge verdict is required. It comments `Merged by agent-team-merge (codex-judged): head <sha>`; a breach gets one comment per head naming the rule, and the PR then takes a Judge as today.
- [ ] **Safety net.** [R13] sample also takes PRs merged `(codex-judged)`: one at random per repo per week, re-judged by a Judge thread without planning context; a Must fix there, a revert within 14 days or the human's "pausa automerge" pauses the class for 14 days (same pause file). The first digest of the week lists them.
- [ ] **Thread lifetime.** New rule [Q3] in § Quota: a Builder or Judge thread ends (`set_thread_resolved`) when it has delivered: the PR is merged or closed, or its card is posted and nothing else is its own; the Coordinator starts a new Judge thread after about five PRs in one thread or about 150k of context, whichever first; a long-lived driving or design thread is split by the Coordinator at its next deliverable.
- [ ] Tests: `tests/agent-team-merge.test.sh` new cases (merges on a clean Codex review with all paths light; refuses a path off the list, a path on a wall, a red check, a P0 badge, an unfinished review, a stale head, a pause file; off when the class is not listed); `tests/watch.test.sh` if `bin/watch` gains the Judge-thread count; all `tests/*.test.sh` pass.
- [ ] `team/CLOUD.md` not longer than on main ([C1]; move detail to `team/SETUP.md`); `team/SETUP.md` § Walls in full gets the class text; `team/WHY.md` new ids, [T1] amended; version v0.8.32; `bin/reading` rc 0.
- [ ] Operator rows after merge (Conny): the repo variable `AGENT_ACCOUNT` unchanged; per team repo a board PR adds `Codex-judged paths` and `codex-judged` on `Auto-merge`, each its own card (Human-only lines in product repos are never listed).

## Out of scope
- A `codex-cli: judge` order that has Astra post a review file (a later story if Codex's GitHub review is too thin as a verdict).
- Moving Judge duty for Human-merge, Guard, adversarial paths, data changes or rulebook stories off Claude.
- Changing what the routine, the Coordinator or the digest do.
- Tightening [T2] (who builds): dropped 2026-12-16, see story AT.

## Log
- 2026-12-16: rewritten on Conny's card answer (Codex loop first): [T2] tightening removed, kept `Codex-judged paths` and [Q3].
- 2026-12-16: written by the thread "Flytta domar- och byggarbete till Codex" on the Coordinator's note after Conny's ja. Open design choice for the Coordinator: the class relies on Codex's GitHub review as the only verdict; the weekly sample is the second look.
