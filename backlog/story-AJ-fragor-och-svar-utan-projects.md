---
id: rulebook-AJ
title: "Rulebook story. The host loops ask the human on GitHub when the cloud Coordinator is out"
repo: conwad-lab/agent-team (main)
---

Rulebook story.

Lives in `backlog/` of agent-team. Base main 6d095cb (v0.8.24; AC and AD are in `backlog/`, AC built and in review). Takes the next free patch version when it is built. Asked for by Conny 2026-12-05 ("en obalans i användandet och en inlåsning i project beta i claude … när jag slår i taket med veckans användning så stannar arbetet av") and approved for writing with "Ja, skriv storyn" on the card the same evening. Second leg of the provider series: AC, AE, AF and AG make each role's model exchangeable; this story makes the human's way in exchangeable. The letter AI is skipped on purpose.

## Outcome
When the cloud Coordinator is out (Max plan spent, Projects down), a team repo that has room for a story but no decided **Kö** row still gets its question to the human and still gets the answer: the host opens one issue labelled `decision` in that repo, the human answers with one line in GitHub's mobile app, and a script with no model in it moves the chosen **Förslag** row to **Kö** through a `board:` PR. The planner loop then plans it and Codex builds it as today. The daily digest is readable on GitHub the same morning. No cloud thread and no Max-plan run is needed anywhere on that path; the `board:` PR is still judged by the host's judge loop (`CLAUDE-API.md` [A2], API credits) until AE gives that loop a second provider.

## Why
- Building, the first review, judging and planning already run on the host Mac without the Max plan (`CODEX-CLI.md`, `CLAUDE-API.md`, story AB). What still exists only in Claude Projects is the human's way in: decision cards, the yes that moves a row from **Förslag** to **Kö** ([R1]), and the digest (`~/Library/Logs/agent-team/routine-digest.md`, which only the cloud Coordinator reads).
- `ROUTINE-ORDERS.md` rule 6 is where the work stops: a repo with room and no decided Codex row gets one digest line, "No card, no **Förslag** row". With the Coordinator out, nobody turns that line into a question, so the planner loop has nothing to plan and Codex has nothing to build. 2026-11-23 and 2026-11-26 this waited for the Sunday reset or a manual move.
- The answer has to work from a phone without Claude. GitHub's app is the one surface every provider's loop can read and the human already has.
- One team with exchangeable parts, not one team per provider: four rulebooks would drift within a week ([C1], story E).

## What this story does not change
[H1] to [H7] stand as written. A GitHub comment still never approves a merge ([H4]): the host loops and the cloud threads post under the human's own login ([W5]), so a comment by that login does not prove the human wrote it. Every card in the [H1] list (a disagreement, no Codex review, **Human-only paths**, a red rule change, an escalation) still waits for a card in the project. Only decisions that move no wall are taken on GitHub here, and the list of what an answer can do is closed.

## Signal
One day with the cloud Coordinator deliberately silent (or the next day the Max plan is spent): every repo that had room and no decided row has a `decision` issue by the routine's run, each answered issue is followed by a merged `board:` PR and a planner PR without anyone opening Claude, and the digest of that day is on GitHub. Read in the issues, `runs.log` and the board. Baseline 2026-12-05: zero such questions reach the human outside the project; the digest of 2026-12-05 lists 40 stalls that nobody outside Claude was asked about.

