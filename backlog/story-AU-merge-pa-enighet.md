---
id: rulebook-AU
title: "Rulebook story. v0.8.33: merge on agreement everywhere; a card only where law or customer data needs a named human"
repo: conwad-lab/agent-team (main)
---

Rulebook story.

Lives in `backlog/` of agent-team. Patch version v0.8.33. Asked for by Conny 2026-12-17 05:52Z: "hela arbete stanna av då för att jag ska göra en ny merge när jag sover. Detta är inte det vi har sagt när det gäller autonomt arbete … det är governance som är påhittad som vi ska ta bort". Builds on X (v0.8.19, green rule changes), T (release bumps) and AS (v0.8.32, `codex-judged`).

## Outcome
No merge waits for Conny's tap unless a law, a contract or customer data needs a named human. A PR the Judge approves and Codex has reviewed clean, with green checks and a head that contains main, merges by itself: rule changes, walls, `AGENTS.md`, the merge workflow, `Human-merge` paths and the per-repo enabling of `codex-judged` included. Conny gets a digest line afterwards, never a card first.

## Why
- Today the cards come from five places in `team/CLOUD.md` § Human approval [H1]: a red rule change, Human-only paths, `merge: human`, the per-repo `codex-judged` enabling (AS asks one card per repo), and Guard paths. Most are rules the team wrote for itself (2026-11-21..12-16), not rules a law or a customer set.
- A card at night stops the story, the Judge thread and everything queued behind it (#66 and #73 each waited for a tap).
- The wall is not the card. The real walls stay: the main ruleset (human-set, no bypass), the Judge's review, a finished clean Codex review, green checks, the sync gate, the weekly sample [R13] and the 14-day pause.
- Why the workflow merges and not the Judge: Claude's cloud classifier refuses a Claude thread that writes a merge line on a rule-changing PR unless the human's own message names that PR (incident [W3]). `agent-team-merge.yml` job `auto` takes no comment, so the class works without a tap. The workflow runs from main's copy: a PR cannot loosen the rule it is merged under.

## Signal
Baseline 2026-12-14..16: every one of #66, #73 and the per-repo `codex-judged` enabling waited for a card. After merge, the daily digest lists cards posted per week; target 0 for rule, wall, workflow and settings PRs, and cards only for rows on the real-world list below.

## Acceptance criteria
- [ ] **Class `agreed`** in job `auto` of `assets/root/.github/workflows/agent-team-merge.yml` (listed on `- **Auto-merge:**`, installed per repo by a PR that itself merges on agreement once the repo has the new workflow). Merges when: PR open, ready, same repo, against the default branch; a review file or Judge review with `verdict: approve` at the head; Codex finished a review of the last commit outside `.team/reviews/**` with no P0/P1 and no M/S; all checks and statuses on the head green; head contains the default branch; no pause file in force; no changed path (rename sources included) matches the repo's **Human-only paths**. Everything the `rules` class calls red is eligible. Comments `Merged by agent-team-merge (agreed): head <sha>`; a breach gets one comment per head naming the rule, never `A red change: the PR goes to a decision card`.
- [ ] **What stays red inside the workflow itself:** only the repo's **Human-only paths** (backticked globs, read from the default branch) and the pause file. The hardcoded wall lists for `.github/`, `.claude/`, `AGENTS.md`, the submodule and `team/CLOUD.md` sections are removed from the `agreed` path; the `release`, `rules` and `codex-judged` classes behave as before.
- [ ] **CLOUD.md.** § Human approval [H1] lists only: a Judge ruling of a Codex P0/P1 or M/S `not valid` (the PR waits, other work goes on), no finished Codex review (waits, no card, as today), **Human-only paths**, an escalation. The bullet "a red rule change" goes. [J7]/[J10] say Human-merge, Guard and rulebook PRs merge on agreement; the per-repo `codex-judged` enabling needs no card. `team/CLOUD.md` not longer than on main ([C1]); detail to `team/SETUP.md` § Walls in full.
- [ ] **Human-only paths become the real-world list.** `team/SETUP.md` and `assets/root/AGENTS.md` define the line as "a path where a law, a contract or customer data needs a named human's yes" and nothing else; the Coordinator proposes each repo's narrowed list on its own board PR that merges on agreement. Live application of a migration or a data package stays an **Operatör** step by a named human ([D1]–[D6] unchanged); this story changes who merges the PR, not who applies it.
- [ ] **Safety net unchanged or stronger.** [R13] sample covers `(agreed)` merges (one random per repo per week, re-judged without planning context); a Must fix there, a revert within 14 days or "pausa automerge" pauses `agreed` for 14 days; the digest names every `(agreed)` merge that touched a wall path (`.github/`, `.claude/`, `AGENTS.md`, the merge workflow) with the link, the morning after.
- [ ] Tests: `tests/agent-team-merge.test.sh` new cases (agreed merges a PR on `.github/workflows/**`, on `AGENTS.md` Human-merge lines and on `team/CLOUD.md` § Human approval when Judge and Codex agree; refuses a Human-only path, a missing verdict, a P0 badge, an unfinished review, a red check, a stale head, a pause file; off when `agreed` is not listed); all `tests/*.test.sh` pass.
- [ ] `team/WHY.md` new ids and [H1], [W3] amended; version v0.8.33; `bin/reading` rc 0.

## Real-world list (what still needs a named human; the PR description asks Conny once)
These are the only places this story leaves a card, each because it rests on law, a contract or customer data, not on the team's own rules:
1. **dignify-your-craft:** live application of `supabase/migrations/**` and customer data packages (already an Operatör step; unchanged).
2. **unghud-site:** a reviewer sign-off or `reviewers.json` / `status` change claiming a named dermatologist's review (G4), and removing `noindex` (launch, content for ages 13–20).
3. **relationsmodellen-site:** removing `noindex` (launch).
4. **dignami-aos:** an ADR changing status to Accepted (the repo's own architecture gate, `CLAUDE.md` § Repo facts).
Not on the list, so merged on agreement: `src/content/**` and `src/data/**` in unghud-site (the fact angle and Codex still run), articles, data and design files in relationsmodellen-site, `supabase/migrations/**` as a PR in mondmodel, dignami and dignify, `infra/**`, `.github/workflows/**`, submodule pins, `AGENTS.md`, `.team/team.md`.

## Out of scope
- The main ruleset, the deny list and the agent account (human-set, [W1], [W4], [W5]); no agent changes them and this story does not touch them.
- Applying anything live (migrations, data packages, deploys, spend): Operatör, unchanged.
- Judge duty and who builds ([T2]).

## Log
- 2026-12-17: written by the thread "Ta bort merge-kort som stoppar arbetet" on Conny's direct message; own merge on Conny's message, no card.
