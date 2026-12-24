---
id: rulebook-AX
verdict: plan
---

# Plan AX (v0.8.37): fewer manual approvals

Story: `backlog/story-AX-farre-manuella-godkannanden.md`. Base main, branch `rulebook/v0.8.37-fewer-approvals`.

## Estimate
size: S
risk: human-merge (`.github/` workflow copy, red zones in `team/CLOUD.md`). Codex is out until 2026-12-26 22:49.
files: 9
builder: claude (Rulebook story)
model: standard

## Approach
1. `agent-team-merge.yml` job `merge` (both copies): read the card line before the head check; a head that is not the pinned sha passes only under a card line, same repo, `compare` `ahead`, and an identical own diff (`compare` base...sha vs base...head: filename, status, previous name, blob sha, patch); merge the head, say which sha the yes named.
2. `team/CLOUD.md` [D4] [D5] [H6], with words cut elsewhere so the file stays at or under main's count.
3. `team/SETUP.md` Merge workflow and Model review, `team/WHY.md`, project instructions version.
4. Tests in `tests/agent-team-merge.test.sh`.

## Plan attack
Expected points: a patch-less file blocks a stale yes (answer: by design, a new card); main touching the PR's own files needs a new card (answer: by design, conservative); `own` compares against the current base tip, whose merge base moves (answer: both ends are computed from GitHub's own three-dot diff, so each is the PR's change against its base at that head).
