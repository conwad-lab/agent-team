---
id: rulebook-BC
title: "Rulebook story. v0.8.45: a story says when to stop and how its check is seen red; the retro table shows asked to merge, the Signal receipt and repairs"
asked: 2026-12-25
repo: conwad-lab/agent-team (main)
---

Rulebook story.

Asked for by Conny's coordination order of 2026-12-25 07.45, point 5 ("mål/kvitto/stopp per task, oberoende motprov för kritiska ändringar, tydlig blocker/ägare, verklig lead time och omarbete, inte PR-räknare"). Base main af78b7f. Takes the next free patch version when it is pushed: #99 and #100 hold v0.8.42 and v0.8.43. Written and built as a local patch; nothing pushed.

## Outcome
A story carries its own stop and, when it changes something others rely on to stop a fault, the fault that must turn that check red; and for the team repos the weekly table shows for every merged story the days from the day it was asked for to the merge, whether its Signal was seen, and which later stories repaired it.

## Why
- **The team measures the PR, not the delivery.** `bin/watch --estimates` reports hours from PR opened to merged; on 2026-11-30 the median was 0 to 3 hours. Counting from the day the story file was written is no better: in tb-site, the one team repo read on real stories for this story, the 31 stories merged in 400 days have a median of 0 days from their first Log line to the merge. The day that counts is the day the row was asked for, and no story holds it.
- **[F8] left almost no receipt.** In tb-site, of 11 stories merged in the 28 days to 2026-12-25, one has a Log line that says the Signal was seen, written in its author's own form; six are more than a week old with none. The rule had no form and nothing read it.
- **Repairs are invisible.** In agent-team's own history at least 14 of the 64 rulebook stories since v0.7.0 say in their commit text that they repair a story merged shortly before (#14, #24, #25, #26, #28, #33, #34, #37, #41, #42, #47, #82, #94, #97). No table counts repairs in any repo. (The table of this story reads the team repos; agent-team's own stories are counted by hand, see Out of scope.)
- **Checks that were wrong about their own fault** were found in use or by a later reader, not by the story that wrote them: [F9] in `team/WHY.md` lists them, the last one from this story's own first round.
- **Nothing said when to stop.** 36 Codex CLI runs gave 2 PRs before anyone looked (measured 2026-12-16); the stall list of 2026-12-24 held 49 lines, 13 of them idle for 37 days.

