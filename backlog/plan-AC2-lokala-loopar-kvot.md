---
id: rulebook-AC2
verdict: plan
---

# Plan AC2 (v0.8.39): the local loops wait without a model when the quota is spent

Story: `backlog/story-AC2-lokala-loopar-kvot.md`. Repo conwad-lab/agent-team, base main 63a3147. Branch `rulebook/v0.8.39-local-loops-quota`. Built directly by the Builder thread (Rulebook story, a script the Mac mini runs).

## Approach
- `bin/provider-local` is sourced by the loops next to `bin/provider-lib` and holds four functions: `provider_hit NAME OUTFILE`, `provider_hold NAME [MAX]`, `provider_alert`, `provider_handoff REPO ISSUE ORDERFILE`. Only function definitions. The injection points are `PROVIDER_ALERT_CMD`, `PROVIDER_SLEEP`, `PROVIDER_GH` and `PROVIDER_NOW`, so every test runs without a network, a real wait or a real clock.
- The cooldown files are the poller's (`WORK_DIR/.provider-out.codex`), so one quota is one fact for the poller and the loops.
- `provider_parse_clock` reads a time of day on a calendar date (today's, yesterday's and tomorrow's date from noon plus or minus a day), not as 86 400-second days.
- The loops (`bin/local/role-loop.sh`, `bin/local/gate.sh`, added from the Mac mini) call `provider_hit` after a failed Codex run and `provider_hold` before starting one; the Coder's loop calls `provider_handoff` instead of waiting when Codex is cooling.

## Estimate
size: M
risk: human-merge
files: 12
codex-rounds: 2
builder: claude, Rulebook story that changes scripts the Mac mini runs
model: strongest

## Files
May touch: `bin/provider-lib`, `bin/provider-local`, `bin/local/role-loop.sh`, `bin/local/gate.sh`, `tests/provider.test.sh`, `tests/provider-local.test.sh`, `team/CODEX-CLI.md`, `team/WHY.md`, `AGENTS.md` (Guard paths), `assets/cloud/project-instructions.md` (version line), `backlog/`.

## Risks
- The wait is a `sleep` in a shell, so a loop's own watchdog must not read it as a stall. The hold returns after at most MAX seconds when given one, so a loop can keep its heartbeat.
- A handed-over order posted twice: the check reads the newest `codex-cli:` comment and keeps a marker per issue and order text.
- Reading a time of day around a clock change: tested in Europe/Stockholm on both change days.

## Proof
`tests/provider-local.test.sh` — `bash tests/provider-local.test.sh`; `tests/provider.test.sh` — `bash tests/provider.test.sh`.

## Operatör (after merge)
On the Mac mini: `cd ~/agent-team-builds/agent-team && git pull`, then the loops pick the new scripts up on their next start.
