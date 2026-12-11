---
id: rulebook-AO
title: "Rulebook story. v0.8.27: Codex runs offline and does not run npm ci or the tests; a network-only Hinder does not block"
repo: conwad-lab/agent-team (main)
---

Rulebook story.

## Outcome
An Astra/Sol order in an npm repo ends `done` with the poller's own **Test before commit** result, not `blocked` because Codex tried `npm ci` in the offline sandbox.

## Why
2026-12-11, mondmodel #1032: the order said "Test before commit: `npm ci` …". Codex ran `npm ci` in its sandbox, which has no network on purpose ([K5]), wrote a Hinder, and the poller then skipped its own **Test before commit** (it runs only when Hinder is `inga`). Every Astra order in an npm repo would end `blocked`.

## Signal
`bash tests/codex-cli.test.sh`: an order whose Codex run ends `Hinder: npm ci needs network …` is `done` with `Test before commit: green`. Baseline: `blocked`.

## Acceptance criteria
- [x] The poller's prompt tells Codex it is offline, must not run `npm ci`, `npm install`, the tests or **Test before commit**, and that being unable to is no Hinder item.
- [x] A Hinder whose every `;`-separated item only names network/registry/npm/offline or a test that could not run is treated as no obstacle; **Test before commit** and the Proof then decide. One other item still blocks. The network is not opened in the sandbox.
- [x] `templates/codex.md` order footer says the poller runs the gates. `CODEX-CLI.md` [K3] and `WHY.md` [K10] updated; version v0.8.27; `CLOUD.md` unchanged in length.
- [x] Tests in `tests/codex-cli.test.sh` (network-only → done, mixed → blocked, prompt text); all pass.

## Out of scope
Opening network in the sandbox; Node version on the host (npm 12 wants Node >= 22.22.2, the poller host has 22.21.1: a host setup note, not a rule).

## Log
- 2026-12-11: written and built in one pass (urgent, small), thread "Låt Astra bygga utan npm ci i sandlådan".
