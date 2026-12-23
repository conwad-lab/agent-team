---
id: rulebook-AW
title: "Rulebook story. v0.8.36: a review by another model family stands in for Codex's in agreement"
repo: conwad-lab/agent-team (main)
---

Rulebook story.

Lives in `backlog/` of agent-team. Patch version v0.8.36. Asked for by Conny 2026-12-23 23:16Z: "Vi har mycket tokens kvar i claude så jag vill att vi lägger mycket last hit istället och låter gemeni granska med sin bästa modell neon", and 23:18Z: "kan inte claude granka PR 1118 istället?".

## Outcome
Merge on agreement ([J10], `agreed`) no longer stops when Codex's quota is out. A clean review by Gemini Neon (via agy on the Mac mini) or by a separate Claude thread counts as Codex's review, as long as it comes from another model family than the PR's builder.

## Why
Codex Plus quota is spent until 2026-12-26 22:49; every merge on agreement waits for a Codex review, while Claude has quota to spare. Claude can build more; the reviewer must then be someone else.

## Rule
- Builder family is gemini when the PR body or a commit message has `Built-by: agy|gemini`, a commit has a Gemini `Co-Authored-By` trailer, or the branch starts `agy/` or `gemini/`; otherwise claude.
- A review receipt counts when its family differs from the builder's, its author is the login in the repo variable `GEMINI_REVIEWER` or `CLAUDE_REVIEWER` (admin-set, never an agent), it names the last code commit, and its account did not open the PR. Findings (P0/P1, M/S) block; a clean one outweighs a failed Codex review. Codex stays valid for both families.
- Not forgeable more easily than Codex's signal: the receipt must come from an account only an admin can name; a builder cannot post as it. A builder that hides a Gemini build gets a Gemini review of its own work, which the weekly sample [R13] and the Judge still catch; the host script refuses the same cases.

## Acceptance criteria
- [x] Job `auto` step 5 accepts the receipt; both workflow copies identical; wake on the receipt comment.
- [x] Tests: clean receipt merges; variable unset, wrong login, other sha, finding, Built-by agy (Gemini receipt), trailer, reviewer opened the PR, Claude receipt on a Claude build, Claude receipt on an agy build, failed Codex outweighed, Human-only path still red.
- [x] `team/SETUP.md` § Model review, `team/CLOUD.md` [J10] (c) one clause (word count ≤ main), `team/WHY.md` [J11], `bin/model-review`, version v0.8.36.
- [ ] Per repo, after merge: new workflow copy by a PR that merges on agreement; the admin sets `GEMINI_REVIEWER` and `CLAUDE_REVIEWER` (Operatör line).

## Out of scope
Job `merge` (pinned comment) keeps Codex or the card line. Conny's four walls, the Human-only paths, the pause and the main ruleset are untouched. `agy` flags for Neon are unverified here.

## Log
- 2026-12-23: written and built by the thread "Låt Gemini ersätta Codex som granskare".
