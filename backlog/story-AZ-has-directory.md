---
id: rulebook-AZ
title: "Rulebook story. Job auto asks GitHub whether a path exists by type, so a directory such as .team no longer stops the run"
repo: conwad-lab/agent-team (main)
---

Rulebook story.

Found on dignify-your-craft (coordinator, 2026-12-24 09:39Z): `agent-team-auto` is red on #340, #342 and on main's head 9fe88c2 with `could not tell whether .team exists at main`. The same error was seen on relationsmodellen-site #119 and, fixed locally there by mondmodel #1104, on mondmodel.

## Outcome
Job `auto` no longer stops with `could not tell whether .team exists` in a repo that has a `.team/` directory, so `agreed` and `rules` merges are not blocked by it.

## Rule
- `has()` in the merge workflow's job `auto` asked `gh api repos/<repo>/contents/<path> --jq .sha`. GitHub answers a directory with a JSON array, jq cannot index an array with `.sha`, gh exits non-zero with no `HTTP 404`, and `has()` stops the run. It now asks `--jq type`, which is valid for a file object, a submodule object and a directory array. A path that is missing still answers `HTTP 404` and returns 1; any other failure still stops the run.
- Both copies of the workflow (`.github/workflows` and `assets/root/.github/workflows`) change identically. No rule text changes, so no WHY or CLOUD.md edit.

## Acceptance criteria
- [ ] tests/agent-team-merge.test.sh has a case where `.team` answers a JSON array and the `agreed` merge goes through; it fails on main and passes here.
- [ ] The whole test suite passes.
