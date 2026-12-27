---
id: rulebook-BB
verdict: plan
---

# Plan BB (v0.8.44): the host starts the Gemini review itself

Story: `backlog/story-BB-reservgranskning-startar-sjalv.md`. Branch `rulebook/v0.8.42-auto-model-review`, base main ed949a0 (v0.8.43; the branch keeps its first number). The Builder continues on this branch and its draft PR.

## Baseline (ed949a0, Linux, 2026-12-25)
All 18 `tests/*.test.sh` pass. `tests/codex-cli.test.sh` (306 cases) took 8.5 minutes in a cloud container; give it more than 500 seconds.

## Approach
1. **`bin/model-review-poll`**, a script of its own. The build poller's tick blocks for a whole run and holds a build slot, so reviews must not live there. It sources the same config, reads the token from the same Keychain item and passes it to its children as `GH_TOKEN`; `bin/model-review` already starts agy with `env -i`, so agy never gets it. One lock (`WORK_DIR/.lock.review`, stale after 60 minutes).
2. **Candidates.** For each repo in `REVIEW_REPOS`: open PRs, oldest quota reply first. The last code commit is computed as the merge workflow does it (last commit that touches anything outside `.team/reviews/**`).
3. **Quota stop.** Same reading as `bin/watch`: a Codex bot comment matching `usage limit` starts the streak; a later review, receipt, other Codex comment or 👍 ends it. The status summary is not an answer, but a summary showing a review of the code commit as running skips the PR. Test against the same comment fixtures as `tests/watch.test.sh`, so the two cannot drift apart unseen.
4. **Paths.** Read all changed files with previous names; compare the count with `changed_files`. Refuse on `supabase/migrations/` (fixed in the script) and on the repo's **Human-only paths** from `AGENTS.md` on the default branch. Whether other SQL is run by a job is still the Judge's ruling ([D5]); say so in `SETUP.md`.
5. **Attempts.** `WORK_DIR/.review/<owner>-<repo>-<pr>-<code sha>` holds the number of tries. Write it before the run, so a killed run counts. A receipt on GitHub for that commit, or for a later review-only head, also stops a new run, so a lost file cannot cause a second review.
6. **Gemini's quota.** Keep the output of `bin/model-review`. On failure give it to `provider_quota agy` and `provider_cool`, so builds and reviews share one cooldown; a quota failure is not counted as a try. Check that agy's error text reaches that output; today only stdout is captured and stderr passes through.
7. **Installer.** `--reviews`: write the plist from a new template, load it, run one dry tick, check that the token may read Actions, print the two manual steps (config line, repo variable). `--uninstall` and `--dry-run` cover the new job.
8. **Rule text in `CLOUD.md`**, about 13 words added, so cut as many elsewhere without losing a rule:
   - [B7]: "and the quota: that head waits for Codex or a Gemini receipt [J12]".
   - [B9]: "a review, receipt or 👍"; a review request answered by the usage-limit reply counts as finished when the receipt covers the commit.
   - [B8], [J4]: Codex's or Gemini's findings.
   - § Human approval: "No finished Codex review or Gemini receipt on the last commit …".
   - Candidate for the cut: [J10] (c), which spells out the receipt that [J12] already defines.
9. `WHY.md`: **[V7]** the reserve starts by itself, only on a quota stop, once per commit. Prevents: 2026-12-24, #96–#98 on cards and mondmodel #859 and #1130 waiting. Extend [J12]'s line rather than repeating it.

## Estimate
size: M
risk: human-merge (Guard paths, § Human approval text)
files: 12
codex-rounds: 1
builder: claude — Rulebook story, scripts the Mac runs
model: strongest — it changes what may stand in for a review

## Files
May touch: `bin/model-review-poll` (new), `assets/codex-cli/se.agent-team.model-review.plist` (new), `tests/model-review-poll.test.sh` (new), `bin/codex-cli-install`, `assets/codex-cli/codex-cli.env.example`, `tests/codex-cli.test.sh`, `team/CLOUD.md`, `team/SETUP.md`, `team/CODEX-CLI.md`, `team/MODELS.md`, `team/WHY.md`, `AGENTS.md` (Guard paths), `assets/cloud/project-instructions.md` (version line), `backlog/`.
Not: `.github/workflows/**`, `bin/model-review`. If step 6 needs a change in `bin/model-review`, stop and tell the Coordinator.

## Plan attack
Required ([F5]). Codex's quota is out until 2026-12-26 22:49, so the attack gets an error now; ask on this PR after that. If the Coordinator lets building start earlier, [B1] applies: one retry, then the failure is noted here.

## Risks
- **Google's terms.** Unattended agy on a consumer login may be unsupported; the human decides that in Operatör step 1. The code cannot settle it.
- **Unattended agy on the host.** [V5] keeps Gemini builds in a container because they need full access. A review runs in plan mode with `--sandbox`, in an empty directory with one text file, as [J12] decided. If the trial shows it needs more than that, stop: do not loosen the flags.
- **A weaker reviewer.** Gemini reads the diff and the changed files, not the whole repo, and runs no tests. The Judge still reads the diff and runs the tests, and the weekly sample [R13] covers these merges.
- **The Mac is off.** Nothing happens and the PR waits for Codex, as today.
- **A false finding.** It blocks until a new commit gets a new review or the Judge rules it `not valid`, which takes a card ([H1]). That is the same price as a false Codex finding.

## Proof
`bash tests/model-review-poll.test.sh`; `bash tests/codex-cli.test.sh`; `bash tests/watch.test.sh`; `wc -w team/CLOUD.md` ≤ 3339; `bin/reading`.
