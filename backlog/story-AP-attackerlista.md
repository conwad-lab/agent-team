---
id: rulebook-AP
title: "Rulebook story. v0.8.29: a reading list for the Codex attacker"
repo: conwad-lab/agent-team (main)
---

Rulebook story.

## Outcome
Codex reviewing a PR on GitHub has a start list in `team/READING.md`, so the startup line that sends every agent there does not drop its signature rule and its role.

## Why
Codex M1 on dignami-aos #91 (2026-12-12): since v0.8.28 (story AN) `AGENTS.md` sends every agent to its list in `READING.md`, which has no list for the attacker. Before, `TEAM.md` gave the attacker `## Rules` (the signature) and `## If you are Codex`.

## Signal
`bin/reading attacker cloud` prints a start list under 2 000 words and `bash tests/reading.test.sh` passes with `cloud attacker` among the lists checked. Baseline: `no reading list for attacker cloud`.

## Acceptance criteria
- [x] `TEAM.md` has `## If you attack a PR` (attack, number findings, no verdict, no merge, the signature in `## Rules`); the local `## If you are Codex` text is unchanged.
- [x] `READING.md` has `## cloud attacker` with start items: that section, `TEAM.md § Rules`, `TEAM.md § Review is a dialogue` (273 words).
- [x] `tests/reading.test.sh` checks the new list; `CLOUD.md` unchanged; version v0.8.29 in `assets/cloud/project-instructions.md`.

## Out of scope
Any change to a product repo's `AGENTS.md` § Code Review Rules; the pin bumps (one PR per repo, after this merges).

## Log
- 2026-12-12: written and built in one pass (small), on the Coordinator's order, thread "Banta regelboken (story AN)".
