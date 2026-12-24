---
id: rulebook-AZ
verdict: plan
---

# Plan AZ: `has()` for a directory

Story: `backlog/story-AZ-has-directory.md`. Base main, branch `rulebook/az-has-directory`.

## Estimate
size: XS
risk: the merge workflow is a Guard path, so this is not a green rule change; it merges on agreement (Judge plus a clean review).

## Steps
1. `agent-team-merge.yml` (both copies), job `auto`, `has()`: `--jq .sha` becomes `--jq type`.
2. `tests/agent-team-merge.test.sh`: one case, `.team` as a JSON array, `agreed` merges.
