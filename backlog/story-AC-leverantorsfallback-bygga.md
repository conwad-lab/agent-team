---
id: rulebook-AC
title: "Rulebook story. v0.8.25: the host poller moves a build order to the next provider when the quota is spent"
repo: conwad-lab/agent-team (main)
---

Rulebook story.

Lives in `backlog/` of agent-team (the repo has no `.team/`). Patch version v0.8.25, base main 81e7ad6 (v0.8.24, story AB). Asked for by Conny 2026-11-29 ("har vi fått till detta fullt ut? Det blir tydligt när vi har fått slut på tokens i claude, codex samt att vi kanske vill nyttja gemini och mistral framåt") and approved with "ja" on the Coordinator's proposal. First of a series, see Out of scope; story G (Gemini reserve reviewer) is folded into AF.

## Outcome
When the builder's provider runs out (usage limit, quota, HTTP 429), `bin/codex-cli-poll` goes on with the next provider in an ordered list for the build role, in the same tick, without a bounce, a card or a human move, and the order's outcome comment says which provider built it. When every provider in the list is out, the order stays unclaimed and waits, with one comment, instead of bouncing.

## Why
- 2026-11-23 and 2026-11-26 the Claude Max plan hit its ceiling and everything was moved by hand: Judge and planner to API credits (story AB), builds to Codex. 2026-11-14 and 15 the Codex quota was spent and PRs stalled on cards (story J, `codex-quota`).
- Today a spent Codex quota inside `codex exec` ends as `bounce "codex exited N"`: the Builder is told the build failed, which is wrong (nothing was wrong with the order) and costs a round.
- Quota is a property of the provider, not of the story. One shared list per role is the one place to say "Codex first, then Claude, later Gemini, later Mistral", and the one place a new provider is added.
- A series, not one story (the PO rule: one story = one plan = one PR): AC is the layer and the build role with the two backends that already exist (Codex CLI, Claude Code headless). Judge and planner, Gemini, Mistral and the review fallback each reuse the layer and follow as AE, AF, AG.

## Signal
Next time a provider's quota is spent while an order is open: the order's outcome comment names a second provider, `runs.log` shows the quota line and the switch, and nobody moved anything by hand. Read in `runs.log` and on the story issue. Baseline 2026-11-23/26: every switch was manual; a quota-spent Codex run bounced as `codex exited 1`.

