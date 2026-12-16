---
id: rulebook-AS
verdict: plan
---

# Plan AS (v0.8.32): Codex judges light PRs, threads end when delivered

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
2. **CLOUD.md.** § Flow 4 and § Judge get one sentence each for the no-Judge route; new [Q5]; [T2] untouched. Net words ≤ main: move the class's conditions to `team/SETUP.md` § Walls in full next to `release` and `rules`, and trim the sentences the new text makes redundant (check with `wc -w`, `bin/reading`).
3. **Sample.** [R13] text in `team/CLOUD.md` and § Sample and pause in `team/SETUP.md` include `(codex-judged)` merges, one random per repo per week.
4. **Settings.** `assets/root/AGENTS.md` gets the `Codex-judged paths: none` line; `team/SETUP.md` explains it and the Auto-merge word.
5. **WHY and version.** New ids, [T1] amended, version line v0.8.32.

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
Goal: add the `codex-judged` merge class, the weekly sample of its merges, and the thread-lifetime rule [Q5], without making `team/CLOUD.md` longer than on main.
May touch:
assets/root/.github/workflows/agent-team-merge.yml
tests/agent-team-merge.test.sh
team/CLOUD.md
team/SETUP.md
team/WHY.md
assets/root/AGENTS.md
assets/cloud/project-instructions.md
Steps:
1. `assets/root/AGENTS.md` Team settings: add the line `- **Codex-judged paths:** none` after `Human-only paths` (or after `Guard paths` if absent), same style as its neighbours.
2. `assets/root/.github/workflows/agent-team-merge.yml`, job `auto`: add `codex-judged` to the words accepted on the `Auto-merge:` line (`AM_CODEX`, next to `AM_RELEASE`/`AM_RULES`; update the "not release, rules or none" message). Add a class `codexj` decided after the release/rules class tests: a PR that does not move the submodule, is not titled `Rulebook story.`, and whose every changed path (rename sources included) matches a glob on the default branch's `Codex-judged paths` line (backticked globs; `none` or text that is not backticked globs matches nothing). Refuse (one comment per head, marker `agent-team-merge (codex-judged) did not merge`) when any path is a wall the `rules` class calls red, on Guard, Human-merge or Human-only paths, or under `.team/reviews/**`. Reuse, do not rewrite, the existing reading of Codex receipts (step 5), of checks and statuses, of the contains-default test and the pause file (`has "$PAUSE"`). Require no review file and no Judge verdict for this class. On merge comment `Merged by agent-team-merge (codex-judged): head <sha>`, delete the branch, dispatch `AFTER_MERGE_WORKFLOWS` as the other classes do.
3. `tests/agent-team-merge.test.sh`: add cases for: merges on a finished clean Codex review with every path listed; refuses a path not listed, a wall path, a Guard path, a red check, a P0 badge, an unfinished review, a stale head, a pause in force; does nothing when `codex-judged` is not on the Auto-merge line; a rename whose source is off the list is refused.
4. `team/SETUP.md`: in § Walls in full, next to the `release` and `rules` text, describe the class with the conditions above; extend § Sample and pause so the weekly sample also takes PRs merged `(codex-judged)`, one random per repo per week.
5. `team/CLOUD.md`: § Flow 4 and § Judge get one sentence each: a PR on Codex-judged paths gets no Judge thread; [R13] names `(codex-judged)` merges; new rule `[Q5]` in § Quota: a Builder or Judge thread ends (`set_thread_resolved`) when its PR is merged or closed or its card is posted and nothing else is its own; start a new Judge thread after about five PRs or about 150k of context; split a long driving thread at its next deliverable. Keep `wc -w team/CLOUD.md` no higher than on main by moving detail to `team/SETUP.md` and trimming sentences the new text makes redundant. Do not edit [T2] or [B4].
6. `team/WHY.md`: new ids for the class and for [Q5] ([Q1]–[Q4] exist; use [Q5] as written, and the next free id for the class); amend [T1] with one clause. Version line v0.8.32 wherever `assets/cloud/project-instructions.md` or WHY.md carries the version; if the base already says v0.8.31 keep a single line of change.
Proof: tests/agent-team-merge.test.sh — bash tests/agent-team-merge.test.sh
Must not: commit or push; touch any file not under May touch; add dependencies; change existing test expectations to make them pass; touch a changed line in `## Human approval`, `## Walls`, `## Data changes`, `## Rulebook changes` or Judge step 5 of `team/CLOUD.md` except to add the one sentence named in step 5; let the new class merge a path under `.github/`, `.claude/` or `.team/reviews/**`; make the tests write into tracked files (tests write only in tmp; `git status --porcelain` is empty after Proof).
