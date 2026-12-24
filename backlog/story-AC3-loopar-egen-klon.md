---
id: rulebook-AC3
title: "Rulebook story. v0.8.40: the local loops read the quota part from the host's own agent-team clone"
repo: conwad-lab/agent-team (main)
---

Rulebook story.

Lives in `backlog/` of agent-team (the repo has no `.team/`). Patch version v0.8.40, base main d32e29b (AC2, v0.8.39). Ordered by the Coordinator 2026-12-24.

## Outcome
The loops on the Mac mini stop at a spent Codex quota with no change in any product repo.

## Why
AC2's `role-loop.sh` reads `bin/provider-lib` and `bin/provider-local` from the rulebook in the loop's clone. Every role start resets that rulebook to the repo's own pin, which is older, so a pin raised by hand on the mini disappears and the loop runs without the quota stop, silently.

## Acceptance criteria
- [x] The loop reads the quota part from the host's own agent-team clone, a setting (`LOOP_RULEBOOK`) with `~/agent-team-builds/agent-team` as default.
- [x] Without a usable copy there it falls back to the pin in the loop's clone.
- [x] With neither, the loop works as before and its log says that the quota stop is off.
- [x] A test per case; Bash 3.2 (macOS).

## Signal
The next time Codex's quota is spent, each loop's log on the mini shows `codex quota spent … no start` and no `start` line until the reset time. Before that: every loop log holds `quota stop: on, read from …/agent-team-builds/agent-team` after its restart.

## Out of scope
The poller and `bin/provider-lib` / `bin/provider-local` themselves; pins in the product repos.
