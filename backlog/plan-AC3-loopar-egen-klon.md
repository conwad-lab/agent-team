---
id: rulebook-AC3
verdict: plan
---

# Plan AC3 (v0.8.40): the local loops read the quota part from the host's own clone

Story: `backlog/story-AC3-loopar-egen-klon.md`. Repo conwad-lab/agent-team, base main d32e29b. Branch `rulebook/v0.8.40-loops-own-clone`. Built directly by the Builder thread (Rulebook story, a script the Mac mini runs).

## Approach
- `bin/local/role-loop.sh` tries two places in order, `LOOP_RULEBOOK` and the clone's pin. A place counts only when both files are readable there (`provider-local` sources the `provider-lib` next to it, so the two are never mixed) both parse, and a trial load in a subshell shows every function the loop needs (judge round 1, M1: a damaged `provider-lib` loaded without an error).
- One log line names the copy in use, one names each place that was not usable, and `quota stop: OFF` is logged when none was.
- Read once at loop start, as before: a `git pull` in the host's clone takes effect at the next loop restart.

## Estimate
size: S
risk: human-merge
files: 6
codex-rounds: 0
builder: claude, Rulebook story that changes a script the Mac mini runs
model: standard

## Files
May touch: `bin/local/role-loop.sh`, `tests/local-loop.test.sh`, `team/CODEX-CLI.md`, `assets/cloud/project-instructions.md` (version line), `backlog/`.

## Risks
- The host's clone is ahead of the pin, so the loops run a quota part the product repo has not pinned. Intended: the poller on the same host already runs from that clone.

## Proof
`tests/local-loop.test.sh` — `bash tests/local-loop.test.sh`.

## Operatör (after merge)
On the Mac mini: `cd ~/agent-team-builds/agent-team && git pull`; copy `bin/local/role-loop.sh` over `~/agent-team-builds/local/bin/role-loop.sh`; restart the loop jobs. Then every `~/agent-team-builds/local/logs/<loop>.log` holds a fresh `quota stop: on, read from …/agent-team-builds/agent-team`. No pin is raised in the loops' clones.
