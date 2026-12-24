---
id: rulebook-AC2
title: "Rulebook story. v0.8.39: the local role loops wait without a model when Codex's quota is spent"
repo: conwad-lab/agent-team (main)
---

Rulebook story.

Lives in `backlog/` of agent-team (the repo has no `.team/`). Patch version v0.8.39, base main 63a3147 (AC1, v0.8.38, `bin/provider-lib`). Decided by the Coordinator 2026-12-21; ordered 2026-12-24 because the loops on the Mac mini are what builds today and Codex's quota is back on 2026-12-26.

## Outcome
When Codex's quota is spent, the local loops on the Mac mini stop calling Codex, wait in the shell with no model running, alert once, and carry on by themselves after the reset time. Every role waits until Codex is back; who reviews meanwhile is decided separately. The Coder's hand-over to the poller is not part of this story: with `codex` as the only provider the poller waits for the same cooldown, so it moves to story AF (`backlog/forslag-af-overlamning-coder.md`).

## Why
- The loops build today and do not go through the poller, so AC1 alone does not stop the work from stopping when the quota ends. On 2026-12-21 the loops' reviewers waited inside Codex and spent 77 % of the tokens; the rule since then is that no role waits with a model running.
- agy runs only in the poller's container (AF), never in the local loops, so the loops have one provider and wait.

## Acceptance criteria
- [x] `role-loop.sh` and `gate.sh` are in the repo under `bin/local/` (secrets replaced by environment reads; the ntfy sender stays `alarm.sh` on the mini).
- [x] `bin/provider-local` (new, on `bin/provider-lib`): `provider_hit` cools Codex down after a failed run whose output shows a spent quota; `provider_hold` waits in the shell with no model, polling every `PROVIDER_WAIT_POLL` seconds, optionally for at most MAX seconds; `provider_alert` and `provider_notify_back` send one message per kind and end time for all loops together.
- [x] The loops call these where they start Codex, and share the cooldown files with the poller.
- [x] One alert when the quota is spent and one when it is back, for all loops together (an atomic marker per kind and end time); never repeated for the same end time; a dead alert command stops nothing.
- [x] Every role waits until Codex is back (no switch, no model call, no hand-over).
- [x] The clock reading counts a calendar day, not 86 400 seconds, so a 23 or 25 hour day gives the right wait (AC1's review items N6 and N7).
- [x] Tests in `tests/` with a fake `codex`, `gh` and alert command, run on macOS (`date` GNU and BSD forms); `bin/watch` still lists a stalled order.

## Out of scope
agy (AF) and the Coder's hand-over of its story to the poller (AF, `backlog/forslag-af-overlamning-coder.md`), Claude as a build provider (costs money, not approved), who reviews while Codex is out (separate decision), the other review items of AC1 (N3, N8, in `backlog/forslag-ac1-granskningsrester.md`).
