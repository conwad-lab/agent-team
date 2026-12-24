---
id: rulebook-BA
title: "Rulebook story. One push per round, and Opus 5.6, Sonnet 5.6 and Fable 5.2 as the standard model ids"
repo: conwad-lab/agent-team (main)
---

Rulebook story.

Found 2026-12-24: the free Vercel plan allows 100 deployments a day for the whole account, and the limit was hit at 08:28Z after about 64, 31 and 3 deployments in mondmodel, relationsmodellen-site and unghud-site. Every push to a PR branch is one deployment, cancelled ones included (Coordinator, 2026-12-24 08:32Z). Conny stays on the free plan (cmsg_016Rw4YNn4Cnv18u3K3Ttc76H5xgpSjMSGKbqYqn8aXaSU).

## Outcome
A PR branch gets one push per round, and the standard model ids are current. The Coordinator's push budget (SETUP.md step 10) keeps the account under 100 deployments a day.

## Rule
- [B16] (§ Builder 7): one push per round (fix, tests and response file in one commit); merge the default branch only when the merge step names the branch behind. [J13] (§ Judge 4): one push per round. An optional Team settings line **Pushes per PR: <n>** is described in SETUP.md step 10; it is not in CLOUD.md.
- Models: `bin/claude-api-poll` and `assets/claude-api/claude-api.env.example` default to `claude-opus-5-6` (planner) and `claude-sonnet-5-6` (judge); `bin/po`, `bin/architect`, `bin/reviewer` and `assets/team/team.md` default to `claude-fable-5-2` (they stood on 5-1 while the map said 5-2); the example map in `team/MODELS.md` and the example in `team/templates/response.md` follow. Opus: Conny's message of 2026-12-24 (cmsg_016Rw4YNn4Cnv18u3K3Ttc76XNjSDyFioLHoeZa9rJ77Ab). Sonnet: Conny's yes on a decision card, 10:36Z. Fable 5.2 was already the map's value. No tier changes. Test fixtures keep their old ids.
- Judge nits from #94: the comment above `has()` no longer says a caller checks the kind (it does not); the AGENTS.md lookup of job `auto` matches only gh's own `gh: Not Found (HTTP 404)` line. One broad `HTTP 404` match stays, in the check of a receipt's run (`2>&1` merges the streams there); not part of this story.

## Acceptance criteria
- [ ] CLOUD.md is not longer than main (tests/reading.test.sh h); `bin/reading` passes.
- [ ] The whole test suite passes.
- [ ] Both copies of the merge workflow are identical.
