---
id: rulebook-AW
title: "Rulebook story. v0.8.36: a review by another model family stands in for Codex's in agreement"
repo: conwad-lab/agent-team (main)
---

Rulebook story.

Lives in `backlog/` of agent-team. Patch version v0.8.36. Asked for by Conny 2026-12-23 23:16Z: "Vi har mycket tokens kvar i claude så jag vill att vi lägger mycket last hit istället och låter gemeni granska med sin bästa modell neon", and 23:18Z: "kan inte claude granka PR 1118 istället?".

## Outcome
Merge on agreement ([J10], `agreed`) no longer stops when Codex's quota is out. A clean review by Gemini Neon (agy on the Mac mini host) counts as Codex's review, on PRs Gemini did not build. Codex stays valid for every PR.

## Why
Codex Plus quota is spent until 2026-12-26 22:49; every merge on agreement waits for a Codex review, while Claude has quota to spare. Claude can build more; Gemini can review it.

## Rule
- Identity: every thread and the host post as `conwad-lab`, so a receipt from that account would never count (the author is the PR's author). The receipt is posted as `github-actions[bot]` by `agent-team-model-review.yml` (workflow_dispatch on the default branch), started by `bin/model-review` on the host. agy runs on the host's own login: the runner is an isolated VM without it, and agent-team and tb-site are public and never use the runner. No API key, no secret in a PR job.
- The merge workflow counts a receipt when the repo variable `GEMINI_REVIEWER` (admin-set) equals its author, its sha prefixes the last code commit, its `**Run:**` id is a `workflow_dispatch` run of that workflow on the default branch, its account did not open the PR, and the PR is not built by Gemini (`Built-by: agy|gemini`, a Gemini trailer, branch `agy/` or `gemini/`). Findings (P0/P1, M/S) block; a clean one outweighs a failed Codex review.
- **Weakness, stated openly:** whoever can dispatch (write access, the same token the Judge posts with) chooses the review text, and a builder that hides a Gemini build gets a Gemini review of its own work. That is no easier than posting a Judge review today, but it is not the independent signal Codex's bot is. A PR branch cannot forge the bot (the run check fails). The weekly sample [R13] covers it.

## Acceptance criteria
- [x] Job `auto` step 5 accepts the receipt incl. the run check; both workflow copies identical; wake on the receipt comment.
- [x] `agent-team-model-review.yml` (repo and `assets/root/`), `bin/model-review`, `team/SETUP.md` § Model review, `team/CLOUD.md` [J10] (c) one clause (words ≤ main), `team/WHY.md` [J11], version v0.8.36.
- [x] Tests: clean receipt merges; variable unset, wrong login, other sha, finding, Built-by agy, trailer, reviewer opened the PR, failed Codex outweighed, Human-only path red; bot receipt with a good run, no run, a PR-branch run, another branch, an unreadable run.
- [ ] Per repo after merge: the new workflows by a PR that merges on agreement; the admin sets `GEMINI_REVIEWER` = `github-actions[bot]` (Operatör line).

## Förslag (for the Coordinator's ORDER.md)
- A Claude receipt for Gemini-built PRs (e.g. mondmodel #1118): needs its own identity and a way to run Claude without a paid key. Until then Codex reviews Gemini builds.

## Out of scope
Job `merge` (pinned comment) keeps Codex or the card line. Conny's four walls, the Human-only paths, the pause and the main ruleset are untouched. The `agy` flags for Neon in `bin/model-review` are unverified.

## Log
- 2026-12-23: written and built by the thread "Låt Gemini ersätta Codex som granskare".