## Acceptance criteria
- [ ] **Provider layer.** A sourced file `bin/provider-lib` (Bash 3.2: no associative arrays, no mapfile) with: `provider_pick ROLE` (first name in the role's list that is not cooling down), `provider_quota NAME OUTFILE` (0 when the provider's output shows its quota is spent: one pattern table per backend, e.g. Codex `usage limit`, `rate limit`, `429`, `quota`; Claude `credit balance is too low`, `usage limit`, `429`, `overloaded`), `provider_cool NAME [UNTIL]`, `provider_ok NAME`. A quota match in an exit-0 run with a finished `Hinder:` line is ignored: only a failed run is checked.
- [ ] **Cooldown, no retry loop.** On a quota hit the provider gets `WORK_DIR/.provider-out.<name>` holding an end time: the reset time when the output names one, else `PROVIDER_COOLDOWN_MIN` (default 60) doubling on each hit in a row up to 360 (the hit history survives the cooldown's expiry, so quota → expiry → quota doubles), cleared by the first success. A provider in cooldown is skipped without being called. Never a second call to a provider in the same tick after it said quota.
- [ ] **Config.** `~/.config/agent-team/codex-cli.env` gets `BUILD_PROVIDERS="codex claude"` (order = preference; one name = today's behaviour) and `PROVIDER_COOLDOWN_MIN`; `assets/codex-cli/codex-cli.env.example` and `bin/codex-cli-install` write them when absent and keep an existing value on a re-run. Unknown names in the list make the poller exit 2 with the name.
- [ ] **Backends.** `codex`: today's `codex exec` unchanged. `claude`: `claude -p` headless in the same worktree, under the same rules as `bin/claude-api-poll` (API key from the Keychain item `agent-team-claude-api-key`, `CLAUDE_CODE_SUBPROCESS_ENV_SCRUB=1`, no GitHub token, `--max-budget-usd` from `BUILD_BUDGET_USD`, the shared ledger and `DAILY_CAP_USD` with an atomic admission (a lock, the run's whole budget reserved before it starts, corrected after), used by `bin/claude-api-poll` too so concurrent builds and the Judge never overshoot the cap, `.credits-out` stops it, `ACTIVE_UNTIL`). The order's `Model: astra|sol` maps to a Claude id by two config lines `CLAUDE_MODEL_astra`, `CLAUDE_MODEL_sol` (defaults `claude-opus-5-5`, `claude-sonnet-5-5`, from `MODELS.md`). Both backends get the same prompt and the same work order, and the same guards after the run (Hinder line, Test before commit, Proof, the diff guard, the token scan).
- [ ] **Quota is not a bounce.** When the run's provider hit its quota: the worktree is reset (`git reset --hard`, `git clean -fdx`), the provider cools down, and the same claim continues with the next provider in the list (one outcome comment at the end, no second claim). The claim comment and the outcome comment say `provider: <name>` and, after a switch, `switched from <name>: quota`. Each provider gets at most one try per order.
- [ ] **All out.** When every provider in the list is cooling down or has just failed with quota: the worktree and its branch are removed and the claim is withdrawn (the order stays pending, no bounce), the issue gets one comment `codex-cli: waiting, all providers out until <time>` (not repeated while the same end time stands), and a later tick takes the order when a provider is back.
- [ ] **Not the same as a real failure.** A non-quota failure (test red, no Hinder line, time limit, stall, guard) bounces as today and does not start another provider.
- [ ] **Docs.** `team/CODEX-CLI.md` gets § Providers (the lists, the cooldown, the switch, what the comments say, how to add a provider); `team/CLAUDE-API.md` gets one pointer line; `team/CODEX-CLI.md` § Rules "Run limits" mentions the quota switch. `team/WHY.md` gets ids [V1]–[V3] (layer and lists; cooldown without retry loop; quota is not a bounce), each with a "still needed if". [C1]: `team/CLOUD.md` is not longer than on main (3 429 words at 81e7ad6); it is not touched if nothing needs to point at the new section.
- [ ] **Tests.** `tests/provider.test.sh` (new) covers the lib: pick order, cooldown set and cleared, doubling, pattern table, unknown name. `tests/codex-cli.test.sh` gets cases with a fake `codex` that answers quota: switch to a fake `claude`, the outcome names both; both out: claim withdrawn, one waiting comment, no bounce; a test-red run does not switch. All `tests/*.test.sh` pass.
- [ ] Version line v0.8.25 in `assets/cloud/project-instructions.md`; `README.md` agrees.

## Human-merge and Operatör
`bin/codex-cli-poll`, `bin/codex-cli-install` and `team/CODEX-CLI.md` are guard paths: the PR gets a merge card. After merge the Operatör runs the install line once (keeps all values, adds `BUILD_PROVIDERS`) and checks that the Claude API key from story AB is in the Keychain; without it the list works as `codex` only.

## Out of scope
- **AE:** the same layer for Judge and planner in `bin/claude-api-poll` (Claude API → Codex as Judge when the credits are gone, never the builder's own family on a PR).
- **AF:** Gemini (`agy`) as a backend for build, judge and the blind review when Codex cannot review (absorbs story G and its Argon gate).
- **AG:** Mistral as a backend (a CLI trial first, same gate as G).
- Switching the cloud Builder and Judge threads (they run on the Max plan and are the Coordinator's to start; the model map and § Routine 2 cover them).
- Switching `@codex review` on GitHub: it has no CLI and no model choice.
- More than one host (still exactly one `ENABLED=1`, [K4]).

## Log
- 2026-11-29: written in the thread "Byt leverantör automatiskt när kvoten tar slut" on Conny's "ja". Builder is Codex/Astra by Conny's standing choice while Claude's Max usage is tight; normally a `Rulebook story.` builds on Claude.
