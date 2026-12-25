---
id: rulebook-AF1b
title: "Rulebook story. v0.8.43: the push guard sees a Google token that starts a line, gh's sign-in is no AGY_HOME, and a run that has ended is not called stalled"
repo: conwad-lab/agent-team (main)
---

Rulebook story.

Rests from #98 (story AF1): the Judge's nits N6 and N7 (review 6501147032), and test 143 in `tests/codex-cli.test.sh`, sometimes red on the Mac mini. Ordered by Conny's night order of 2026-12-24 (cmsg_016Rw4YNn4Cnv18u3K3Ttc769uYJ7wqj7fWmCFwxzTkti7), part 3. Patch version v0.8.43, base main af78b7f. agy stays off.

## Outcome
Two gaps in the walls around agy are closed before anyone switches it on, and `tests/codex-cli.test.sh` no longer goes red by chance on "stall beside a busy run".

## Why
- **N6.** The guard reads a diff, so a Google refresh token alone at the start of a line has `+` before it, and the shape check took `+` for a piece of base64. The token was pushed unless the same value also stood in `AGY_HOME`.
- **N7.** `~/.config/gh` holds gh's GitHub sign-in and was accepted as `AGY_HOME`, so it would have been copied into the container.
- **Test 143** had two causes, and 142 beside it a third:
  1. **A fault in the poller.** The watch sleeps `POLL_SEC`, then judges silence, and did not ask again whether the run was still alive. A run that wrote its last output, ended during that sleep and was past `STALL_SEC` at the next look was called stalled and its work thrown away. In the test that is the busy run ending right after `release`. In production (10 s polls, 10 min stall limit) it takes a run that is silent for close to ten minutes and then ends: rare, but a finished build is lost.
  2. **The test's busy run was too slow.** It wrote once a second, and the poller counts whole seconds, so at `STALL_SEC=2` a silence of just over one second could count as two.
  3. **142:** the fake codex read its mode after it had shown that it had started. The test changed the mode in between, and the run that should be silent became a busy one.

## Acceptance criteria
- [x] A refresh token alone on a line in a built file is stopped by the push guard; `1//` inside base64 still is not (an integrity line, eight real lock and certificate files).
- [x] `~/.config/gh`, anything under it, a link to it and another casing of it are refused, by the poller's check and the installer's (`new`); `~/.config/gh-agy` is not. Nothing refused before is accepted now.
- [x] A run that is silent at one look and has ended before the next is `done`; a run still alive and silent is still bounced as stalled. The time limit is unchanged.
- [x] The new checks fail on main's scripts and pass here.
- [x] All `tests/*.test.sh` green on Linux (`codex-cli` run by itself, see Out of scope). The new check before it makes 142 and 143 now 143 and 144.
- [ ] `tests/codex-cli.test.sh` green on macOS: **not run there**. The causes were found and reproduced on Linux.

## Signal
`tests/codex-cli.test.sh` on the Mac mini: "stall beside a busy run" green in five runs in a row. Baseline: has gone both ways on the same code.

## Merge
Guard paths (`bin/codex-cli-poll`, `bin/provider-lib`, `team/CODEX-CLI.md`): not a green rule change; Judge and a clean review.

## Operatör (after merge, at the Mac mini)
`cd ~/agent-team-builds/agent-team && git pull`

## Out of scope
- Other sign-ins under `~/.config` (for example `gcloud`). A list of names never ends; allowing only `~/.config/agent-team/…` there would, but it refuses paths that are accepted and tested today.
- "hanging test: bounced at the time limit" looks for any `sleep 30` on the whole machine, so it goes red when `models`, `runner-install` or `tools-update` runs beside it. Run `codex-cli` by itself.
- The rest of `backlog/forslag-ac2-granskningsrester.md`; the agy trial.

## Log
- 2026-12-25: written and built as a local patch in the thread "Förbered agent-teams små rättningar"; nothing pushed (as v0.8.42).
- 2026-12-25: renumbered to v0.8.43, because #99 (story BB) already holds v0.8.42; pushed as a pull request.
