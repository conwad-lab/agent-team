---
id: rulebook-AP
verdict: plan
---

# Plan AP (v0.8.29): a reading list for the Codex attacker

Story: `backlog/story-AP-attackerlista.md`. Branch `rulebook/v0.8.29-attacker-list`.

## Estimate
size: S
risk: human-merge (rulebook story)
files: 6
builder: claude (rulebook story)
model: light

## Files
`team/TEAM.md`, `team/READING.md`, `tests/reading.test.sh`, `assets/cloud/project-instructions.md`, backlog story and plan.

## Approach
1. New `TEAM.md` section `## If you attack a PR` (the local launcher wording stays in `## If you are Codex`, which a cloud list cannot hold: `bin/reading` rejects `launcher` in cloud start text).
2. New `READING.md` list `## cloud attacker`; `bin/reading` needs no change (no WHY.md rule binds `attacker`).
3. Test: the list is in the loop that checks start totals.
4. Check: `bin/reading attacker cloud` rc 0, all `tests/*.test.sh` pass.

## Risks
- Product repos pinned at 26c1cb4 lack the list until they move to the merge commit; the open pin bumps move there before they are marked ready.
