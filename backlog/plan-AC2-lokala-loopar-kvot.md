---
id: rulebook-AC2
verdict: plan
---

# Plan AC2 (v0.8.39): the local loops wait without a model when the quota is spent

Story: `backlog/story-AC2-lokala-loopar-kvot.md`. Repo conwad-lab/agent-team, base main 63a3147. Branch `rulebook/v0.8.39-local-loops-quota`. Built directly by the Builder thread (Rulebook story, a script the Mac mini runs).

## Approach
- `bin/provider-local` is sourced by the loops next to `bin/provider-lib` and holds `provider_hit NAME OUTFILE`, `provider_hold NAME [MAX]`, `provider_alert NAME KIND END MSG` and `provider_notify_back NAME`. An alert is a marker directory per kind and end time, made with `mkdir` (atomic), so of many loops that wake together exactly one sends; every loop round calls `provider_notify_back`, so "quota is back" is sent even when no loop was waiting at that moment. Only function definitions. The injection points are `PROVIDER_ALERT_CMD`, `PROVIDER_SLEEP`, `PROVIDER_GH` and `PROVIDER_NOW`, so every test runs without a network, a real wait or a real clock.
- The cooldown files are the poller's (`WORK_DIR/.provider-out.codex`), so one quota is one fact for the poller and the loops.
- `provider_parse_clock` reads a time of day on a calendar date (today's, yesterday's and tomorrow's date from noon plus or minus a day), not as 86 400-second days.
- The loops (`bin/local/role-loop.sh`, `bin/local/gate.sh`, added from the Mac mini with the git identity and the ntfy sender read from the environment; `gate.sh` is unchanged) call `provider_hit` after a failed Codex run and `provider_hold` before starting one.
- The Coder's hand-over of its story to the poller is not built here (judge review of the first draft, M1–M3, S1–S2: with `codex` as the only provider it builds the story twice when the quota is back). It moves to AF with its requirements in `backlog/forslag-af-overlamning-coder.md`.

## Estimate
size: M
risk: human-merge
files: 12
codex-rounds: 2
builder: claude, Rulebook story that changes scripts the Mac mini runs
model: strongest

## Files
May touch: `bin/provider-lib`, `bin/provider-local`, `bin/local/role-loop.sh`, `bin/local/gate.sh`, `tests/provider.test.sh`, `tests/provider-local.test.sh`, `tests/local-loop.test.sh`, `team/CODEX-CLI.md`, `team/WHY.md`, `AGENTS.md` (Guard paths), `assets/cloud/project-instructions.md` (version line), `backlog/`.

## Risks
- The wait is a `sleep` in a shell, so a loop's own watchdog must not read it as a stall. The hold returns after at most MAX seconds when given one, so a loop can keep its heartbeat.
- Many loops alerting at once: the `mkdir` marker lets exactly one through (tested with six parallel loops).
- Reading a time of day around a clock change: tested in Europe/Stockholm on both change days.

## Proof
`tests/provider-local.test.sh` — `bash tests/provider-local.test.sh`; `tests/local-loop.test.sh` — `bash tests/local-loop.test.sh`; `tests/provider.test.sh` — `bash tests/provider.test.sh`.

## Operatör (after merge)
On the Mac mini: `cd ~/agent-team-builds/agent-team && git pull`; copy `bin/local/role-loop.sh` and `bin/local/gate.sh` over `~/agent-team-builds/local/bin/` (the loops run those copies); give each loop job `LOOP_GIT_NAME` and `LOOP_GIT_EMAIL` in its environment (the old scripts had them in the file); update the rulebook pin in each loop's clone so `bin/provider-local` is there. The loops take the new scripts on their next start.
