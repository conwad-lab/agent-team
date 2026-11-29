---
id: rulebook-AD
verdict: plan
---

# Plan AD (v0.8.26): `feat/NNNx-slug` is a valid branch

Story: `backlog/story-AD-grennamn-med-bokstav.md`. Repo conwad-lab/agent-team, base main (after v0.8.24 or later). Branch `rulebook/v0.8.26-branch-letter`.

## Approach
Widen one regex in the poller, make the watch and status pair `feat/NNNx-*` with story NNN, add tests. No new rule, one WHY line.

## Estimate
size: S
risk: human-merge
files: 8
codex-rounds: 2
builder: codex-cli — same reason as AC; the work order is exact
codex-model: sol — S, one regex and its mirrors
model: light — the Claude thread only starts the order

## Baseline
`wc -w team/CLOUD.md` at start; all `tests/*.test.sh` green. `grep -n 'feat/\[0-9\]{3}' bin/codex-cli-poll` = line 354.

## Files
- `bin/codex-cli-poll`: the branch regex
- `bin/watch`, `bin/status`: pair `feat/NNNx-*` with story NNN
- `tests/codex-cli.test.sh`, `tests/watch.test.sh`
- `team/CODEX-CLI.md`, `team/templates/workorder.md`: the pattern text
- `team/WHY.md`: one line; `assets/cloud/project-instructions.md`: version

## Work order
```
Goal: a build or fix order with `Branch: feat/001a-x` is accepted by bin/codex-cli-poll and bin/watch and bin/status count such a branch as story 001's.
May touch:
bin/codex-cli-poll
bin/watch
bin/status
tests/codex-cli.test.sh
tests/watch.test.sh
team/CODEX-CLI.md
team/templates/workorder.md
team/WHY.md
assets/cloud/project-instructions.md
Steps:
1. bin/codex-cli-poll: change `^feat/[0-9]{3}-[a-z0-9][a-z0-9-]*$` to `^feat/[0-9]{3}[a-z]?-[a-z0-9][a-z0-9-]*$` (line ~354) and update the bounce text to `feat/NNN[a-z]?-slug`. Check the fix-comment prefix at line ~448 (`cut -d- -f1`): it yields `001a`, keep.
2. bin/watch: where a story's branches are matched (the awk `index($7, "feat/" id "-") == 1` near line 378, the `grep -E "^feat/${id}-"` near line 381, and the awk that derives an id from a branch near line 372, `/^feat\/[0-9][0-9][0-9]-/`), accept an optional single lowercase letter after the three digits and keep the three digits as the id. A PR title still pairs only on `NNN:`.
3. bin/status: the two places that match `origin/feat/${id}-*` and `feat/${id}-` (lines ~76 and ~88) accept `feat/${id}-*` and `feat/${id}[a-z]-*`.
4. tests/codex-cli.test.sh: copy the existing `feat/001-x` build case with `Branch: feat/001a-x` (accepted, branch pushed, PR head `feat/001a-x`) and two bounce cases (`feat/001ab-x`, `feat/01a-x`). tests/watch.test.sh: a fixture branch `feat/020a-thing` shows under story 020 as building.
5. team/CODEX-CLI.md and team/templates/workorder.md: wherever the pattern `feat/NNN-slug` is given as the required form, write `feat/NNN[a-z]?-slug`. team/WHY.md: one line under [K1]: the pattern, 2026-11-29 mondmodel `feat/112a-…` bounced, still needed if the poller validates branch names — kept. Version line v0.8.26 (if main is past it, one higher than main's).
Proof: tests/codex-cli.test.sh — bash tests/codex-cli.test.sh && bash tests/watch.test.sh
Must not: commit or push; touch any file not under May touch; add dependencies; change existing tests to make them pass; widen the regex beyond one lowercase letter; touch team/CLOUD.md
```

## Tests
All `tests/*.test.sh` pass; `wc -w team/CLOUD.md` unchanged.

## Out of scope
See the story.

## Plan attack
Rulebook story: Codex attacks the plan and the diff together on the PR.