## Signal
Read in `## Delivery` of the weekly estimates file, for the team repos. Today, tb-site, 28 days to 2026-12-25 (PR list taken from the squash subjects on master): 11 merged, 1 with a Signal line, 0 with `asked:`. After four weekly runs: at least half of the stories merged in the window and more than a week old have a Signal line; every story written after this one merged has `asked:`; and the board's line "Idle more than 7 days" is under 10 (2026-12-24: 19 of the 49 stalls were idle PRs or branches older than 19 days). The weekly run is the Coordinator's by hand from 2026-12-28 (the human's decision of 2026-12-25) until the host runs it.

## Acceptance criteria
- [x] `templates/story.md` has `asked:` in the front matter, a `Stop` section ([F10]), the `Counter-test:` criterion ([F9]) and the form of the Signal line; `templates/review.md` has the Judge's `counter-test:` line ([J13]); § Flow 6 in `team/CLOUD.md` names the form in the same number of words.
- [x] `bin/watch --estimates` writes `## Delivery` below the Estimates table: a row per story merged in the last 28 days with the days from `asked:` to the merge (from the first Log line, marked `*`, where there is none, or where `asked:` is no calendar day or later than the first Log line or the merge: such a value is listed under the table), the last line after the merge that says the Signal was seen, not seen or not yet, and the stories that say `fixes:` it; the two kinds of days have their own medians. Under it one line counts the stories that are not merged, with their median age and the five oldest. The Estimates table itself is unchanged.
- [x] What a writer's hand varies does not drop a story: a Log line with `-`, `*` or no bullet, CRLF line ends, `Signal seen:` after other words on the line, `fixes:` in quotes, in brackets or with `#`. A `fixes:` value that is no story id is listed under the table. A Signal line dated before the merge, or with a question mark, is no receipt; the phrase counts where it opens the entry or follows `.`, `:` or `;`, and the first such place on the line decides, so `Signal: not seen — the Signal seen last week is gone` reads not seen. `WATCH_DELIVERY_DAYS` that is no whole number is said on stderr, 28 is used, and the board is still written.
- [x] The board has one line counting idle PRs and branches older than seven days with no card and no park line, and no such line when there are none.
- [x] `team/CLOUD.md` has the same number of words as main (3 336 after #99, 3 339 when this was written) and no cloud role's start reading grows (`bin/reading`).
- [x] Counter-test: with main's `bin/watch` under the new `tests/watch.test.sh`, 21 of the 28 new checks are red (the other seven hold on main too: they guard what must not change); main's own test file against the new script is red on one check, "no Estimate absent": a merged story without an Estimate now stands in the file, under `## Delivery`. Run on Linux, bash 5.2, by the Builder; the Judge plants his own.
- [x] The test file uses the form of `sed -i` that both GNU and BSD take (round 1 used the GNU form: on BSD `sed` the window fixture was never written, one check was red and one green for the wrong reason), and a check says the fixture is in place.
- [ ] Counter-test on the host Mac (bash 3.2, BSD `sed`, `grep`, `date`, the real API): `bash tests/watch.test.sh` green there and red with main's `bin/watch`, and one `bin/watch --estimates` run on the six team repos, its `Not merged` line read against what is really waiting. **Shown in part, 2026-12-25, on the Mac mini by another thread than the Builder's** (macOS 27.2.1, `/bin/bash` 3.2.57, the Mac's awk, jq 1.8.2; this story's three commits on main af78b7f; since then #99 added 36 lines to `bin/watch` and ten checks to the test file, this story's own lines are unchanged): 173 of 173 green; `--estimates` against tb-site through the real API wrote the table, exit 1 for stalls, nothing on stderr, and its `Not merged: 1` (048) is what really waits. Not shown there: the red run with main's `bin/watch` (on Linux, bash 5.2 and 3.2.39: 26 of the 33 new checks red), and the five private repos. The receipt is the project file `agent-team-regelbok/99-leveranskvalitet/macos-kvitto-bc.md`; its text is in the pull request.

## Stop
Two review rounds; the second is done and the story is with the Coordinator (see Log). If the plan attack or the Judge asks for a new rule or more words in `team/CLOUD.md`, stop and take it to the Coordinator: this story adds no start reading. Never: a stall kind that adds lines to the daily digest; a change to the merge workflow, the walls or a Guard path.

## Out of scope
- Agent-team's own stories in the table. They live in `backlog/story-XX-*.md` with letter ids and PR titles of their own; reading them is a second layout in `bin/watch`. Under the rulebook freeze of 2026-12-25 there are three (#99, #100, this one), followed by hand.
- A weekly job on the host that runs `bin/watch --estimates` without a model. The right fix for a table nobody writes; a host installer change and a Guard path, so a story of its own after the freeze.
- The board holding delivered stories as `planned` when their PR title does not start `NNN:` (tb-site #142, #145). `Not merged` inherits it and says so.
- Work built outside the default branch. The human decided on 2026-12-25 that it counts as in flight; the reason is on [F4] in `team/WHY.md`, the count is the Coordinator's by hand.
- Turning previews off in the Vercel repos: its own story with its own test (unghud-site 020). Round 1 put a sentence about it in `team/SETUP.md`; it is taken out.
- Reading the Signal automatically. The line stays the Coordinator's judgement with a link.

## What can be removed ([C1])
This story adds three rule ids and removes none. For the Judge's `Remove:` answer, two candidates, neither taken here: [K14] with the chain text in `team/CODEX-CLI.md`, if the chain stays off (CHAIN=0 since 2026-12-18; agent-team #86 holds two proposals that matter only if it lives); and the Estimates table's "Hours to merge" column, which this story shows to be the number that flatters.

## Log
- 2026-12-25 PO: created in the thread "Förbättra Agent-teams arbetsflöde", with the plan, and built as a local patch (Fable).
- 2026-12-25 Independent review, round 1 (another thread, Fable): request changes, M1 and M2, nine Should fix. Answered in round 2: the test file's `sed`, `asked:` as the start, the Signal line read as it is written, `fixes:` forms, [F9] narrowed, [J13] without the human for the host, the SETUP sentence out, Why and Signal narrowed to what the table reads. Not taken: agent-team's own layout, the weekly host job (Out of scope).
- 2026-12-25 Independent review, round 2 (the same thread): request changes, narrow. M1 the run on the host Mac, still open: the Coordinator orders it once, on this code. S1 (a line that says the phrase twice was read by its last place) and S2 (`asked:` not tested against the first Log line, the merge or the calendar) fixed on the Coordinator's word, each with checks that are red on the round 2 code; N1 and N3 in the templates. No third round: the PR's Judge signs off these two fixes and the host run. Not taken: N2 ([F4]'s change stands only in `team/WHY.md`, its home text in § Flow would cost words), N4 (front matter that does not open the file drops `fixes:` unseen).
- 2026-12-27 Builder: #100 (ed949a0, v0.8.43) and #99 (20abd6c, v0.8.44) are merged; this story is one commit on 20abd6c. Two places met #99 and were joined by hand: the version line (v0.8.45) and `team/WHY.md`, where [J13] stands after #99's [J12]. `bin/watch` and the test file merged without a conflict, but they are no longer the files the Mac mini ran: 183 checks then against 173 on the Mac.
- 2026-12-27 Codex on #101, round 1 (head cb27957): one P2, valid. A zero-padded `WATCH_DELIVERY_DAYS` was read as octal: `030` gave 24 days under the heading 030, `08` stopped the script before the board was written. Fixed: the validated value is made decimal; two checks, both red on cb27957. 185 checks.
