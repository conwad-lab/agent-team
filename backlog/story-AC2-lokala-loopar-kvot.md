---
id: rulebook-AC2
title: "Rulebook story. v0.8.39: the local role loops wait without a model when Codex's quota is spent, and the Coder hands its order to the poller"
repo: conwad-lab/agent-team (main)
---

Rulebook story.

Lives in `backlog/` of agent-team (the repo has no `.team/`). Patch version v0.8.39, base main 63a3147 (AC1, v0.8.38, `bin/provider-lib`). Decided by the Coordinator 2026-12-21; ordered 2026-12-24 because the loops on the Mac mini are what builds today and Codex's quota is back on 2026-12-26.

## Outcome
When Codex's quota is spent, the local loops on the Mac mini stop calling Codex, wait in the shell with no model running, alert once, and carry on by themselves after the reset time. The Coder, instead of switching provider itself, leaves its order to the poller (`codex-cli: build` on the story's issue), which has the provider list and, from AF, agy in its container. Only the Coder hands over; the Architect and the Reviewer wait until Codex is back, and who reviews meanwhile is decided separately.

## Why
- The loops build today and do not go through the poller, so AC1 alone does not stop the work from stopping when the quota ends. On 2026-12-21 the loops' reviewers waited inside Codex and spent 77 % of the tokens; the rule since then is that no role waits with a model running.
- The poller is the one place that runs a second provider (agy only in its container, AF).

## Acceptance criteria
- [ ] `role-loop.sh` and `gate.sh` are in the repo under `bin/local/` (secrets replaced by placeholders, the ntfy topic read from the environment).
- [ ] `bin/provider-local` (new, on `bin/provider-lib`): `provider_hit` cools Codex down after a failed run whose output shows a spent quota; `provider_hold` waits in the shell with no model, polling every `PROVIDER_WAIT_POLL` seconds, optionally for at most MAX seconds; `provider_alert` sends one message per kind and end time; `provider_handoff` posts the Coder's order for the poller once.
- [ ] The loops call these where they start Codex, and share the cooldown files with the poller.
- [ ] One alert when the quota is spent and one when it is back; never repeated for the same end time; a dead alert command stops nothing.
- [ ] The Coder with Codex cooling posts its order as a `codex-cli: build` comment with the `codex-cli` label and goes on to nothing else; the same story gets no second order.
- [ ] Architect and Reviewer: wait until Codex is back (no switch, no model call).
- [ ] The clock reading counts a calendar day, not 86 400 seconds, so a 23 or 25 hour day gives the right wait (AC1's review items N6 and N7).
- [ ] Tests in `tests/` with a fake `codex`, `gh` and alert command, run on macOS (`date` GNU and BSD forms); `bin/watch` still lists a stalled order.

## Out of scope
agy (AF), Claude as a build provider (costs money, not approved), who reviews while Codex is out (separate decision), the other review items of AC1 (N3, N8, in `backlog/forslag-ac1-granskningsrester.md`).
