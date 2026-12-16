---
id: rulebook-AS
verdict: plan
---

# Plan AS (v0.8.32): Codex judges light PRs, Astra builds first, threads end when delivered

Story: `backlog/story-AS-mindre-claude.md`. Repo conwad-lab/agent-team, base main after AR (v0.8.31). Branch `rulebook/v0.8.32-mindre-claude`. `parked-until: AR`.

## Estimate
size: M
risk: human-merge (`.github/` workflow copy under `assets/root/`, `team/CLOUD.md` § Judge and Flow, Walls text in `team/SETUP.md`: red for the `rules` class, so a card names the PR and says what Claude no longer reads)
files: 7
codex-rounds: 3
builder: codex-cli — plan is text and a workflow job with offline tests; Claude only on a bounce after two failed attempts
codex-model: astra — adversarial wall logic
model: light

## Approach
1. **Workflow job.** Add class `codex-judged` to job `auto` in `assets/root/.github/workflows/agent-team-merge.yml`, reusing the `release` helpers for the Codex-receipt reading, the check/status reading and the contains-default test; path test: every changed path (rename sources too) matches a glob of `Codex-judged paths` read from the default branch's `AGENTS.md`, and none matches the wall lists the `rules` class already hardcodes (`.github/`, `.claude/`, Guard, Human-merge, Human-only). No review-file or verdict condition. The pause file check is shared.
2. **CLOUD.md.** § Flow 4 and § Judge get one sentence each for the no-Judge route; [T2] amended; new [Q3]. Net words ≤ main: move the class's conditions to `team/SETUP.md` § Walls in full next to `release` and `rules`, and trim the sentences the new text makes redundant (check with `wc -w`, `bin/reading`).
3. **Sample.** [R13] text in `team/CLOUD.md` and § Sample and pause in `team/SETUP.md` include `(codex-judged)` merges, one random per repo per week.
4. **Settings.** `assets/root/AGENTS.md` gets the `Codex-judged paths: none` line; `team/SETUP.md` explains it and the Auto-merge word.
5. **WHY and version.** New ids, [T1]/[T2] amended, version line v0.8.32.

## Files
- `assets/root/.github/workflows/agent-team-merge.yml`
- `tests/agent-team-merge.test.sh`
- `team/CLOUD.md`
- `team/SETUP.md`
- `team/WHY.md`
- `assets/root/AGENTS.md`
- `assets/cloud/project-instructions.md`

## Tests
- New cases per the story fail before the change and pass after; all `tests/*.test.sh` pass; `wc -w team/CLOUD.md` ≤ main; `bin/reading` rc 0.
- Signal: next week's Judge-thread count; first `Merged by agent-team-merge (codex-judged)` comment in a repo whose settings list the class.

## Plan attack
Rulebook story: Codex attacks plan and diff together on the PR. Expected points: a light glob that matches a wall path through a rename or a symlink (answer: renames count, the wall test runs after the glob test and wins); Codex's review as sole verdict is weaker than Judge plus Codex (answer: stated in the story, limited to listed paths, weekly sample and 14-day pause); the class is off unless a human's card adds it per repo.

## Work order
(Written by the Coordinator when the story is queued.)
