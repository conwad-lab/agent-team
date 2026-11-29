---
id: rulebook-AD
title: "Rulebook story. v0.8.26: the poller and the watch accept a letter after the story number in a branch name (feat/112a-slug)"
repo: conwad-lab/agent-team (main)
---

Rulebook story.

Lives in `backlog/` of agent-team. Patch version v0.8.26, small and independent of AC (any order; the version line is the only shared file, whoever merges second bumps it).

## Outcome
An order with `Branch: feat/112a-fix-thing` (a follow-up to story 112) is built instead of bounced, and the watch sees that branch and its PR as part of story 112.

## Why
- `bin/codex-cli-poll` line 354 requires `^feat/[0-9]{3}-…`. A branch with a letter after the digits (`feat/112a-…`) bounces with "order has no valid 'Branch: feat/NNN-slug' line" although the order is fine: seen in mondmodel 2026-11-29.
- `bin/watch` and `bin/status` match `feat/<id>-` literally, so such a branch would not be counted as work on story 112.

## Signal
A `Branch: feat/112a-…` order is claimed and gets a PR; `bin/watch` lists the PR under story 112. Baseline 2026-11-29: bounced.

## Acceptance criteria
- [ ] `bin/codex-cli-poll` accepts `feat/[0-9]{3}[a-z]?-slug`, and nothing else new (still no `..`, no uppercase, no more than one letter). The fix-comment prefix (`112a: fix from Codex CLI order …`) works with the letter.
- [ ] `bin/watch` and `bin/status` count `feat/NNNx-*` as story NNN's branch (same story, same PR pairing); a PR title `NNNx:` is still not a story id (stories keep `NNN-`).
- [ ] Tests: `tests/codex-cli.test.sh` (a `feat/001a-x` order is built; `feat/001ab-x` and `feat/01a-x` bounce), `tests/watch.test.sh` (a `feat/020a-*` branch attaches to story 020). All `tests/*.test.sh` pass.
- [ ] `team/CODEX-CLI.md` and `team/templates/workorder.md` say `feat/NNN[a-z]?-slug` where they give the pattern; `team/WHY.md` one line under [K1]'s family; version line v0.8.26; [C1] CLOUD.md not longer than on main.

## Out of scope
- Letter suffixes on story ids, plan files or PR titles.
- Branch names with more than three digits.

## Log
- 2026-11-29: written in the thread "Byt leverantör automatiskt när kvoten tar slut", from the Coordinator's note on the poller's bounce.
