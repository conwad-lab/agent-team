---
id: rulebook-BA
verdict: plan
---

# Plan BA: push economy and model ids

Story: `backlog/story-BA-push-economy-models.md`. Base main, branch `rulebook/ba-push-economy-models`.

## Estimate
size: S
risk: the merge workflow and `team/CLOUD.md` are Guard paths, so this is not a green rule change; it merges on agreement (Judge plus a clean review). The edit to the workflow is a comment and one 404 match. #94 also changed the stderr split in `has()` and job `merge`'s `.team` lookup (not described in plan AZ).

## Steps
1. `team/CLOUD.md`: [B16] in § Builder 7, [J13] in § Judge 4; other text trimmed so the file keeps main's word count. `team/WHY.md`: [B16] and [J13]. `team/SETUP.md` step 10: the optional **Pushes per PR** line and the daily push budget.
2. Model ids as in the story.
3. `agent-team-merge.yml` (both copies): the `has()` comment; the AGENTS.md lookup's 404 match.
