---
name: agent-team
description: A multi-model agent team — Product Owner, Architect and Reviewer on Claude (Fable 5.2), Coder on Codex (GPT) — that lives in the project as a pinned git submodule and works from separate clones, one terminal per role, coordinating only through git. /agent-team init sets up the workspace, /agent-team status shows the board, /agent-team upgrade bumps the pinned version.
argument-hint: "init [--name project] | status | upgrade"
disable-model-invocation: true
allowed-tools: Bash, Read, Write, Edit, Glob, Grep
---

# agent-team

One repo, one clone per role, one terminal per clone. All communication is git. The team itself — roles, templates, launchers, rulebook — is this submodule at `.claude/skills/agent-team`, pinned per project, so two projects can run different team versions without ever touching each other.

```
<workspace>/
├── team          launcher: ./team po | architect | coder [N] | reviewer | status | log | add coder
├── po/           clone · Product Owner · Fable 5.2 · writes .team/backlog/  on main
├── architect/    clone · Architect     · Fable 5.2 · writes .team/plans/    on main
├── coder/        clone · Coder         · Codex     · code on feat/NNN-*, PRs, .team/notes/
└── reviewer/     clone · Reviewer      · Fable 5.2 · .team/reviews/ on the PR branch + gh pr review
```

Inside every clone:

```
.claude/skills/agent-team/   this submodule: SKILL.md, bin/, team/{TEAM.md,roles,templates}
AGENTS.md                    project conventions + pointer to team/TEAM.md   (Codex reads this)
CLAUDE.md                    "read AGENTS.md"
.team/                       team.md (human, models, pinned version) + the lanes: backlog/ plans/ notes/ reviews/
```

Status is never written — it is derived from git and GitHub (`bin/status`). Each role writes only in its own lane, so nothing conflicts. Architect, Coder and Reviewer run unattended: `bin/wait-for <role>` blocks until the board has something in their lane, so a pushed story flows through plan → PR → review with no nudging. The human talks to the PO and merges, unless `merge: auto`.

Arguments given: `$ARGUMENTS`

## `init`

You are being run inside the first clone, which must be named `po/` and already contain this submodule (that is how you got here). Run:

```bash
bash .claude/skills/agent-team/scripts/init.sh [--name "<project name>"]
```

It scaffolds `AGENTS.md`, `CLAUDE.md` and `.team/` if missing, commits and pushes (the commit records this skill's `git describe` version), clones `architect/`, `coder/`, `reviewer/` next to `po/` with the submodule checked out, sets each clone's git author to its role, and writes `../team`.

Then open `AGENTS.md` and fill in **Project conventions** (stack, test command, lint) from what you can see in the repo — ask only if you cannot tell. Commit and push. Tell the user, briefly:

```
cd <workspace>
./team open        # four windows; every role starts working, the three workers wait on the board
./team board       # the board, auto-refreshing
```

`./team po` etc. start a single role by hand. Use approved launcher/provider effort settings and the project’s model map (`team/MODELS.md`).

## `status`

Run `.claude/skills/agent-team/bin/status` and show it.

## `upgrade`

```bash
git submodule update --remote .claude/skills/agent-team
git -C .claude/skills/agent-team describe
```

Show the user what changed (`git -C .claude/skills/agent-team log --oneline <old>..<new>`), then commit the new pointer: `team: agent-team → <version>`, push. The other clones pick it up on their next start (`bin/_start` runs `git submodule update`). Update the `team:` line in `.team/team.md` in the same commit. From v0.6.0: copy `workspace/open-team.sh` and `workspace/stop-team.sh` into the workspace; move project specifics from `.team/roles/*.md` into `AGENTS.md` § Team settings (see `assets/root/AGENTS.md`) and delete the overrides — an override replaces the whole role and hides the upgrade; if the submodule URL changed, run `git submodule sync` in every clone.

## Why it is shaped like this

- **The team is a submodule, not a global install.** Version compatibility is per project: a project pins the team it was built with and upgrades when it chooses. Any fresh clone of the project has the whole team; nothing lives in `~/.claude`.
- **Separate clones.** Four sessions in one working directory step on each other the moment the Coder checks out a branch. Clones are dumb and robust; GitHub is the hub.
- **Derived status, lanes.** Story → ready, plan → planned, branch → in-progress, PR → in-review, review decision → approved / changes-requested, merged → done. PO → `backlog/`, Architect → `plans/`, Coder → code + `notes/`, Reviewer → `reviews/`. Nothing to sync, nothing to conflict on.
- **A different model reviews.** Different mistakes. Never the same family as the Coder.
- **Short role files.** Frontier models get worse with over-prescriptive instructions. Per-project tweaks go in `AGENTS.md` § Team settings, never in `.team/roles/` overrides, which replace the whole role and hide upgrades. The cloud rulebook `team/CLOUD.md` follows the same rule: one rule in, one out, each rule's incident in `team/WHY.md` (from v0.8.0).
- **Agents sign their work** and never pose as the human. **The human merges**, unless `merge: auto` lets the Reviewer (cloud: the Judge) merge what it approves. In cloud mode the Judge merges Human-merge paths and rulebook PRs on agreement with Codex; the human gets a decision card only when they disagree, Codex could not review, or a path needs a named human (**Human-only paths**). In cloud mode no agent session runs the merge: the Judge asks for it with an `agent-team-merge: <sha>` comment and the repo's merge workflow merges that head (`team/CLOUD.md` § Walls).
