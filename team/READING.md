# Reading lists

Paths in the items are relative to the agent-team root, `.claude/skills/agent-team/` in a product repo.

For a `Rulebook story.`, [C1] requires `team/CLOUD.md` to be no longer than main unless the human's ORDER row lifts the cap. Measure both versions with the same `wc -w` on the same machine.

## cloud coordinator

start:
- team/CLOUD.md § (intro)
- team/CLOUD.md § Who runs what
- team/CLOUD.md § Flow
- team/CLOUD.md § Quota
- team/CLOUD.md § Human approval
- team/CLOUD.md § Walls
- team/CLOUD.md § What reaches the human
- team/CLOUD.md § Rulebook changes
- team/TEAM.md § The work order
- team/roles/architect.md § What a good plan looks like

on demand:
- team/TEAM.md § Rules — when you write a commit, a PR body, a review or a comment, and before you push
- team/CLOUD.md § Routines — when this thread is the daily routine run
- team/ROUTINE-ORDERS.md — when planning a story for Codex
- team/CLOUD.md § Data changes — when the story holds a data change
- team/templates/codex.md — when posting an order or a review request
- team/templates/story.md — when writing a story or its Log line after a merge
- team/CLOUD.md § Runner and minutes — when the repo has `runner: mini`
- team/CLOUD.md § Builder — when running a plan attack, handling a CLI order or checking readiness for the Judge
- team/CLOUD.md § Judge — when handling a board PR, a merge exception, a merge on agreement or an escalation
- team/WHY.md § Kept — when interpreting review-only branches or batched review requests in `bin/watch`
- team/CODEX-CLI.md § Rules — when planning or posting a CLI order or handling its outcome
- team/CODEX-CLI.md § When the poller is down — when `bin/watch` lists `poller-down`
- team/PARTS.md § Rules — when considering `## Parts` for the plan
- team/CLAUDE-API.md § Rules — when the host loop plans a story or judges a PR

## cloud builder

start:
- team/CLOUD.md § (intro)
- team/CLOUD.md § Who runs what
- team/CLOUD.md § Builder
- team/CLOUD.md § Quota
- team/CLOUD.md § Runner and minutes
- team/CLOUD.md § Walls
- team/TEAM.md § Rules
- team/TEAM.md § Review is a dialogue
- team/roles/coder.md § Scope
- team/roles/coder.md § Never
- team/roles/coder.md § Papercuts

on demand:
- team/CLOUD.md § Data changes — when the story holds a data change
- team/CLOUD.md § Human approval — when the Judge or the Coordinator names a card
- team/templates/response.md — when writing the response file
- team/templates/codex.md — when posting `@codex` text
- team/PARTS.md — when the plan has `## Parts`
- team/CODEX-CLI.md § Rules — when `builder: codex-cli`
- team/CLOUD.md § What reaches the human — when passing a message to the human through the Coordinator
- team/CLOUD.md § Flow — when another story is in flight, a plan attack is required or the PR passes to or from the Judge
- team/CLOUD.md § Judge — when disputing a Codex finding
- team/CLOUD.md § Rulebook changes — when building a `Rulebook story.`

## cloud judge

start:
- team/CLOUD.md § (intro)
- team/CLOUD.md § Who runs what
- team/CLOUD.md § Judge
- team/CLOUD.md § Quota
- team/CLOUD.md § Human approval
- team/CLOUD.md § Walls
- team/CLOUD.md § Rulebook changes
- team/TEAM.md § Review is a dialogue
- team/roles/reviewer.md § Standards
- team/roles/reviewer.md § Never

on demand:
- team/TEAM.md § Rules — when you write a commit, a PR body, a review or a comment, and before you push
- team/TEAM.md § The rulebook — when the diff touches AGENTS.md, .team/team.md, REVIEW.md or .team/roles/*
- team/CLOUD.md § Data changes — when the PR holds a data change
- team/templates/review.md — when writing the review file
- team/CLOUD.md § What reaches the human — when passing a message to the human through the Coordinator
- team/CLOUD.md § Flow — when routing a verdict
- team/CLOUD.md § Builder — when checking readiness or whether a required check is green
- team/CLOUD.md § Runner and minutes — when reviewing a workflow or the repo has `runner: mini`
- team/PARTS.md § Rules — when the plan has `## Parts`
- team/CLAUDE-API.md § Rules — when the host loop judges a PR

## cloud attacker

start:
- team/TEAM.md § If you attack a PR
- team/TEAM.md § Rules
- team/TEAM.md § Review is a dialogue

## host judge

start:
- team/CLOUD.md § (intro)
- team/CLOUD.md § Who runs what
- team/CLOUD.md § Judge
- team/CLOUD.md § Quota
- team/CLOUD.md § Human approval
- team/CLOUD.md § Walls
- team/CLOUD.md § Rulebook changes
- team/TEAM.md § Review is a dialogue
- team/roles/reviewer.md § Standards
- team/roles/reviewer.md § Never

on demand:
- team/TEAM.md § Rules — when you write a commit, a PR body, a review or a comment, and before you push
- team/TEAM.md § The rulebook — when the diff touches AGENTS.md, .team/team.md, REVIEW.md or .team/roles/*
- team/CLOUD.md § Data changes — when the PR holds a data change
- team/templates/review.md — when writing the review file
- team/CLOUD.md § What reaches the human — when passing a message to the human through the Coordinator
- team/CLOUD.md § Flow — when routing a verdict
- team/CLOUD.md § Builder — when checking readiness or whether a required check is green
- team/CLOUD.md § Runner and minutes — when reviewing a workflow or the repo has `runner: mini`
- team/PARTS.md § Rules — when the plan has `## Parts`
- team/CLAUDE-API.md § Rules — when the host loop judges a PR

## host planner

start:
- team/CLOUD.md § (intro)
- team/CLOUD.md § Who runs what
- team/CLOUD.md § Flow
- team/CLOUD.md § Walls
- team/CLOUD.md § Rulebook changes
- team/ROUTINE-ORDERS.md
- team/TEAM.md § The work order
- team/roles/architect.md § What a good plan looks like

on demand:
- team/TEAM.md § Rules — when you write a commit, a PR body, a review or a comment, and before you push
- team/templates/plan.md — when writing the plan
- team/templates/story.md — when writing the story

## local product-owner

start:
- team/TEAM.md
- team/roles/product-owner.md

## local architect

start:
- team/TEAM.md
- team/roles/architect.md

## local coder

start:
- team/TEAM.md
- team/roles/coder.md

## local reviewer

start:
- team/TEAM.md
- team/roles/reviewer.md
