---
id: rulebook-AF1
verdict: plan
---

# Plan AF1 (v0.8.41): agy builds in the poller's container when Codex's quota is spent

Story: `backlog/story-AF1-agy-leverantor-i-containern.md`. Repo conwad-lab/agent-team, base main 1888672. Branch `rulebook/v0.8.41-agy-provider`. Built directly by the Builder thread (Rulebook story, scripts the Mac mini runs).

## Approach
- `bin/provider-lib` learns the name `agy`, its quota row, the reset span (`Resets in <span>`, next to Codex's `try again at <time>`) and `provider_usage_left`. Nothing changes for `codex`.
- `bin/codex-cli-poll` gets the run: `box_agy_args` builds the same `docker run` as Codex's (`box_args`: non-root, no capabilities, limits, image by id, the tree at `/work`) with one more mount, a per-run copy of `AGY_HOME` at `/home/codex/.gemini`. In the container a one-line wrapper runs the install command, reads the prompt from stdin and puts agy's JSON between two marker lines, with the tail of its stderr after them; the host reads the result out of the run's own output file (a file docker writes on the host), never a file the container wrote.
- `run_provider agy` turns that into what the chain already understands: `CRC`, `OUT`, the last message in `$LAST`. The switch from Codex is AC1's `provider_chain`, unchanged.
- `provider_precheck_agy` (the hook AC1 left in `provider_pick`) reads `agy usage` through `agy_side`: a short container of its own on an empty `/work`, with its own copy of the sign-in, stopped after 90 s. The reading is kept 15 minutes in `WORK_DIR/.provider-usage.agy`.
- The config check stops the poller (exit 2) when agy is listed outside container mode or with a sign-in directory that is the host's own. That is the whole of "never on the host": there is one way to start agy, `box_agy_args`, and it needs `BOX=1`.
- `bin/codex-cli-install --agy` and `bin/codex-cli-poll --agy-check` are the trial. Neither edits `BUILD_PROVIDERS`.
- The mark `Built-by: agy (<model>)` goes on its own line in the commit message and the PR body; `bin/model-review` and `agent-team-merge.yml` already refuse a Gemini review on that line, so no workflow changes.

## Estimate
size: M
risk: human-merge
files: 12
codex-rounds: 0
builder: claude — Rulebook story that changes scripts the Mac mini runs
codex-model: —
model: strongest — guard paths, a new wall

## Files
May touch: `bin/provider-lib`, `bin/provider-local`, `bin/codex-cli-poll`, `bin/codex-cli-install`, `assets/codex-cli/Dockerfile`, `assets/codex-cli/codex-cli.env.example`, `tests/provider.test.sh`, `tests/provider-local.test.sh`, `tests/codex-cli.test.sh`, `team/CODEX-CLI.md`, `team/WHY.md`, `assets/cloud/project-instructions.md` (version line), `backlog/`.

## What is known about agy, and from where
- Flags, `agy usage`, `agy login --no-browser`, `agy login --status`, `--output-format json`, `--print-timeout`, `--mode`, `--dangerously-skip-permissions`: antigravity.google/docs/cli/reference (read 2026-12-24).
- JSON result with `status: "SUCCESS"`, `response`; the quota line `error: Individual quota reached. … Resets in 31h0m14s.`, exit 3; the Linux installer `curl -fsSL https://antigravity.google/cli/install.sh | bash` into `~/.local/bin`: a third-party write-up (replicas.dev), and the project's own trial of 2026-12-21 for SUCCESS and `agy usage` in per cent.
- Sign-in on Linux goes to the keyring; without one, `GEMINI_FORCE_FILE_STORAGE=true` (with `TZ=UTC`) is the reported way to keep it in a file under `~/.gemini/antigravity-cli/`: an issue report against agy 1.0.0 and a server guide, not Google's own page. This is the part the trial settles.

## Risks
- **The sign-in in the container is not tried.** Everything is off until `--agy-check` is green on the host. If file storage does not work on the installed version, the check says "NOT signed in" and nothing else changes.
- **A copied sign-in may not refresh.** A run's copy dies with the run, so a rotated refresh token would make later runs fail on sign-in. The Operatör's step 4 (the check again a day later) is there for this. If it fails, the fix is a later story (write the refreshed file back under a lock), not a mount of the real directory.
- **`agy usage`'s wording is only known as "a line with Remaining and a percentage".** Unreadable means agy is not called, so a changed format fails closed, and `--agy-check` shows the raw text and what was read.
- **`AGY_FLAGS`.** Whether `--mode accept-edits` and `--dangerously-skip-permissions` go together on the installed version is not tried; the flags are a config value for that reason, checked word by word, and the flags that would change the model, the output or the mounts are refused.
- **No stall watch for agy** (one JSON at the end): its own `--print-timeout` (20 min) and the run limit stop it.
- **Prompt injection, as for Codex in a container:** what is inside is the repo's files and the copy of the Google sign-in.

## Proof
`tests/codex-cli.test.sh` — `bash tests/codex-cli.test.sh`; `tests/provider.test.sh` — `bash tests/provider.test.sh`; `tests/provider-local.test.sh` — `bash tests/provider-local.test.sh`.

## Operatör (after merge)
The story's § Operatör: the trial on the Mac mini, five steps, the last one switches agy on.
