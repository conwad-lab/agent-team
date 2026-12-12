---
id: rulebook-AN
title: "Rulebook story. A reading budget per role: each role reads its own part and the walls, at most 2 000 words"
repo: conwad-lab/agent-team (main)
---

Rulebook story.

**Queue:** built 2026-12-12 on the human's order. AJ's plan does not touch `team/CLOUD.md`; the two share `team/WHY.md` and `assets/cloud/project-instructions.md`, and the Builder merges main in.

Lives in `backlog/` of agent-team. Base main 6d095cb (v0.8.24). Takes the next free patch version when built. Asked for by Conny 2026-12-05 ("Priset blev inlåsningen i Projects och en regelbok som är sex gånger så lång. Detta behöver vi åtgärda"). The lock-in half is stories AJ and AK; this is the length half.

## Outcome
A role that starts work in cloud mode is told to read at most 2 000 words of rulebook: its own part, the walls that bind it, and nothing written for another role or for local mode. No rule is removed and no wall changes; text moves, and what a role does not need at the start becomes reference it looks up by rule id. The budget is measured by a script and held by the Judge, so it cannot grow back unnoticed.

## Why
- Measured 2026-12-05 at 6d095cb: a Builder is told to read `TEAM.md` (1 165 words), `roles/coder.md` (1 125) and all of `CLOUD.md` (3 429), about 5 700 words; a Judge about 5 850. The upstream fltman/agent-team at 3d523bf gives the same roles 1 150 and 1 120. Of `CLOUD.md` the Builder needs § Who runs what, § Builder, § Quota and § Walls: about 1 250 words.
- `CLOUD.md` opens with "`TEAM.md`, the role files and the templates hold except where this file says otherwise; the launchers, `bin/` wait loops and the watchdog are not used". Every cloud role therefore reads local-mode instructions and has to work out which of two documents wins. That is reading a model has to do before any work, on every thread, in every provider.
- [C1] caps `CLOUD.md` only. Since v0.8.0 it has held at about 3 450 words while `SETUP.md`, `RUNNER.md`, `CODEX-CLI.md`, `CLAUDE-API.md` and the role files grew: the cap moved text sideways instead of making a role's reading shorter.
- The first Codex-as-Coordinator trial (tb-site, 2026-12-05) read the rulebook correctly, so length is not yet a failure. It is cost on every start and the first thing that breaks when Gemini or Mistral take a role (AF, AG).

## Signal
`bin/reading` prints, per role and mode, the files and sections the role is told to read and their word count. After the story: every cloud role at or under 2 000. Baseline 2026-12-05: Coordinator, Builder and Judge each over 5 000. Second reading, at the next retro: the count of papercuts and Judge findings of the kind "followed a local-mode instruction in cloud mode" or "missed a rule that stood in another role's section", before and after.

## Acceptance criteria
- [ ] **A reading list per role.** One file, `team/READING.md`: for each role and mode (cloud Coordinator, Builder, Judge; the host loops' Judge and planner; local PO, Architect, Coder, Reviewer) the exact files and `##` sections to read at start, and the line that starts a thread or a loop names that list and nothing else.
- [ ] **`bin/reading [role] [mode]`** resolves the list to text, prints the word count per item and the total, and exits 1 when a cloud role's total is over `READING_BUDGET` (default 2 000) or when a listed file or section does not exist. `tests/reading.test.sh` covers both exits and runs in the suite.
- [ ] **Every rule a role must follow is in its reading.** Each rule id in `WHY.md` gains the roles it binds; the test fails when a rule that binds a role stands outside that role's list. A rule may be listed for a role as reference (`on demand: <when>`) only if the role's list says when to open it.
- [ ] **Cloud and local are separated.** A cloud role reads no sentence about clones, launchers or `bin/wait-for`; `CLOUD.md`'s "hold except where this file says otherwise" is gone because nothing is left to except. Local mode reads exactly what it reads on main.
- [ ] **Moved, not rewritten.** § Data changes, § Human approval and § Walls keep every condition word for word wherever they land; the PR body has the table old place → new place, as in story E. No rule id disappears, `WHY.md` loses no line.
- [ ] **[C1] measures what is read.** The cap becomes: a `Rulebook story.` may not raise any cloud role's `bin/reading` total above the budget, and the Judge runs the script on the default branch and on the head. The `CLOUD.md` word cap stays until this story's Signal has been read once, then goes in a later story.
- [ ] Product repos need no change beyond the submodule pin; `assets/cloud/project-instructions.md` names the reading lists in its thread-start lines.

## Human-merge and Operatör
The text of § Walls and § Human approval moves, so the merge workflow's `rules` class sees a red change whatever the diff's intent: the PR gets a merge card that names it. Plan attack before the build ([F5]). No Operatör step.

## Out of scope
- Removing rules. The retro's "What can be removed?" ([R4]) stays the way a rule leaves.
- Shortening `SETUP.md`, `RUNNER.md` and the install texts the human reads.
- The provider series (AC, AE to AH) and AJ, AK. This story touches none of their files except pointers.

## Log
- 2026-12-05: written in the thread "Minska beroendet av Claude". Word counts taken with `wc -w` and a per-section count of `CLOUD.md` at 6d095cb, and of fltman/agent-team at 3d523bf. Not checked: what the Coordinator and the host loops are told to read today beyond `CLOUD.md` (the plan's Baseline lists it), and whether 2 000 holds for the Judge once § Data changes and § Human approval are in its list; if not, the plan says so and proposes the number.
- 2026-12-12: plan written (`backlog/plan-AN-lasbudget-per-roll.md`); baseline measured at b7f9c15: Builder 5 719, Judge 5 846. Lists estimated at 1 740 to 1 960 words; the Judge is the tight one.
