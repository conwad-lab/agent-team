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
- A verdict, not an absence of codes: the answer must end with `VERDICT: CLEAN` (or `VERDICT: FINDINGS`), be non-empty and not cut; the script and the merge job both refuse anything else, and a P0/P1 or M/S code in any case blocks.
- Bound to the run: the receipt carries the sha256 of its text and the run id; the merge job requires that run to be a finished, successful dispatch of the receipt workflow on the default branch, titled `agent-team-model-review PR <n> <sha> <digest>`. A comment made by a PR branch's workflow has no such run, and a genuine run's digest cannot be put under another text.
- Bound to the head: the sha may be the last code commit or a later `.team/reviews` commit. A clean receipt replaces a failed Codex review, never one that is still running.
- Nothing of the PR is a path for agy: it runs in a new empty directory with one file of ours (`review-material.txt`: the diff and each changed file's text), because agy finds hooks, plugins, rules and skills by name in its working directory and above it.
- Started by a person: the run's actor and triggering actor are the owner or `AGENT_ACCOUNT`, never a bot (a PR branch's workflow with `actions: write` cannot dispatch it as them); a run that is gone rejects the receipt without failing the job; carriage returns are stripped before the text is read.
- Not counted: a PR built by Gemini or agy (`Built-by: agy|gemini`, a Gemini trailer, branch `agy/` or `gemini/`) and a receipt from the PR's author.
- The host script wakes the merge job with `Gemini review posted, head <sha>` (a bot's own comment starts no workflow) and `bin/model-review` is a Guard path.
- **Weakness, stated openly:** whoever can dispatch (write access, the same token the Judge posts with) chooses the review text, and a builder that hides a Gemini build gets a Gemini review of its own work. That is no easier than posting a Judge review today, but it is not the independent signal Codex's bot is. The weekly sample [R13] covers it.

## Acceptance criteria
- [x] Job `auto` step 5 accepts the receipt incl. the run check; both workflow copies identical; wake on the receipt comment.
- [x] `agent-team-model-review.yml` (repo and `assets/root/`), `bin/model-review`, `team/SETUP.md` § Model review, `team/CLOUD.md` [J10] (c) one clause (words ≤ main), `team/WHY.md` [J11], version v0.8.36.
- [x] Tests (251): clean receipt; variable unset, wrong login, other sha, head above a review commit, findings in any case, free-text, empty and cut answers, Built-by agy, trailer, reviewer opened the PR, failed vs running Codex, Human-only path; bot receipts with a good run, no run, PR-branch run, other branch, failed run, forged digest, other PR, other sha, unreadable run.
- [ ] Per repo after merge: the new workflows by a PR that merges on agreement; the admin sets `GEMINI_REVIEWER` = `github-actions[bot]` (Operatör line).

## Förslag (for the Coordinator's ORDER.md)
- A Claude receipt for Gemini-built PRs (e.g. mondmodel #1118): needs its own identity and a way to run Claude without a paid key. Until then Codex reviews Gemini builds.

## Out of scope
Job `merge` (pinned comment) keeps Codex or the card line. Conny's four walls, the Human-only paths, the pause and the main ruleset are untouched. The `agy` flags for Neon in `bin/model-review` are unverified.

## Log
- 2026-12-23: written and built by the thread "Låt Gemini ersätta Codex som granskare".
