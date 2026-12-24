---
id: rulebook-AZ
title: "Rulebook story. Job auto asks GitHub whether a path exists by type, so a directory such as .team no longer stops the run"
repo: conwad-lab/agent-team (main)
---

Rulebook story.

Found on dignify-your-craft (coordinator, 2026-12-24 09:39Z): `agent-team-auto` is red on #340, #342 and on main's head 9fe88c2 with `could not tell whether .team exists at main`. The same error was seen on relationsmodellen-site #119 and, fixed locally there by mondmodel #1104, on mondmodel.

## Outcome
Job `auto` no longer stops with `could not tell whether .team exists` in a repo that has a `.team/` directory, so `agreed` merges are not blocked by it (`has .team` is asked only for the `agreed` class).

## Rule
- `has()` in the merge workflow's job `auto` asked `gh api repos/<repo>/contents/<path> --jq .sha`. GitHub answers a directory with a JSON array, jq cannot index an array with `.sha`, gh exits non-zero with no `HTTP 404`, and `has()` stops the run. It now asks `--jq type`, which is valid for a file object, a submodule object and a directory array. `has()` returns 0 only for the JSON type `object` or `array`, returns 1 only for gh's own `gh: Not Found (HTTP 404)` line (a bad ref answers `No commit found for the ref (HTTP 404)` and stops the run), and stops on anything else. Job `merge`'s `.team` lookup matches the same line.
- Both copies of the workflow (`.github/workflows` and `assets/root/.github/workflows`) change identically. No rule text changes, so no WHY or CLOUD.md edit.

## Acceptance criteria
- [ ] tests/agent-team-merge.test.sh has a case where `.team` answers a JSON array and the `agreed` merge goes through; it fails on main and passes here.
- [ ] A directory counts as present (no approving review file: waits), a bad ref and a non-object, non-array answer stop the run.
- [ ] The whole test suite passes.
