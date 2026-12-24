---
id: rulebook-AC1
verdict: plan
---

# Plan AC1 (v0.8.38): the poller moves on when a provider's quota is spent

Story: `backlog/story-AC1-leverantorslager-bygga.md`. Repo conwad-lab/agent-team, base main 058412c. Branch `rulebook/v0.8.35-provider-quota-switch`. Built directly by the Builder thread (Rulebook story, a poller change that the host runs), as the PR's plan.

## Approach
- `bin/provider-lib` is sourced by the poller and holds everything about quota: the list, the pattern per backend, the clock parsing, the cooldown files under `WORK_DIR`. Only function definitions.
- In the poller, `run_codex_once` stays as it is. `run_build` wraps it in `provider_chain`; `run_provider NAME` is the one place that maps a name to a run; `reset_tree` puts the tree back at the start (host: `git reset --hard`, `git clean -fdq`; container: a fresh export of the tree), so the same code serves both modes.
- Before a build the guards are unchanged; after the chain the Hinder line, Test before commit, Proof, diff guard and token scan run once, on the provider that finished.
- All out is `wait_out`: one deduplicated comment, cleanup like `finish` without an outcome, then the existing `withdraw`. A tick takes no order at all while every provider is cooling.
- Only `codex` can run. A second backend is a name in `provider_known`, a row in `provider_quota`, a branch in `run_provider`, and an optional `provider_precheck_<name>` (story AF).

## Estimate
size: M
risk: human-merge
files: 12
codex-rounds: 3
builder: claude — Rulebook story that changes the poller
model: strongest

## Baseline
`wc -w team/CLOUD.md` = 3 344 at 058412c. `tests/*.test.sh`: 14 files, all green. `bin/provider-lib` did not exist.

## Files
`bin/provider-lib` (new), `bin/codex-cli-poll`, `bin/codex-cli-install`, `assets/codex-cli/codex-cli.env.example`, `team/CODEX-CLI.md`, `team/CLAUDE-API.md`, `team/WHY.md`, `tests/provider.test.sh` (new), `tests/codex-cli.test.sh`, `assets/cloud/project-instructions.md`, `backlog/` (AC renamed AC1, AC2 added).

## Tests
`bash tests/provider.test.sh`, `bash tests/codex-cli.test.sh`, then all `tests/*.test.sh`. Not tested on a real Mac (BSD `date -j`, bash 3.2, the real Codex): the Operatör runs the install line and `bin/codex-cli-poll --dry-run`.

## Risks
- The reset time is read as the host's local time; a wrong time zone on the host shifts the wake-up, and the waiting comment shows it in UTC.
- A quota phrase in a failed run that is not a quota is misread as one: the cooldown is then the output's time or an hour, and the order waits instead of bouncing. Only an `ERROR:` line near the end of the output counts, so a build's test output that prints a 429 or a rate limit is not read as a quota.
- Fix rounds in container mode use the same chain; a quota in a fix round ends in a bounce that keeps the work.
