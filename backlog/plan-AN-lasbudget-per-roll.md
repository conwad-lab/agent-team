---
id: rulebook-AN
verdict: plan
---

# Plan AN (v0.8.28): a reading list per role, a script that holds it at 2 000 words

Story: `backlog/story-AN-lasbudget-per-roll.md`. Repo conwad-lab/agent-team, base main b7f9c15 (v0.8.27 landed as #53 and #54). Branch `rulebook/v0.8.28-reading-budget`. Build it after #49 (AC) and #50 (AD) have merged if they have not by the time the build starts: all three touch `team/WHY.md` and `assets/cloud/project-instructions.md`, and the Builder merges main in before the first push.

## Approach
- **Lists, not moves.** Nothing in `§ Data changes`, `§ Human approval` or `§ Walls` of `team/CLOUD.md` is touched: they stay where they are, word for word, and a role's reading list names them. What shrinks is what each role is told to open. The story's "table old place → new place" is therefore one line per section that does move (§ Quota, below) and "unchanged" for the rest.
- **Cloud text is made cloud-only by cutting the pointers, not the rules.** The first paragraph of `CLOUD.md` and the lines "(this section wins)", "(replaces `roles/reviewer.md` step 6)" and the like are the only places cloud text leans on local text. They go. Local-only sentences in `coder.md` that a cloud list would otherwise carry move under headings the cloud lists do not name.
- **One script holds it.** `bin/reading` resolves `team/READING.md` to text, counts words, and exits 1 on an over-budget list, a missing file or section, a rule that binds a role but is not in its reading, or a local-mode word in cloud text.
- **The measure replaces the habit.** [C1] keeps its `wc -w` cap and gains the reading budget; no new rule id, so no rule has to leave.

## Estimate
size: L
risk: human-merge (§ Walls and § Human approval stay as they are, but `team/CLOUD.md`, `team/WHY.md` and the Guard path `bin/claude-api-poll` change, so the merge workflow's `rules` class is red and the PR gets a merge card)
files: 14
codex-rounds: 3
builder: codex-cli — Conny's order 2026-12-12 ("Kör dessa jobben med Ultra"; an ORDER row wins over [T2]'s `claude` for a `Rulebook story.`); the Claude quota is spent this week
codex-model: astra — gpt-6.3-astra at reasoning effort ultra. The poller sends no effort level to `codex exec` (bin/codex-cli-poll line 407 at b7f9c15); the effort comes from `~/.codex/config.toml` on the host (`model_reasoning_effort`), which must read `ultra` when the run starts
model: light — the Claude thread only answers findings and drives fixes

## Baseline
Run 2026-12-12 at b7f9c15, `wc -w` per `##` section, the heading line left out.
- `team/CLOUD.md` 3 429 words: intro 66, Who runs what 196, Flow 369, Builder 579, Judge 522, Data changes 360, Human approval 363, Routines 394, What reaches the human 59, Quota 201, Walls 256, Rulebook changes 65.
- `team/TEAM.md` 1 165: Rules 143, The work order 60, Review is a dialogue 78. `team/roles/coder.md` 1 125: Scope 160, Never 99, Finish the work 202 (of which the Papercuts paragraph is about 100). `team/roles/reviewer.md` 1 252: Standards 207, Never 90, Steps 636. `team/roles/architect.md`: What a good plan looks like 214. `team/ROUTINE-ORDERS.md` 622.
- Today a Builder is told to read TEAM.md + coder.md + all of CLOUD.md = 5 719 words; a Judge TEAM.md + reviewer.md + CLOUD.md = 5 846 (`git show b7f9c15:<file> | wc -w`: CLOUD 3 429, TEAM 1 165, coder 1 125, reviewer 1 252, headings included).
- **Estimate of the lists below** (section counts only, before the intro and the heading lines, which add about 60 and 3 per item): Builder 1 840, Judge 1 930, Coordinator 1 740, host Judge = Judge, host planner 1 780. The Judge is the tight one. If a list is over 2 000 after the build, the levers, in this order and each only if the list says when: (1) `Rulebook changes` to on demand "when the PR's first line is `Rulebook story.`" (not for the Judge on a rulebook PR: then it is read at once; list it on demand with exactly that when), (2) `reviewer.md § Standards` bullets that only repeat § Judge, moved word for word under a new `## Reference` heading the list does not name, (3) `TEAM.md § Review is a dialogue` to on demand. Anything else: stop and list it under Hinder with the measured numbers; the story's own fallback is a different budget for the Judge, proposed by the plan, never taken by the Builder.
- Not measurable from the cloud: what the host loops (`bin/claude-api-poll`) read beyond the two prompts quoted in Files.
- Open PRs on main at plan time: #49 (v0.8.25), #50 (v0.8.26).

## Files
- `team/READING.md`: new, the lists
- `bin/reading`: new
- `tests/reading.test.sh`: new
- `team/CLOUD.md`: the intro (shorter, no "hold except where this file says otherwise"), Builder 1 and Judge 1 (name the reading list), Flow 3 and 4 (the thread-start lines name it), Judge 5 (the parenthetical about `reviewer.md` step 6), § Quota split in two, [C1]. Never longer than 3 429 words
- `team/TEAM.md`: § Modes (the cloud sentence names `team/READING.md`) and a one-line pointer under the title
- `assets/root/AGENTS.md`: line 5, for new scaffolds
- `team/roles/coder.md`: `## Papercuts` split out of `## Finish the work`, local-only sentences under a new heading
- `team/roles/reviewer.md`, `team/roles/architect.md`: only where the forbidden-word check in `bin/reading` finds a local sentence in a section a cloud list names
- `team/WHY.md`: `binds:` and `home:` on every id line, [C1] line updated
- `assets/cloud/project-instructions.md`: thread-start lines name the lists; version line v0.8.28
- `bin/claude-api-poll`: the two prompts (JUDGE_PROMPT, PLAN_PROMPT) name the lists
- `tests/claude-api.test.sh`: the expectations on those two prompts, if any
- `README.md`: one line each for `bin/reading`, `tests/reading.test.sh`
- `backlog/story-AN-lasbudget-per-roll.md`: Queue line and Log line (done in the plan's PR)

## Work order
```
Goal: give every cloud role a reading list of at most 2 000 words in team/READING.md, hold it with bin/reading and tests/reading.test.sh, and keep every rule, every wall and every condition word in place.
Run on: gpt-6.3-astra at reasoning effort ultra (the host's Codex setting, not an order line).
May touch:
team/READING.md
bin/reading
tests/reading.test.sh
team/CLOUD.md
team/TEAM.md
assets/root/AGENTS.md
team/roles/coder.md
team/roles/reviewer.md
team/roles/architect.md
team/WHY.md
assets/cloud/project-instructions.md
bin/claude-api-poll
tests/claude-api.test.sh
README.md
Steps:
1. Read team/CLOUD.md, team/TEAM.md, team/roles/coder.md, reviewer.md, architect.md, team/ROUTINE-ORDERS.md, team/WHY.md, bin/claude-api-poll lines naming CLOUD.md and the story and plan first. Do not edit § Data changes, § Human approval or § Walls of team/CLOUD.md at all, not a byte.
2. team/CLOUD.md § Quota: split in two sections without changing a word of the rules. `## Quota` keeps the first bullet ([Q1]); a new `## Runner and minutes` after it takes the bullets [Q2], [Q3], [Q4] unchanged.
3. team/READING.md. One `## <mode> <role>` heading per list, modes `cloud`, `host`, `local`; under it `start:` then one line per item, `- <path> § <heading text of a ## section>` or `- <path>` for a whole file, then optionally `on demand:` and lines `- <path> § <heading> — when <condition>`. A section runs from its `##` line to the next line that begins `# ` or `## `, its own heading line counted. Lists, exactly:
   cloud coordinator, start: team/CLOUD.md § (the intro, before the first ##, written as item `team/CLOUD.md § (intro)`), Who runs what, Flow, Quota, Human approval, Walls, What reaches the human, Rulebook changes; team/TEAM.md § The work order; team/roles/architect.md § What a good plan looks like. On demand: team/CLOUD.md § Routines — when this thread is the daily routine run; team/ROUTINE-ORDERS.md — when planning a story for Codex; team/CLOUD.md § Data changes — when the story holds a data change; team/templates/codex.md — when posting an order or a review request; team/CLOUD.md § Runner and minutes — when the repo has `runner: mini`.
   cloud builder, start: team/CLOUD.md § (intro), Who runs what, Builder, Quota, Runner and minutes, Walls; team/TEAM.md § Rules, Review is a dialogue; team/roles/coder.md § Scope, Never, Papercuts. On demand: team/CLOUD.md § Data changes — when the story holds a data change; team/CLOUD.md § Human approval — when the Judge or the Coordinator names a card; team/templates/response.md — when writing the response file; team/templates/codex.md — when posting `@codex` text; team/PARTS.md — when the plan has `## Parts`; team/CODEX-CLI.md § Rules — when `builder: codex-cli`.
   cloud judge and host judge, the same list, start: team/CLOUD.md § (intro), Who runs what, Judge, Quota, Human approval, Walls, Rulebook changes; team/TEAM.md § Review is a dialogue; team/roles/reviewer.md § Standards, Never. On demand: team/CLOUD.md § Data changes — when the PR holds a data change; team/templates/review.md — when writing the review file.
   host planner, start: team/CLOUD.md § (intro), Who runs what, Flow, Walls, Rulebook changes; team/ROUTINE-ORDERS.md; team/TEAM.md § The work order; team/roles/architect.md § What a good plan looks like. On demand: team/templates/plan.md, team/templates/story.md — when writing them.
   local product-owner, architect, coder, reviewer: start = team/TEAM.md and the role's own file, whole; no budget. This is what each reads on main; change nothing for them.
4. bin/reading, Bash 3.2, `set -euo pipefail`. Usage `bin/reading [--root DIR] [role] [mode]`; no role: every list. Root defaults to the repo root (`$(dirname "$0")/..`), and in a product repo the team files are found under `.claude/skills/agent-team/` when `--root` is the product repo. For each list it prints one line per item with its word count (`wc -w` of the resolved text, no counting of the `on demand:` lines in the total), then `total <n> of <budget>`, then the on-demand items with their counts and their `when`. Exit 1, with the reason on stderr, when: a `cloud` or `host` start total exceeds `READING_BUDGET` (default 2000); a file or section does not exist; an on-demand line has no ` — when ` part; a rule id in WHY.md has `binds: <roles>` naming a cloud role (`coordinator`, `builder`, `judge`) but no start or on-demand item of that role comes from the rule's `home:` file and contains `[ID]` (a reference to the id in another file does not count; a role whose rule has its home in a file or section outside its list gets that section as an on-demand item with a when, e.g. [K8]'s `team/CODEX-CLI.md § When the poller is down` for the coordinator, when `bin/watch` lists `poller-down`); a WHY.md line that begins with `[` has no `binds:` field; a cloud or host start item contains one of `wait-for`, `launcher`, `watchdog`, `tmux`, ` clone`, `coder/`, `reviewer/`, `Seat:`, `bin/po-wait` (case-sensitive, outside code fences too). Exit 0 otherwise. Local lists are checked for existence only.
5. team/WHY.md: append ` — binds: <roles> — home: <path>` to every line that begins with `[`; `home` is the file whose text states the rule (the occurrence where the id ends the rule's sentence or bullet, not a mid-sentence reference such as `(see [K8])`), `—` for `none`; roles a comma-separated subset of `coordinator, builder, judge`, `none` for a line whose status is `cut` or `merged into`. A rule binds the role that its sentence tells to act, or every role it names; a sentence with no subject binds all three. Where a rule binds a role but its id is not in that role's reading, in this order: correct the binding if the sentence does not address that role; list the section on demand with a when; move the sentence word for word into a section the role reads without making team/CLOUD.md longer. Add nothing else to WHY.md except the updated [C1] line.
6. Local-mode text out of cloud reading. Run bin/reading; for each forbidden-word hit in a cloud or host start item: in team/CLOUD.md, team/TEAM.md, architect.md, reviewer.md change the sentence only if it is a pointer and not a rule; otherwise move it word for word under a heading no cloud list names. In team/CLOUD.md: the intro becomes the three sentences "`.team/team.md` says `mode: cloud`: the team runs as Claude Code Projects threads plus Codex on GitHub. The human picks outcomes and answers cards, from the phone; nothing else waits for them. [M1] Rule ids are explained in `team/WHY.md`; your reading list is in `team/READING.md`." (nothing about what holds or is not used); Builder 1 keeps "Branch `feat/NNN-slug` from main, push it at once." and replaces only the file list after it with "Read the story, the plan, `AGENTS.md` and your reading list (`team/READING.md` § cloud builder)."; Judge 1 keeps `gh pr checkout <n>` and reads "Read the story, the plan, `AGENTS.md`, your reading list (`team/READING.md` § cloud judge) and the file Team settings names under Review checks (where it and your list differ, it wins)." Change only the file-reading clauses of a step, never an action in it; Flow 3 and Flow 4 say "follow `team/READING.md` § cloud builder" and "§ cloud judge" in place of the CLOUD.md section names; Judge 5 loses the words "(replaces `roles/reviewer.md` step 6)". In coder.md: `## Papercuts` is a new section holding the Papercuts paragraph of `## Finish the work` word for word; the rest of Finish the work stays; add nothing to Scope or Never.
7. team/TEAM.md § Modes: the last sentence becomes "Cloud mode: the reading lists are in `$TEAM/READING.md`; a cloud role reads its own list and not this file." Add one line directly under the title, before the first paragraph: "Cloud mode (`.team/team.md` says `mode: cloud`): stop reading here and read your list in `$TEAM/READING.md`." Product repos' own AGENTS.md (`assets/root/AGENTS.md` line 5 says to read this whole file) are the human's and are not changed by a pin bump: that line is why this pointer comes first. In assets/root/AGENTS.md change line 5 to "**Read `.claude/skills/agent-team/team/READING.md` now and the list for your role and mode; local mode: `team/TEAM.md`.**" keeping the rest of the paragraph. Existing product repos get the new AGENTS line in their own bump PRs (out of scope here; the Coordinator names it in each repo's next bump story).
8. [C1] in team/CLOUD.md becomes exactly: "A `Rulebook story.` may not make `team/CLOUD.md` longer (product repo: the file in `.claude/skills/agent-team/team/` at the old and new pin) or raise a cloud role's `bin/reading` total above `READING_BUDGET`. The Judge requests changes when the head's `wc -w` exceeds the default branch's or `bin/reading` on the head reports a total over budget (where main has no script, the head's run alone decides), unless the human's ORDER row lifts it. A new rule gets an id and a `WHY.md` line; the review file answers `Remove: <rule id and why>` or `Remove: nothing, because <reason>`. [C1]" (94 words against 65 now). Update the [C1] line in WHY.md the same way. Length budget for team/CLOUD.md, which must stay at most 3 429 words: the intro saves about 19, Judge 5's cut about 5, the new `## Runner and minutes` heading costs 3, C1 costs 29, the reading pointers in Builder 1, Judge 1, Flow 3 and Flow 4 cost what they cost. Run `wc -w team/CLOUD.md` after each of steps 2, 6 and 8. If the file is longer than 3 429, shorten the sentences you wrote in steps 6 and 8 first (the pointers, never a rule), then stop and list the overshoot under Hinder; do not shorten any other rule and never a sentence of § Data changes, § Human approval or § Walls.
9. assets/cloud/project-instructions.md: the lines that start a thread ("följ CLOUD.md § Builder", "följ CLOUD.md § Judge", and the coordinator's own reading) name `team/READING.md` § cloud builder / cloud judge / cloud coordinator and nothing else; version line v0.8.28. bin/claude-api-poll: in JUDGE_PROMPT replace "Follow CLOUD.md § Judge: read team/CLOUD.md (…) and AGENTS.md, then the story, the plan, the whole diff against the default branch (origin/%s), and team/roles/reviewer.md (this prompt wins where they differ)" by the same sentence with "read the items team/READING.md lists under `host judge`" in place of the two file names (keep the path remark for product repos); in PLAN_PROMPT replace "Follow team/CLOUD.md § Flow steps 1-2 and team/ROUTINE-ORDERS.md" by "Read the items team/READING.md lists under `host planner`, and follow § Flow steps 1-2". Change nothing else in that script. Adjust tests/claude-api.test.sh only where it asserts the old wording.
10. tests/reading.test.sh, same style as tests/part-check.test.sh: (a) real tree: bin/reading exits 0 and every cloud and host total is at most 2000; (b) READING_BUDGET=100 exits 1; (c) in a temp copy of the tree, a list naming a missing section exits 1; (d) a temp WHY.md line with `binds: builder` for an id that is not in the builder's reading exits 1, and so does one whose id occurs in the builder's reading only as a reference from a file other than its `home:`; (e) a WHY.md line without `binds:` exits 1; (f) a start item with the word `wait-for` exits 1; (g) an on-demand line without a when exits 1; (h) `wc -w team/CLOUD.md` is at most 3429.
11. README.md: two lines.
12. In the PR body: the table of lists with their measured totals, the on-demand totals, and one line per section that moved (§ Quota only), and the answer to [C1]'s `Remove:` line.
Proof: tests/reading.test.sh — bash tests/reading.test.sh && bin/reading
Must not: commit or push; touch any file not under May touch; edit § Data changes, § Human approval or § Walls of team/CLOUD.md; remove or reword a rule id's sentence except where step 6 and 8 say so; add dependencies; change tests to make them pass; make team/CLOUD.md longer than 3 429 words; change bin/codex-cli-poll or any other bin script; put a line that begins `Model:` anywhere in the order; invent a different budget for any role (a list over 2 000 after the levers: Hinder with the measured numbers).
```

## Tests
`bash tests/reading.test.sh && bin/reading`; `bash tests/claude-api.test.sh`; `wc -w team/CLOUD.md` ≤ 3 429.

## Risks / watch out for
- The Judge list is the tight one (about 1 960 words with headings); the levers in Baseline are ordered.
- Text a role needs sits in a section a list leaves out (the `binds:` check finds only what carries an id). A rule without an id that a cloud role relies on, in a section no list names, is invisible to the script: the Judge compares the lists with the old reading (TEAM.md, role file, CLOUD.md) once by hand and says so in the review file.
- `bin/claude-api-poll` is a Guard path and #49 edits it too. Merge main in before the first push; take both sides.
- Effort `ultra` is a host setting. If it was reset to `medium`, the run still passes the Proof; say so in the response file.

## Out of scope
- Removing rules; shortening SETUP.md, RUNNER.md, CODEX-CLI.md; the provider series; `bin/codex-cli-poll`.
- Dropping the `CLOUD.md` word cap: after the Signal has been read once.

## Suggestions for PO
- An `Effort:` line in the poller's order header (Guard path, own story) so that ultra is a per-order choice and not the host's default.

## Plan attack
Codex, PR #55 at 4458303, 2026-12-12. Answers by the Coordinator:
- M1 (step 6 drops the branch, push and checkout actions and the Review checks file): changed in plan. Step 6 now replaces file-reading clauses only and keeps `gh pr checkout`, the branch-and-push line and the Review checks file.
- M2 (product AGENTS.md tells agents to read the whole TEAM.md): changed in plan. A one-line cloud pointer goes first in TEAM.md, `assets/root/AGENTS.md` line 5 is updated for new scaffolds, and each existing product repo's own AGENTS line follows in its next bump story. What an old AGENTS line makes an agent read first is not counted by `bin/reading`; the PR body says so.
- S1 (reference-only false positive, e.g. [K8] in Routines): changed in plan. `home:` per rule in WHY.md, the check needs the role's item to come from that file, and a test for the false positive.
- S2 (baseline word counts): disputed — `git show b7f9c15:<file> | wc -w` gives CLOUD 3 429, TEAM 1 165, coder 1 125, reviewer 1 252, headings included, so the 5 719 and 5 846 and the 3 429 cap hold. The per-section figures in Baseline leave the heading line out; the plan says so. Command added to Baseline.
- S3 (relative cap per role): changed in plan. A total is compared with the budget only; the CLOUD.md cap stays relative.
- S4 (no baseline on main for AN's own review): changed in plan. [C1] says the head's run alone decides where the default branch has no `bin/reading`.
- Codex P2 on 44eac56 (C1 grows 65 to 119 words while the intro saves 19, so the cap cannot hold): changed in plan. C1 is fixed at 94 words in step 8, the length budget is spelled out there, and the Builder checks `wc -w` after steps 2, 6 and 8.
