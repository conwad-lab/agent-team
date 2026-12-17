---
id: rulebook-AU
verdict: plan
---

# Plan AU (v0.8.33): merge on agreement everywhere

Story: `backlog/story-AU-merge-pa-enighet.md`. Repo conwad-lab/agent-team, base main. Branch `rulebook/v0.8.33-merge-on-agreement`.

## Estimate
size: M
risk: human-merge (`.github/` workflow copy under `assets/root/`, `team/CLOUD.md` § Human approval and Judge, Walls text in `team/SETUP.md`). Its own merge: Conny's message names the PR (decided in the thread, no card).
files: 8
codex-rounds: 3
builder: codex-cli — text plus a workflow job with offline tests; Claude only on a bounce after two failed attempts
codex-model: astra — wall logic, attack the claim that Human-only is the only remaining red
model: light

## Approach
1. **Workflow.** In job `auto` add class `agreed` next to `release`, `rules`, `codexj`. Reuse the helpers for Codex receipt reading, check/status reading, contains-default, pause file and the Judge-verdict reading from `release`. Path test: only the repo's Human-only paths (read from the default branch, backticked globs, prose refuses) are red; the `red()` helper's other lists are skipped for `agreed`. The refusal comment drops "decision card" for this class.
2. **CLOUD.md.** [H1] loses the red-rule-change bullet; [J7]/[J10] and Flow 4 say Human-merge, Guard, rulebook and settings PRs merge on agreement; the `codex-judged` enabling needs no card. `wc -w team/CLOUD.md` ≤ main; move detail to `team/SETUP.md` § Walls in full.
3. **SETUP.md and templates.** Define Human-only paths as the real-world list; add the `agreed` word to the `Auto-merge:` line text in `assets/root/AGENTS.md`; sample [R13] and § Sample and pause include `(agreed)`; digest line for wall-path merges.
4. **WHY and version.** New ids, [H1] and [W3] amended, version v0.8.33.
5. **Per repo (after merge, by the Coordinator):** install PR (new workflow copy + `agreed` on Auto-merge) and a narrowing PR for Human-only paths per repo, each merged on agreement. The first install per repo is a red change under the old workflow, so it takes one last card per repo unless Conny's message names them.

## Files
- `assets/root/.github/workflows/agent-team-merge.yml`
- `.github/workflows/agent-team-merge.yml`
- `tests/agent-team-merge.test.sh`
- `team/CLOUD.md`
- `team/SETUP.md`
- `team/WHY.md`
- `assets/root/AGENTS.md`
- `assets/cloud/project-instructions.md`

## Tests
New cases per the story fail before the change and pass after; all `tests/*.test.sh` pass; `wc -w team/CLOUD.md` ≤ main; `bin/reading` rc 0. Signal: cards per week in the digest.

## Plan attack
Rulebook story: Codex attacks plan and diff together. Expected points: Judge and Codex as the only gate on `.github/` and `.claude/` (answer: Conny's decision 2026-12-17; the main ruleset, deny list and agent account stay human-set, the weekly sample and pause remain); a Human-only glob matched through a rename (answer: rename sources count); `agreed` listed by a PR that is merged under `agreed` (answer: the workflow runs from main's copy, so the first listing needs the old route once per repo).

## Work order
Goal: add the `agreed` merge class and shrink § Human approval to the real-world list, without making `team/CLOUD.md` longer than on main.
May touch:
assets/root/.github/workflows/agent-team-merge.yml
.github/workflows/agent-team-merge.yml
tests/agent-team-merge.test.sh
team/CLOUD.md
team/SETUP.md
team/WHY.md
assets/root/AGENTS.md
assets/cloud/project-instructions.md
