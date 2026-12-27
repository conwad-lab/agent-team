---
id: rulebook-AF1b
verdict: plan
---

# Plan AF1b (v0.8.43): N6, N7 and test 143

Story: `backlog/story-AF1b-smarattningar.md`. Base main af78b7f, branch `rulebook/v0.8.43-af1b-small-fixes`.

## Estimate
size: S
risk: Guard paths. Two of the three changes only refuse more; the third lets a finished run through that was thrown away before, and it still meets every gate and the push guard.
files: 9
codex-rounds: 1
builder: claude — Rulebook story that changes scripts the Mac mini runs
codex-model: —
model: standard

## Files
May touch: `bin/codex-cli-poll`, `bin/provider-lib`, `tests/codex-cli.test.sh`, `tests/provider.test.sh`, `team/CODEX-CLI.md`, `assets/cloud/project-instructions.md` (version line), `backlog/`.

## Steps
1. `AGY_SHAPE_REFRESH`: one `+` or `-` at the start of a line counts as no character before `1//`. `redact` uses the same pattern and so redacts the same lines.
2. `provider_own_dir`: `.config/gh` joins the list of the host's own directories. `team/CODEX-CLI.md` § agy says so.
3. `run_codex_once`: the stall verdict needs the run to be alive (`kill -0`) after the sleep. Not the time limit's.
4. Tests: `leakline`; the gh paths; `quietend` (silent at one look, ended before the next); the busy run writes five lines a second; the fake codex reads its mode first.

## Risks
- **A false stop.** A wrapped base64 line that itself starts with `1//` and goes on for 20 characters without `+` or `/` is now taken for a token. By chance about one line in 500 000; the order bounces with the reason, nothing leaks.
- **A removed line counts too.** A diff that deletes a line starting with such a token is stopped, as it already was for a token in the middle of a line.
- **macOS is untested.**

## Proof
`tests/codex-cli.test.sh` — `bash tests/codex-cli.test.sh`; `tests/provider.test.sh` — `bash tests/provider.test.sh`.
