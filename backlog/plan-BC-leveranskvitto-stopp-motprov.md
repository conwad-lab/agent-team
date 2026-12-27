---
id: rulebook-BC
verdict: plan
---

# Plan BC — stop, counter-test and the delivery table

Story: `backlog/story-BC-leveranskvitto-stopp-motprov.md`. Base main af78b7f.

## Approach
No new mechanism and no new start reading. Three comment blocks in two templates carry the rules ([F9], [F10], [J13]), because a story is written from the template and judged from the review template; [J3] already makes an unshown criterion a Must fix. The one piece of code is a second table in the file the weekly retro already reads, built from text the stories already hold (the Log) plus two front-matter lines: `asked:`, the day the row was asked for, and the optional `fixes:`. § Flow 6 in `team/CLOUD.md` gets the form of the Signal line in the same number of words, because the Coordinator's start reading is where [F8] is read.

## Estimate
size: S
risk: plain
files: 9
codex-rounds: 1
builder: claude — a Rulebook story
codex-model: —
model: strongest — Conny's order names Fable for this story

## Files
- `team/templates/story.md` — `asked:`, `## Stop`, the counter-test criterion, the Log line forms
- `team/templates/review.md` — the Judge's `counter-test:` line
- `bin/watch` — `stext`, `day0`, `fm`, `logl`, `start_of`, `delivery_rows`, the `## Delivery` table and footer, the board's idle line, the header text
- `tests/watch.test.sh` — 28 new checks; `erow` reads only the Estimates table; `sed -i.bak` in three places
- `team/WHY.md` — [F9], [F10], [J13]; notes on [F8], [R8] and [F4]
- `team/CLOUD.md` — § Flow 6, the Signal line's form, the same number of words before and after (3 336 on main after #99)
- `team/READING.md` — the story template on the cloud Coordinator's on-demand list
- `backlog/` — this story and plan

## Steps
1. Templates and reasons.
2. `delivery_rows`: stories with a merged PR inside `WATCH_DELIVERY_DAYS` (default 28); each story's text read once (`stext`, which the board loop now shares); the start from `asked:` in the front matter when it is a calendar day no later than the first Log line and the merge, else the first dated Log line (`start_of`); `fixes:` read from the front matter only, and only from stories with a higher id than the oldest row; stories with no merged PR counted by age.
3. The board line from the stalls already found: `pr-idle` and `branch-idle` whose `since` is more than seven days old. Parked PRs and PRs with a card are no stalls, so they are not counted.
4. Tests, then the whole suite.

## Tests
- `bash tests/watch.test.sh` (183 checks, 150 on main) and `bash tests/reading.test.sh`.
- Counter-test: the same test file against main's `bin/watch`: 26 of the 33 new checks red; against the round 2 code: 11 red (the Signal phrase said twice, `asked:` not tested). On the round 2 code, 25 faults planted by the Builder: 24 turn a check red; the one that does not (a Signal line with no date) is stopped a line later, where the date is read.

## Risks / watch out for
- **API calls.** In the weekly run only: one read per story that is merged in the window, later than the oldest of those, or not merged. A repo with a long unbuilt backlog pays one read per such story.
- **macOS.** Written for bash 3.2 and BSD tools. Round 1's reviewer ran round 1's script in bash 3.2.39 with FreeBSD tools and BWK awk: the same output as Linux, and the test file red on GNU `sed -i`. Round 2's script and tests are run on Linux only by the Builder; the Mac is the story's open criterion.
- **A table nobody reads.** The retro has not run since 2026-11-30. This story does not fix that; the Coordinator runs it by hand from 2026-12-28 (the human's decision), which is the kind of promise that lapsed after 2026-11-30. A host job is out of scope.
- **`asked:` depends on the Coordinator writing it,** and writing the row's day, not today's. Without it the number carries a `*` and its own median, so the flattering number is never mixed with the real one.
- **`Not merged` inherits the board's matching.** A delivered story whose PR title lacks `NNN:` stands there until it says `superseded-by:`; in tb-site the five oldest places are such stories.
- **`fixes:` depends on the Coordinator writing it.** A repair without the line is not counted, so the number is a floor.
- **Ids.** [F9], [F10] and [J13] are free on af78b7f and on #99 and #100 (round 1's reviewer). BB's plan step 9 extends the [J12] line next to [J13]: whoever merges second has a one-line conflict in `team/WHY.md`.

## Out of scope
- See the story.

## Suggestions for PO
- Run the estimates once by hand on the six repos after the merge and put the first `## Delivery` table in the digest.
