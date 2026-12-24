---
id: rulebook-AC1
title: "Rulebook story. v0.8.38: the host poller moves a build to the next provider, or waits, when the quota is spent"
repo: conwad-lab/agent-team (main)
---

Rulebook story.

Lives in `backlog/` of agent-team (the repo has no `.team/`). Patch version v0.8.38, base main 058412c (v0.8.34, story AV). Rewrite of story AC (2026-11-29, v0.8.25), which was written before the local role loops (`role-loop.sh`, `gate.sh` on the Mac mini), before container mode and before the real Codex quota line was known. AC is split in two: AC1 is the layer and the poller (this story); AC2 is the local loops (`story-AC2-...`). AF (agy) comes after AC2. Decided by the Coordinator 2026-12-21.

## Outcome
When Codex's quota is spent, `bin/codex-cli-poll` does not bounce the order. It cools the provider down until the reset time Codex names, goes on with the next provider in `BUILD_PROVIDERS` in the same claim, and when none is left it withdraws the claim and posts one `waiting` comment; a later tick takes the order when a provider is back. The default list is `codex` alone, so today the poller waits.

## Why
- 2026-12-21 the Codex Plus quota was spent by the loops; AC's plan waited for an ISO time and would never have matched Codex's real line, `ERROR: You’ve hit your usage limit. ... try again at Dec 22nd, 2026 12:21 AM.` (typographic apostrophe, exit code 1; sometimes only `try again at 7:32 PM.`).
- Today a spent quota inside `codex exec` ends as `bounce "codex exited 1"`, which tells the Builder the order was wrong.
- The same lib is what AC2 (local loops) and AF (agy as the next provider) use, so quota is read in one place.

## Signal
The next time Codex's quota is spent while an order is open: the issue gets one `codex-cli: waiting, all providers out until <time>` comment and no bounce, and the poller takes the order by itself after that time. Baseline: a `bounced: codex exited 1` outcome.

## Acceptance criteria
- [x] `bin/provider-lib` (Bash 3.2): `provider_known`, `provider_pick LIST` (skips cooling providers and any whose `provider_precheck_<name>` says spent), `provider_quota NAME OUTFILE`, `provider_cool`, `provider_ok`, `provider_earliest`, `provider_chain LIST RUNFN RESETFN` (one try per provider, next on quota).
- [x] Codex quota recognised on a failed run that was not stopped by the time limit or stall: `hit your usage limit` and the other quota phrases; the same words in a run that finished are ignored.
- [x] The reset time is read from `try again at <Mon D[st|nd|rd|th], YYYY H:MM AM|PM>` and from `try again at H:MM AM|PM` (local time, a passed time of day means tomorrow); both are test cases. Without a usable time: `PROVIDER_COOLDOWN_MIN` (default 60), doubled for each hit in a row, at most 360; the history survives the cooldown's expiry.
- [x] A provider in cooldown is never called; when every provider is cooling, a tick takes no order.
- [x] Works on the host and in container mode (the tree goes back to its start by `git reset` or a fresh export), also in a fix round (all out: a bounce that keeps the work).
- [x] All out during a run: worktree and branch removed, claim withdrawn, one `waiting` comment (not repeated for the same time), no bounce.
- [x] The outcome comment names `provider: <name>` and, after a switch, `switched from <name>: quota`.
- [x] `BUILD_PROVIDERS` and `PROVIDER_COOLDOWN_MIN` in the env example and the installer (kept on a re-run); an unknown name stops the poller with exit 2.
- [x] `team/CODEX-CLI.md` § Providers; `team/WHY.md` [V1]–[V3]; `team/CLAUDE-API.md` one pointer line; `team/CLOUD.md` untouched (3 344 words).
- [x] `tests/provider.test.sh` (new), cases in `tests/codex-cli.test.sh`, all `tests/*.test.sh` green. Version v0.8.38.

## Merge
Follows today's rule (v0.8.33 `agreed`): merge on agreement between Judge and Codex, no card. The PR touches guard paths (`bin/codex-cli-poll`, `bin/codex-cli-install`, `team/CODEX-CLI.md`), which are Human-merge paths in the settings and make the Judge say so; the Coordinator decides whether that needs a card.

## Operatör
After merge: `cd ~/agent-team-builds/agent-team && git pull && bin/codex-cli-install` on the Mac mini (keeps all values, adds the two keys). Nothing is installed by this story.

## Out of scope
- **A Claude backend for builds** (the API costs money; not approved) and the shared budget lock it needs: a later story only if Conny approves paying.
- **AC2:** the local loops. **AF:** agy as the next provider (pre-check with `agy usage`, run in the poller's container only). **AE:** the same layer for Judge and planner. **AG:** Mistral.
- Switching cloud Builder and Judge threads; `@codex review` on GitHub.

## Log
- 2026-11-29: written as AC on Conny's "ja" (thread "Byt leverantör automatiskt när kvoten tar slut").
- 2026-12-21: split into AC1 and AC2 and rewritten after the local loops, container mode and Codex's real quota line; AC1 built in the same thread.
