---
id: rulebook-AC2
title: "Rulebook story. v0.8.39: the local role loops wait without a model when Codex's quota is spent, and the Coder hands its order to the poller"
repo: conwad-lab/agent-team (main)
---

Rulebook story. Draft, not yet planned in detail.

Lives in `backlog/` of agent-team. Follows AC1 (v0.8.38, `bin/provider-lib`). Decided by the Coordinator 2026-12-21.

## Outcome
When Codex's quota is spent, the local loops on the Mac mini (`role-loop.sh`, `gate.sh`) stop calling Codex, wait in the shell with no model running, alert once, and carry on by themselves after the reset time. The Coder, instead of switching provider itself, leaves its order to the poller (`codex-cli: build` on the issue), which has the provider list and, from AF, agy in its container. Only the Coder starts with this; the other roles wait until Codex is back, and who reviews meanwhile is decided separately.

## Why
- The loops are what builds today and they do not go through the poller, so AC1 alone does not stop the work from stopping when the quota ends. 2026-12-21: the loops' reviewers waited inside Codex and spent 77 % of the tokens; the rule since then is that no role waits with a model running.
- The poller is the one place that runs a second provider (agy only in its container, AF).

## Acceptance criteria (to be settled in the plan)
- [ ] `role-loop.sh` and `gate.sh` are in the repo (first step, from the Mac mini by the Operatör; the Builder cannot read them from the cloud).
- [ ] The loops source `bin/provider-lib` and use `provider_quota`, `provider_cool` and `provider_pick` for Codex: a failed run whose output shows a spent quota cools Codex down, the loop's shell sleeps (no model) until the end time and checks again every few minutes.
- [ ] One alert (ntfy, as the loops' watchdog does) when the quota is spent and one when it is back; not repeated while the same end time stands.
- [ ] The Coder, when Codex is cooling, posts its order as a `codex-cli: build` comment on the story's issue and goes on to nothing else; the poller takes it. No order is posted twice for the same story.
- [ ] Architect and Reviewer: wait until Codex is back (no switch, no model call).
- [ ] Tests in `tests/` with a fake `codex`; `bin/watch` still lists a stalled order.

## Out of scope
agy (AF), Claude as a build provider (costs money, not approved), who reviews while Codex is out (separate decision).
