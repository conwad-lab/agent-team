---
id: rulebook-AW
verdict: plan
---

# Plan AW (v0.8.36): another model family's review stands in for Codex's

Story: `backlog/story-AW-granskare-annan-modellfamilj.md`. Base main, branch `rulebook/v0.8.36-gemini-reviewer`.

## Estimate
size: S
risk: human-merge (`.github/` workflow copy, walls text). Codex quota is out until 2026-12-26 22:49, so Codex cannot review this PR.
files: 12
builder: claude (Conny 2026-12-23: Claude builds directly)
model: standard

## Approach
1. Workflow step 5: after the Codex check, read receipt comments (`gemini` or `claude` marker), filter by admin-set login, sha prefix, run id (dispatch on the default branch), not the PR author, not a Gemini build; findings block; a clean one sets done and clears failed/running.
2. Wake the job on a receipt comment from the reviewer logins.
3. `agent-team-model-review.yml` posts the receipt as github-actions[bot]; `bin/model-review` runs agy on the host and dispatches it.
4. `team/SETUP.md` § Model review, `CLOUD.md` [J10] (c), `WHY.md` [J11], `bin/model-review`, version v0.8.36.
5. Tests in `tests/agent-team-merge.test.sh`.

## Plan attack
Expected points: Builder can omit `Built-by` (answer: the receipt login is admin-set and the sample [R13] covers it); job `merge` unchanged (answer: out of scope).
