---
id: rulebook-AX
title: "Rulebook story. v0.8.37: a card's yes outlives newer main, and file-only data packages take the Gemini review"
repo: conwad-lab/agent-team (main)
---

Rulebook story.

Lives in `backlog/` of agent-team. Patch version v0.8.37. Asked for by Conny 2026-12-24 06:16Z ("Varför behöver godkänna så mycket manuellt?"; yes to the coordinator's two-rule proposal 06:16:58Z).

## Outcome
Conny gets cards only for his four walls, published text, writes against a real database and real choices. Two things stop producing cards: (1) a yes that dies when newer main is merged into a PR, (2) a data package that is only files in the repo waiting for a Codex review that cannot come.

## Why
- Codex is out until 2026-12-26 22:49 and Gemini (J12, #90) was ruled out for data changes by [D5], so every data package went to a card.
- mondmodel's strict ruleset needs the branch up to date with main. Each merge made five other PRs' heads new, which voided Conny's yes on each (workflow: `the head is X, not the pinned Y`). Wien needed two cards.

## Rule
1. **[D5]** Kept as today (no review fallback, a card): a change that a merge, job or deploy runs against a database (`supabase/migrations/**`), the run itself ([D1] still holds) and a PR that mixes either with other files. A package that only sits in the repo (JSON, CSV, SQL a named human runs by hand, like mondmodel #1116) may take [J12]'s review. A data change never merges with a check unrun. Conny's four walls, published text and Human-only paths are unchanged.
2. **[H6]** Job `merge` accepts a later head than the pinned sha only when all of these hold, read from GitHub by the workflow, not asserted by an agent: the comment carries the `Approved by <human> on a decision card, <date>, head <sha>` line naming the pinned sha; the head is in the same repo and contains the pinned sha (`compare` pinned...head is `ahead`); the PR's own diff against the base is the same at both (file list, statuses, previous names, blob shas, patches and Git modes, from `compare` base...sha and base...head and each file's tree entry); a file with no patch, an unreadable diff or tree, or 300 files (compare's cap) refuses. Otherwise: `not the pinned`, a new card. The review file is read at the head, the merge is of the head and the comment names the sha the yes covered.

## Acceptance criteria
- [x] Job `merge` in both workflow copies (identical), with the checks above.
- [x] Tests: card yes + newer head + same own diff merges; no card line, other-head card line, diverged head, changed/added/dropped file, empty patch, unreadable diff at either sha, fork head, non-approving review: each refused; an unchanged head merges as before.
- [x] `team/CLOUD.md` [D4] [D5] [H6] (words not above main's: 3337 ≤ 3339), `team/SETUP.md` (Merge workflow, Model review), `team/WHY.md` [D5] [H6], project instructions v0.8.37.
- [ ] Per repo after merge: the new `agent-team-merge.yml` by a PR that merges on agreement (the same round as v0.8.36's workflows).

## Known gap
The card line cannot be verified as Conny's by the workflow (it could not before either); see `backlog/forslag-kortrad-kan-inte-verifieras.md`.

## Out of scope
Job `auto` is unchanged: it already merges on a Gemini receipt. The Judge's repost of `agent-team-merge: <pinned sha>` after each main merge stays a Judge step (a push does not wake job `merge`). No classification of data packages by the workflow: whether a package is file-only is the Judge's ruling, a Must fix when it is run against a database.

## Log
- 2026-12-24: written and built by the thread "Minska Connys manuella godkännanden". This PR changes red zones (Human approval, Data changes) and the merge workflow, so it needs Conny's card; no Codex request before 2026-12-26 22:49.
