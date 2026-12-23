---
id: rulebook-AW
verdict: plan
---

# Plan AW (v0.8.36): another model family's review stands in for Codex's

Story: `backlog/story-AW-granskare-annan-modellfamilj.md`. Base main, branch `rulebook/v0.8.36-gemini-reviewer`.

## Estimate
size: S
risk: human-merge (`.github/` workflow copy, walls text). Codex quota is out until 2026-12-26 22:49, so Codex cannot review this PR.
files: 11
builder: claude (Conny 2026-12-23: Claude builds directly)
model: standard

## Approach
1. Workflow step 5: after the Codex check, read receipt comments (`gemini` or `claude` marker), filter by admin-set login, sha prefix, family not the builder's, not the PR author; findings block; a clean one sets done and clears failed/running.
2. Wake the job on a receipt comment from the reviewer logins.
3. `team/SETUP.md` § Model review, `CLOUD.md` [J10] (c), `WHY.md` [J11], `bin/model-review`, version v0.8.36.
4. Tests in `tests/agent-team-merge.test.sh` (13 cases).

## Plan attack
Expected points: Builder can omit `Built-by` (answer: the receipt login is admin-set and the sample [R13] covers it); job `merge` unchanged (answer: out of scope).
