---
id: rulebook-AO
verdict: plan
---

# Plan AO (v0.8.27): Codex stays offline, the poller's gates run

Story: `backlog/story-AO-codex-kor-inte-npm-ci.md`. Branch `rulebook/v0.8.27-offline-codex`.

## Estimate
size: S
risk: human-merge (`bin/codex-cli-poll`, `team/CODEX-CLI.md` are Guard paths)
files: 7
builder: claude (rulebook story, urgent)
model: light

## Files
`bin/codex-cli-poll`, `team/CODEX-CLI.md`, `team/templates/codex.md`, `team/WHY.md`, `assets/cloud/project-instructions.md`, `tests/codex-cli.test.sh`, backlog story and plan.

## Approach
1. Prompt: replace "network access" in the Hinder line with an offline paragraph.
2. After the Hinder line is read, split on `;`; if every item matches the network/test-run pattern, `BLOCKED=0` and the Hinder note says why.
3. Order footer in `templates/codex.md`; [K3]/[K10] text.

## Tests
`bash tests/codex-cli.test.sh` (129 pass); `wc -w team/CLOUD.md` unchanged.
