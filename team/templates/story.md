---
id: NNN
title:
asked: YYYY-MM-DD
---

## Outcome
One sentence: what is true when this is done.

## Why
Who needs this and what it fixes.

## Signal
How we see after merge that it worked: a number with today's value, an error that stops appearing, a page that does what it should, and where it is read. "Not measurable" is allowed, with one line on why.

## Acceptance criteria
- [ ]
- [ ]
<!-- [F9] A story that adds or changes something others rely on to stop a fault (a CI gate, the merge workflow, a guard,
     a wall, a release step, a host script's own test) has one criterion
     `Counter-test: <planted fault> turns <check> red in <where the check runs: CI, the host Mac, a copy of production>`.
     A check nobody has seen fail on its own fault is not evidence. A story that only adds tests for its own code or data: no line. -->

## Stop
<!-- [F10] What sends the story back to the Coordinator instead of another try, as a number (review rounds, runs, pushes or hours),
     and what is never done for it. `default` = three rounds ([B9]), two failed builds ([B4]). -->
default

## Out of scope
-

## Log
<!-- `asked:` in the front matter is the day the row entered ORDER.md, read from the commit that added it (`git log` on
     ORDER.md), not the day this file was written and never later than the first Log line: `bin/watch --estimates` counts the
     days from it to the merge. After the merge the receipt is one dated line that opens with the word ([F8]):
     `- YYYY-MM-DD Signal: seen | not seen | not yet — <evidence>`. A story that repairs a merged one has `fixes: NNN` in the front matter. -->
- YYYY-MM-DD PO: created
