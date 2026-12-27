---
id: NNN
verdict: request-changes
---
<!-- verdict: approve | request-changes | escalate — the board reads this line from the PR branch. Keep it current on re-review.
     approve only with no Must or Should fix open. escalate: a Must or Should fix still disputed after the third round (add ## Escalation). -->

# Review NNN — <title>

PR: #<n> · YYYY-MM-DD

## Must fix
- `file:line` — what · why · suggested fix

## Should fix
-

## Nits
-

## Evidence
| Acceptance criterion | Shown by (test, command + output, screenshot) | Result |
|---|---|---|
| | | |

## Codex findings
<!-- Cloud mode: every Codex finding and every Builder dispute, one line each: valid — fixed · valid — still open (→ Must fix) · not valid — <reason>. -->
-

## What I checked
- tests run:
- tried to break:
- counter-test: <!-- [J13] When the story has a `Counter-test:` criterion: the fault you planted yourself, the check that went red and where it ran.
     On the host Mac you cannot reach: ask the Coordinator for a run there (a device thread or the local loop) and cite its receipt; the human
     is asked only for production. Not shown: a Must fix. The PR changes a gate, the merge workflow, a guard, a wall, a release step
     or a host script's own test and the story has no criterion: a Must fix. Otherwise `none`. -->
- scope vs story:

## Papercuts
<!-- One line per step of this review that failed or needed a workaround: YYYY-MM-DD | reviewer | what failed | workaround | open. Leave empty if none. -->

<!-- The Coder answers in .team/reviews/NNN-slug.response.md: one line per M/S point, `fixed in <sha>` or `disputed — <reason>`. -->