## Acceptance criteria
- [ ] **Asking.** A host script with no model, `bin/decide`, run by its own launchd job (the routine's host job is not in the rulebook, see the plan's Baseline): for each repo in `DECIDE_REPOS` whose **Kö** on the default branch has no unchecked row, whose **Förslag** has at least one row that may be offered, and that has no open `board:` PR (`ROUTINE-ORDERS.md` rule 1(d)), open one issue `Beslut: nästa rad i <repo>?` labelled `decision`, unless one is already open. The body holds at most three **Förslag** rows, top down, each as `A:`, `B:`, `C:` with the row's text as it stands in `ORDER.md` and nothing else from outside the repo, then `V: vänta`, then one line saying what happens with no answer (nothing; asked again in the next digest). Signed as the rulebook says.
- [ ] **Answering.** The answer is the newest comment on that issue by a login in `DECIDE_ALLOW` whose first line is exactly one letter the body offers (case ignored). Anything else is data and is ignored. Text from GitHub is never evaluated ([A1]).
- [ ] **Acting, closed list.** `A`, `B` or `C`: the script moves exactly that row from **Förslag** to the end of **Kö** in `.team/ORDER.md`, byte for byte, in a `board:` PR labelled `judge-claude` (so the judge loop takes it), comments the PR link on the issue and closes it. `V`: it comments `Väntar` and closes the issue; the same question is not opened again for `DECIDE_QUIET_DAYS` (default 7). If the row no longer stands under **Förslag** as the issue quoted it, the script changes nothing, says so on the issue and closes it. Nothing else can follow from an answer: no merge line, no label on a PR, no order, no file outside `.team/ORDER.md`.
- [ ] **Not a wall.** A row that by its own text is a `Rulebook story.`, a `Retro:` or `Minne:` row ([R5]), a data change ([D0]) or names **Human-only paths** is never offered (`DECIDE_SKIP_RE`, a first net; the row a human picks still meets `ROUTINE-ORDERS.md` rule 2, the plan, Codex, the Judge and every wall); it stays for a card. The phase never posts `agent-team-merge:` and `tests/` proves it by grepping the phase.
- [ ] **Digest on GitHub.** After the routine's run the host posts the digest as one comment on a standing issue `Digest` in `DIGEST_REPO`, none on a quiet day ([M2]). The script refuses to start when `DIGEST_REPO` is public, and replaces anything token-shaped with `[redacted]` ([A6]).
- [ ] **Open questions are visible.** `bin/watch` lists an unanswered `decision` issue older than 72 hours as a stall `decision-waiting`, sharing the one stall card ([R7]).
- [ ] **Config and install.** `DECIDE_ALLOW`, `DECIDE_REPOS`, `DECIDE_QUIET_DAYS`, `DECIDE_SKIP_RE`, `DECIDE_KEYCHAIN_ITEM`, `DIGEST_REPO`, `DIGEST_FILE` and `DECIDE=1|0` in the host config (`codex-cli.env`), written by the installer when absent and kept on a re-run. `DECIDE=0` is today's behaviour.
- [ ] **Docs.** A new `team/DECISIONS.md` (rules [G1]–[G6], each with a "still needed if" in `WHY.md`); `ROUTINE-ORDERS.md` rule 6 and `CODEX-CLI.md` point to it. [C1]: `CLOUD.md` is not touched (3 429 words at 6d095cb); [R11] already sends the reader to `ROUTINE-ORDERS.md`.
- [ ] **Tests.** A new `tests/decide.test.sh` with a fake `gh`: question opened once and not twice; an answer by a login outside the list ignored; a second line of text ignored; `A` moves exactly one row and nothing else in the diff; a changed row changes nothing; `V` quiets the question; a public `DIGEST_REPO` refused. All `tests/*.test.sh` pass.

## Human-merge and Operatör
The phase lives beside `bin/claude-api-poll` and the routine's host job, which are guard paths, and it adds a second way for the human's yes under [R1] to arrive. That is a rule about what counts as the human's word: the PR gets a merge card that names it, whatever the merge workflow's classes say. After merge the Operatör runs the install line once and creates the labels and the `Digest` issue it prints.

What this does not protect against, said plainly: whoever holds a token for the human's login can answer a question. The closed list is therefore limited to one thing an agent could already propose, and its result still passes the Judge, Codex and every wall before code merges. Story AK removes this limit.

## Out of scope
- **AE** (written as a proposal): Judge and planner move from the Claude API to Codex when the credits are out, never the builder's own family on a PR. Needed for the path above to be free of Claude; independent of this story.
- **AK — wall approvals without Projects.** The agents move to the agent account (`SETUP.md` § Walls in full), the human's login is left to the human, and a ruleset requires that login's review on **Human-only paths**. Then a tap on Approve in GitHub's app is the human's own act and can replace the card in [H4]. Red rule change; needs its own plan attack.
- **AL — fix orders without a Builder thread.** A bounce or a Codex finding on a `codex-cli` PR is turned into a `codex-cli: fix` order by the host loop, at most twice per PR, then `needs the human`.
- **AM — standing rules out of the project memory.** Conny's standing decisions (merge without a card when recommended, "fortsätt till målet", model choices) move to a file in the rulebook or the vault that every provider's loop reads; the project memory keeps a pointer.
- Voice (the röstbrygga drawing of 2026-12-05) and any chat surface for Gemini or Mistral: a way in on top of this, not instead of it.
- More than one host ([K4]).

## Log
- 2026-12-05: written in the thread "Minska beroendet av Claude" on Conny's card answer. Read for it: `team/CLOUD.md`, `team/CLAUDE-API.md`, `team/ROUTINE-ORDERS.md`, `bin/claude-api-poll` and `backlog/` at 6d095cb, and the digest of 2026-12-05. Not checked: which host job runs the routine today and its script name (the plan's Baseline settles where the phase goes), and whether an agent account exists.
- 2026-12-05, planning (plan AJ): four changes to the criteria, each from the Baseline. (1) The phase is its own script and launchd job, because the routine's host job (`se.agent-team.routine-daily`, set up by hand 2026-12-01) is not in the rulebook. (2) The trigger is an empty **Kö**, which a script can read; whether an unchecked row is "decided" (rule 2) takes a model, and such a repo keeps its digest line. (3) `CLOUD.md` is left untouched instead of gaining a pointer. (4) The Outcome names the judge loop: a `board:` PR needs § Judge 0, which today is the Claude API loop. New finding: GitHub sends no push for what one's own login posts, so with `agent-account: none` the question is only pulled, not pushed; `DECIDE_KEYCHAIN_ITEM` lets the script post as an agent account once one exists (Operatör).
