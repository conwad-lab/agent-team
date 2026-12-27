---
id: rulebook-BB
title: "Rulebook story. v0.8.44: the host starts the Gemini review itself when Codex's quota is spent"
repo: conwad-lab/agent-team (main)
---

Rulebook story.

Lives in `backlog/` of agent-team (the repo has no `.team/`). Patch version v0.8.44, base main ed949a0 (AF1b, v0.8.43). Conny asked on 2026-12-24 whether agy can review instead of Codex and chose "Låt agy bli reservgranskare på riktigt".

## What already exists
"Story G" in `team/MODELS.md` was built as story AW (#90, v0.8.36, [J12]): `bin/model-review` reviews a PR with Gemini on the host, `agent-team-model-review.yml` posts the receipt, and the merge workflow's job `auto` counts a clean one as Codex's. This story does not rebuild any of that. Two things are missing:
- **Nobody starts it.** A human must type `bin/model-review <repo> <pr>` at the Mac. Cloud threads cannot reach agy. No real receipt was found on #90–#98.
- **The rules contradict it.** `CLOUD.md` [B7] and § Human approval still say that a head stopped by the quota waits for Codex, so a Builder never asks for a Judge on a Gemini receipt.

## Outcome
When Codex answers a PR with its usage-limit reply, the host Mac reviews the head with Gemini within about 30 minutes, without anyone at the computer. The Builder and the Judge treat the receipt as they treat a Codex review. Off until the human lists a repo.

## When the reserve may be used
All of these, else the PR waits for Codex as today:
1. Codex's latest answer on the PR is a usage-limit reply, and no Codex review of the last code commit has finished or is running. Codex is always first; a slow or failed review is not a quota stop.
2. The PR is open, from the same repo, opened by an allowed login, and is not a `board:` PR.
3. No changed file, rename sources included, is on the repo's **Human-only paths** or under `supabase/migrations/**` ([D5]). mondmodel #859 is such a PR: it waits for Codex and Conny's card whatever this story does.
4. Gemini did not build it ([J12]).
5. That code commit has no Gemini receipt. One review per code commit: findings are never re-rolled into a clean answer.

## How the Judge can trust the result
Unchanged from [J12]: the receipt is posted by `github-actions[bot]`, bound to the commit, the text's digest and a successful run on the default branch, and the merge workflow checks all of it. The Judge rules on each Gemini finding as on Codex's ([J4]). The known weakness stands (`SETUP.md` § Model review): whoever holds write access can choose the text.

## Signal
The next time Codex's quota is spent, a PR in a listed repo gets a `gemini-review-receipt` within 30 minutes of the usage-limit reply, and `bin/watch` shows no PR waiting only on `codex-quota` for a day, migrations aside. Baseline 2026-12-24: 0 receipts; #96, #97 and #98 each needed a card because neither review existed.

## Acceptance criteria
- [ ] `bin/model-review-poll`: one tick picks at most one PR that meets the five conditions, runs `bin/model-review` on it and exits. `--dry-run` names the PR or says why each candidate was skipped, and runs and posts nothing.
- [ ] Off by default: without `REVIEW_REPOS` in the host's config a tick reads nothing from GitHub and exits 0.
- [ ] A test per condition shows the PR is skipped when it fails, including a rename out of `supabase/migrations/` and an unreadable `AGENTS.md` or file list (skipped, never assumed clean).
- [ ] One review per code commit: a new commit under `.team/reviews/**` starts none; a run that posted nothing is tried once more, then left with one log line and one PR comment `Gemini review failed twice, head <sha>`.
- [ ] The checks, the try and the review are for one head: `bin/model-review --head <sha>` stops before the review when the PR's head is another, and that is not counted as a try.
- [ ] A code commit Codex has finished reviewing gets no Gemini review, also when a later request got the usage-limit reply.
- [ ] `bin/watch` drops the `codex-quota` stall when a verified Gemini receipt covers the last code commit, and keeps it for a stale or unverifiable one.
- [ ] A Gemini finding the Judge rules `not valid` goes to a decision card ([H1], [J10] (b)); the merge workflow still refuses it without one.
- [ ] A Gemini quota error starts the shared `agy` cooldown in `WORK_DIR`; no review starts while it lasts. The PR waits for Codex.
- [ ] `bin/codex-cli-install --reviews` loads the job `se.agent-team.model-review` (every 10 minutes); `--uninstall` removes it. It never fills in `REVIEW_REPOS`.
- [ ] `CLOUD.md`: a Gemini receipt satisfies [B7], [B9] and the quota line in § Human approval; findings in it are answered under [B8] and ruled under [J4]. Total words at most main's 3339.
- [ ] `SETUP.md` § Model review, `CODEX-CLI.md` § Install (token permission, trial), `MODELS.md` ("once story G runs" removed), `WHY.md` [V7], and `bin/model-review-poll` on **Guard paths** in `AGENTS.md`.
- [ ] All `tests/*.test.sh` pass.

## Operatör (at the Mac mini, after merge)
1. Read Google's terms for running agy from another program, linked in `CODEX-CLI.md` § Install step 5. A Google forum reply names account suspension as a risk for consumer logins. If that is not acceptable, stop here: everything stays off.
2. Give the poller's GitHub token **Actions: read and write**.
3. `cd ~/agent-team-builds/agent-team && git pull`, then `bin/model-review --dry-run conwad-lab/mondmodel <an open PR>`. It must end with a verdict.
4. In mondmodel, once #1130 is merged: set the repo variable `GEMINI_REVIEWER` = `github-actions[bot]`.
5. `bin/codex-cli-install --reviews`, then `REVIEW_REPOS="conwad-lab/mondmodel"` in `~/.config/agent-team/codex-cli.env`.

## Depends on
- mondmodel #1130 (story 154) installs the receipt workflow there. Without it nothing can be posted in mondmodel.
- After this merges: a new pin in mondmodel, so its threads read the changed rules, and its `AGENTS.md` **Codex review** setting brought in line. A story of its own in mondmodel.

## Out of scope
- Gemini on migrations or other files run against a live database ([D5]).
- Gemini reviews in a container, a Claude receipt, Mistral, plan attacks by Gemini.
- Any change to the merge workflow or to `bin/model-review`'s checks, beyond the expected head.

## Log
- 2026-12-25: story and plan written by the thread "Gör agy till reservgranskare".
- 2026-12-27: main taken in after #100 (v0.8.43); version v0.8.42 → v0.8.44, base and baseline moved to ed949a0. Nothing else changed.
- 2026-12-27: plan attack by Codex, four findings (M1, M2, S1, S2), all changed in plan by the Coordinator; four acceptance criteria added.
