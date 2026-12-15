---
id: rulebook-AQ
verdict: plan
---

# Plan AQ (v0.8.30): dependencies installed before Codex, bounced work kept

Story: `backlog/story-AQ-beroenden-fore-codex.md`. Repo conwad-lab/agent-team, base main @ 66a826b (v0.8.29). Branch `rulebook/v0.8.30-install-before-codex`.

## Estimate
size: S
risk: human-merge (`bin/codex-cli-poll` and `team/CODEX-CLI.md` are Guard paths)
files: 6
codex-rounds: 2
builder: claude — `Rulebook story.` on the poller and a Guard path
model: standard

## Approach
1. **Install step.** After `START_SHA` is set (poller line ~387) add `INSTALL_CMD` read like `TBC`: `git show origin/$DEF:AGENTS.md | grep -m1 -F '**Install:**'`, backticks as in TBC; else `npm ci` when `git show origin/$DEF:package-lock.json` exists; else empty. Run it with the existing `gate` helper (move `gate` above the Codex block; it only uses `$WT`, `$START`, `$RUN_LIMIT_SEC`, `$NO_GH_TOKENS`). Red: `TAIL` from the log, `bounce "install failed"`; code 2: `bounce "time limit during install"`.
2. **Prompt.** Replace the "You run offline on purpose…" bullet: offline, dependencies installed, run the tests and the Test before commit commands that work offline, fix red, a test needing network is no Hinder item; still no `npm ci`/`install`/fetching.
3. **Keep bounced work.** Add `save_branch()` called from `bounce` when `HEAD_NOW != START_SHA` and a flag `GUARD_OK=1` (set after the push guard passes; the guard section is moved or duplicated as a function `guard_ok` that returns nonzero without bouncing, so the bounce path can call it). In `bounce`: if committed and `guard_ok`: `gitc push --quiet origin HEAD:refs/heads/$BRANCH` (no force; failure is only logged) and set `HEAD_SHA` only when the push succeeded, so `finish` prints `Branch: … pushed` only then. A failed push keeps the work: `finish` must not delete the run branch or worktree for that run; the poller writes `git format-patch` output to `$WORK_DIR/kept/$RUN_ID.patch` and the outcome says `push failed, work kept at <path>`. Never for guard, label-removed, claim bounces.
4. Docs: [K3]/[K5]/[K10] in `team/CODEX-CLI.md` (one sentence each), `team/templates/codex.md` footer, `team/WHY.md`, version line.

## Files
- `bin/codex-cli-poll`
- `tests/codex-cli.test.sh`
- `team/CODEX-CLI.md`
- `team/templates/codex.md`
- `team/WHY.md`
- `assets/cloud/project-instructions.md`

## Tests
- The new cases in the story fail before the change and pass after; all `tests/*.test.sh` pass; `wc -w team/CLOUD.md` ≤ main.
- Signal: the next npm-repo order ends with a Codex last message naming the tests it ran, or `Branch: … pushed` on a bounce. Operator check on the host after merge: `bin/codex-cli-poll --dry-run`.

## Work order
(Written by the Coordinator when the story is queued; the Builder is Claude because the files are Guard paths.)

## Plan attack
Rulebook story: Codex attacks the plan and the diff together on the PR, as for K–AP. Expected attack: install code of a malicious lockfile runs outside the sandbox; answer: the lockfile is read from the default branch, no token, same trust as Test before commit; Codex's diff may change `package-lock.json` only after the install has run, and the gates run on that diff as today.
