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
   **Codex already finished (M2).** The streak alone is not enough: `bin/watch` ignores the summary, and a quota reply to an extra request opens a new streak after a finished review. So a separate check, bound to the code commit, with the evidence the merge workflow takes (`agent-team-merge.yml`, the block that sets `done_` and `running`): a Codex receipt naming the commit, a Codex review with that `commit_id`, or a summary with that `commit_sha` and status `completed` → skip, Codex has reviewed it; `running`, `queued`, `pending` or `in_progress` → skip, Codex is reviewing. Any read that fails skips the PR. Tests: a completed summary under an open streak; a finished review followed by a quota reply; the same evidence on an older commit does not skip.
4. **Paths.** Read all changed files with previous names; compare the count with `changed_files`. Refuse on `supabase/migrations/` (fixed in the script) and on the repo's **Human-only paths** from `AGENTS.md` on the default branch. Whether other SQL is run by a job is still the Judge's ruling ([D5]); say so in `SETUP.md`.
   **One head for all of it (M1).** The tick reads the PR's head once and every check is for that sha: the commit list must end at it, and after the last check the PR is read again; a head that differs ends the tick for that PR with nothing run or logged as a try. The sha then goes to `bin/model-review --head <sha>`, a new option: when the head it reads itself is another, it exits 3 before it gathers material or calls Gemini. Its existing check after the review stays, so a push during the run posts nothing. Without `--head` the script behaves as today.
5. **Attempts.** `WORK_DIR/.review/<owner>-<repo>-<pr>-<code sha>` holds the number of tries. Write it before the run, so a killed run counts. Exit 3 (the head moved before the review) is no try: the count goes back to what it was, and no log line is written for a review that never ran. A receipt on GitHub for that commit, or for a later review-only head, also stops a new run, so a lost file cannot cause a second review.
6. **Gemini's quota.** Keep the output of `bin/model-review`. On failure give it to `provider_quota agy` and `provider_cool`, so builds and reviews share one cooldown; a quota failure is not counted as a try. `bin/model-review` shows agy's stderr but swallows its stdout when it fails, so the poller puts a small `agy` first on the script's `PATH` that runs the real one with the same arguments and also copies its stdout to a file the poller reads. `bin/model-review` is not changed for this.
7. **Installer.** `--reviews`: write the plist from a new template, load it, run one dry tick, check that the token may read Actions, print the two manual steps (config line, repo variable). `--uninstall` and `--dry-run` cover the new job.
8. **Rule text in `CLOUD.md`**, about 13 words added, so cut as many elsewhere without losing a rule:
   - [B7]: "and the quota: that head waits for Codex or a Gemini receipt [J12]".
   - [B9]: "a review, receipt or 👍"; a review request answered by the usage-limit reply counts as finished when the receipt covers the commit.
   - [B8], [J4]: Codex's or Gemini's findings.
   - § Human approval: "No finished Codex review or Gemini receipt on the last commit …".
   - Candidate for the cut: [J10] (c), which spells out the receipt that [J12] already defines.
   - [H1], [J10] (b) (S2): the disputed-finding exception names Codex or Gemini, and a Gemini finding ruled `not valid` goes to a decision card.
9. **The card handoff (S2)**, in `SETUP.md` § Model review: the Judge writes `not valid — <reason>` in its review and tells the Coordinator, who posts the card with the finding as `Varför du:`. On **Merga** the Judge posts the `Approved by` and pin lines ([H5]) and job `merge` merges, as it does today for any card. Job `auto` goes on refusing every Gemini finding; the workflow is not touched. On **Vänta** the PR waits for Codex or a new commit.
10. **`bin/watch` (S1).** Only to recognise the receipt: on a PR with an open quota streak, a `gemini-review-receipt` by `github-actions[bot]`, posted after the streak began, ends the stall when its commit is the last code commit or a later review-only one, its digest is its text's, and its **Run** is a finished, successful dispatch of `agent-team-model-review.yml` titled with this PR, sha and digest. Clean or with findings: both are a finished review, and asking Codex again is no longer what the PR waits for. A stale, foreign or unverifiable receipt changes nothing, and `pr-idle` applies again once the stall is gone. Tests for each.
11. `WHY.md`: **[V7]** the reserve starts by itself, only on a quota stop, once per commit. Prevents: 2026-12-24, #96–#98 on cards and mondmodel #859 and #1130 waiting. Extend [J12]'s line rather than repeating it.

## Estimate
size: M
risk: human-merge (Guard paths, § Human approval text)
files: 17
codex-rounds: 1
builder: claude — Rulebook story, scripts the Mac runs
model: strongest — it changes what may stand in for a review

## Files
May touch: `bin/model-review-poll` (new), `bin/model-review` and `tests/model-review.test.sh` (only the expected-head option of step 4), `bin/watch` and `tests/watch.test.sh` (only the receipt of step 10), `assets/codex-cli/se.agent-team.model-review.plist` (new), `tests/model-review-poll.test.sh` (new), `bin/codex-cli-install`, `assets/codex-cli/codex-cli.env.example`, `tests/codex-cli.test.sh`, `team/CLOUD.md`, `team/SETUP.md`, `team/CODEX-CLI.md`, `team/MODELS.md`, `team/WHY.md`, `AGENTS.md` (Guard paths), `assets/cloud/project-instructions.md` (version line), `backlog/`.
Not: `.github/workflows/**`; anything else in `bin/model-review` or `bin/watch`. If a step needs more there, stop and tell the Coordinator. If the diff grows too large for one PR, steps 10 and 9 with the [H1] and [J10] wording (S1, S2) move to a story of their own.

## Plan attack
Codex, 2026-12-27, on ce25c44: https://github.com/conwad-lab/agent-team/pull/99#pullrequestreview-6518111537. Four findings, all checked against the code and all real.
- M1 (eligibility not bound to the reviewed head): changed in plan — step 4 reads one head for all checks and passes it as `bin/model-review --head`, which stops before the review on any other; step 5 does not count that as a try. The ban on touching `bin/model-review` is lifted for that option only.
- M2 (a commit Codex already reviewed): changed in plan — step 3 has its own completion check on the merge workflow's evidence, with tests.
- S1 (`bin/watch` does not know the receipt): changed in plan — step 10; `bin/watch` and its tests may be touched for that only.
- S2 (no card route for a rejected Gemini finding): changed in plan — [H1] and [J10] (b) name Gemini, step 9 describes the card; the merge workflow's refusal is unchanged.

Decided by the Coordinator, written in by the Builder on its instruction. Go for building once this is pushed and the threads are answered.
— Coordinator (Claude) on behalf of Conny

## Risks
- **Google's terms.** Unattended agy on a consumer login may be unsupported; the human decides that in Operatör step 1. The code cannot settle it.
- **Unattended agy on the host.** [V5] keeps Gemini builds in a container because they need full access. A review runs in plan mode with `--sandbox`, in an empty directory with one text file, as [J12] decided. If the trial shows it needs more than that, stop: do not loosen the flags.
- **A weaker reviewer.** Gemini reads the diff and the changed files, not the whole repo, and runs no tests. The Judge still reads the diff and runs the tests, and the weekly sample [R13] covers these merges.
- **The Mac is off.** Nothing happens and the PR waits for Codex, as today.
- **A false finding.** It blocks until a new commit gets a new review or the Judge rules it `not valid`, which takes a card ([H1], step 9).

## Proof
`bash tests/model-review-poll.test.sh`; `bash tests/codex-cli.test.sh`; `bash tests/model-review.test.sh`; `bash tests/watch.test.sh`; `wc -w team/CLOUD.md` ≤ 3339; `bin/reading`.
