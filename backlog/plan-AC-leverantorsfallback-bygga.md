---
id: rulebook-AC
verdict: plan
---

# Plan AC (v0.8.25): the build role moves to the next provider when the quota is spent

Story: `backlog/story-AC-leverantorsfallback-bygga.md`. Repo conwad-lab/agent-team, base main 81e7ad6. Branch `rulebook/v0.8.25-provider-failover`.

## Approach
- **One small lib.** `bin/provider-lib` is sourced by the poller. It owns the provider list per role, the quota pattern table per backend and the cooldown files; the pollers own nothing about quota any more. AE (Judge and planner) and AF/AG (new backends) reuse it unchanged.
- **Same run, next provider.** In `bin/codex-cli-poll` the single `codex exec` call becomes a loop over the providers `provider_pick` gives: run, and if the run failed and `provider_quota` matches its output, cool the provider down, reset the worktree and take the next. Every guard after the run (Hinder line, Test before commit, Proof, diff guard, token scan) stays below the loop and runs once, on the provider that finished.
- **Claude backend as a function.** `run_claude` copies the invocation shape of `run_claude` in `bin/claude-api-poll` (key from Keychain, scrubbed env, no GitHub token, budget flag, ledger), inside the order's worktree and with the order's prompt on stdin. Duplication of ~20 lines is accepted: sourcing `claude-api-poll` is not.
- **All out is a withdraw, not a bounce.** The existing `withdraw` path (delete the claim comment, exit 0) plus one deduplicated waiting comment.

## Estimate
size: M
risk: human-merge
files: 9
codex-rounds: 3
builder: codex-cli — Conny's standing choice while Claude's Max is tight (2026-11-26..29); a `Rulebook story.` otherwise builds on Claude. The work order settles every choice
codex-model: astra — human-merge risk, touches the poller that runs on the host
model: standard — the Claude thread only starts the poller order and reads the PR

## Baseline
`wc -w team/CLOUD.md` = 3 429 at 81e7ad6. `tests/*.test.sh`: 12 files, all green. `grep -c 'codex exec' bin/codex-cli-poll` = 1 (the call to replace).

## Files
- `bin/provider-lib`: new, sourced, no top-level side effects
- `bin/codex-cli-poll`: source the lib, config, the provider loop, claim/outcome lines, withdraw on all-out
- `bin/claude-api-poll`: the same admission step (reserve before a run, correct after), so judge, planner and fallback builds share one budget
- `bin/codex-cli-install`: write `BUILD_PROVIDERS`, `PROVIDER_COOLDOWN_MIN`, `BUILD_BUDGET_USD`, `CLAUDE_MODEL_astra`, `CLAUDE_MODEL_sol` when absent; make sure `bin/provider-lib` sits beside the poller (see Risks)
- `assets/codex-cli/codex-cli.env.example`: the same keys with comments
- `team/CODEX-CLI.md`: § Providers, one clause in § Rules "Run limits"
- `team/CLAUDE-API.md`: one pointer line
- `team/WHY.md`: [V1]–[V3]
- `tests/provider.test.sh`: new; `tests/codex-cli.test.sh`: three cases
- `assets/cloud/project-instructions.md`: version v0.8.25; `README.md` if it lists `bin/` files

## Work order
```
Goal: bin/codex-cli-poll continues a build order with the next provider in BUILD_PROVIDERS when the run's provider reports its quota spent, and withdraws (never bounces) when all are out.
May touch:
bin/provider-lib
bin/codex-cli-poll
bin/claude-api-poll
bin/codex-cli-install
assets/codex-cli/codex-cli.env.example
team/CODEX-CLI.md
team/CLAUDE-API.md
team/WHY.md
tests/provider.test.sh
tests/codex-cli.test.sh
assets/cloud/project-instructions.md
README.md
Steps:
1. Create bin/provider-lib (Bash 3.2, `set` options untouched, only function definitions). Functions: provider_known NAME (codex|claude, else non-zero); provider_cool_file NAME (echoes "$WORK_DIR/.provider-out.NAME"); provider_cooling NAME (0 while the file's epoch is in the future; an expired file is deleted, but the history file `.provider-hist.NAME` is kept); provider_pick LIST (echoes the first name of the space-separated LIST that is not cooling, else nothing); provider_quota NAME OUTFILE (0 when OUTFILE matches the backend's table, case-insensitive. codex: `usage limit|rate limit|too many requests|\b429\b|quota`. claude: `credit balance is too low|usage limit|rate limit|\b429\b|overloaded|quota`); provider_cool NAME OUTFILE (reads an end time from OUTFILE when it holds `try again at <ISO time>` or `resets at <ISO time>`, else now plus PROVIDER_COOLDOWN_MIN minutes, doubled for each earlier quota hit recorded in `.provider-hist.NAME` (one line: hit count and time of the last hit) when that last hit is under 6 hours old, capped at 360; writes the epoch and updates the history file; the history is separate from the cooldown file, so it survives the cooldown's expiry); provider_ok NAME (removes both files). Use only `date -u`, `date -j -f` fallback for macOS parsing, no GNU-only flags.
2. In bin/codex-cli-poll: source "$(dirname "$0")/provider-lib" next to the other setup (resolve symlinks the way the script already finds its own path, if it does); read BUILD_PROVIDERS (default "codex"), PROVIDER_COOLDOWN_MIN (default 60), BUILD_BUDGET_USD (default 3), CLAUDE_MODEL_astra, CLAUDE_MODEL_sol (defaults claude-opus-5-5, claude-sonnet-5-5); exit 2 naming any list entry that provider_known rejects, as MAX_RUNS is validated today.
3. Replace the single `codex exec -m "$RUN_MODEL" -s workspace-write -o "$LAST" -` subshell and its stall/time-limit loop (lines around 399-428) by a loop `for` over providers: P=$(provider_pick "$LEFT"); none: go to step 5. For `codex` run exactly the code that is there now. For `claude` call a new function run_claude with the same time limit and kill handling: it runs `claude -p` with the prompt from stdin under `env -u GH_TOKEN -u GITHUB_TOKEN -u GH_ENTERPRISE_TOKEN -u GITHUB_ENTERPRISE_TOKEN ANTHROPIC_API_KEY=<Keychain item agent-team-claude-api-key> CLAUDE_CODE_SUBPROCESS_ENV_SCRUB=1`, `--model` from the map for the order's Model name, `--max-budget-usd "$BUILD_BUDGET_USD"`, `--permission-mode acceptEdits`, the same allowed tools as run_claude in bin/claude-api-poll, in the worktree, and writes its last message to $LAST; it respects ACTIVE_UNTIL, DAILY_CAP_USD and `.credits-out` the way claude-api-poll does (read the same files, same ledger format; admission is atomic: take a `mkdir` lock `$LEDGER_DIR/.spend.lock` (short wait, stale after 60 s), sum today's ledger rows, refuse when the sum plus this run's whole budget exceeds DAILY_CAP_USD, else append a row with the whole budget as a reservation, release the lock, and after the run append one correcting row `actual - budget` carrying the reservation's own UTC date (spend_admit returns the date with the reservation, spend_settle takes it as an argument; never today's date at settle time) (a killed or crashed run keeps the full reservation); both pollers use this same function, so put it in bin/provider-lib as `spend_admit ROLE BUDGET` / `spend_settle ROLE BUDGET ACTUAL DATE` and make bin/claude-api-poll's judge and planner calls use them in place of its `under_cap` + `ledger`, keeping its ledger format and file; the claude backend reads the ledger path and cap from claude-api.env; treat a missing key as "provider not available": skip it, log it). The stall watch applies to codex only (claude has no sessions dir): for claude the time limit alone.
4. After a run: when CRC is non-zero, no time/stall kill happened and provider_quota NAME $OUT is 0: provider_cool NAME $OUT; remove NAME from LEFT; `git -C "$WT" reset --hard -q && git -C "$WT" clean -fdxq`; set SWITCHED_FROM; log "provider NAME: quota, next"; continue the loop. A run that exits 0, or fails without a quota match, leaves the loop and goes on to the Hinder-line check below unchanged; on exit 0 call provider_ok NAME. Put `provider: NAME` and, when SWITCHED_FROM is set, `switched from SWITCHED_FROM: quota` into the outcome comment (done, blocked and bounced all) and into the draft PR body's last line; the claim comment keeps its text.
5. All providers out (loop ended with LEFT empty and no run finished): remove the worktree and its local branch `cli/$RUN_ID` first (the same removal `finish` does, without posting an outcome), then call withdraw with reason "all providers out" after posting one comment `codex-cli: waiting, all providers out until <earliest end time, ISO UTC>` signed as the other comments, unless the issue's newest `codex-cli: waiting` comment already names that same time. The poller never bounces for this.
6. In bin/codex-cli-install and assets/codex-cli/codex-cli.env.example add the five keys with comments, written only when absent (the file already has a pattern for keeping old values: reuse it), and make the installer copy or link bin/provider-lib wherever it places bin/codex-cli-poll (read the installer first; if the poller runs from the clone, nothing to copy).
7. team/CODEX-CLI.md: new § Providers after § Rules: the list, the order, the cooldown (reset time or 60 minutes doubling to 6 hours), one try per provider per order, the comment lines, `waiting`, how to add a provider (a name in provider_known, a pattern row, a run function), and that Claude-backend builds cost API credits within the existing caps. Add to § Rules "Run limits": "A provider whose quota is spent is skipped and the run goes on with the next in BUILD_PROVIDERS [V1]–[V3]". team/CLAUDE-API.md: one line pointing to § Providers. team/WHY.md: [V1] provider layer and lists, [V2] cooldown with no retry loop (a quota is a fact for an hour, not a reason to call again), [V3] quota is not a bounce (2026-11-23/26/14: manual moves, `codex exited N` told the Builder the order was wrong), each ending "still needed if: ... — kept". Version line v0.8.25.
8. tests/provider.test.sh: source bin/provider-lib with a temp WORK_DIR; cases: pick order; cooling skipped; stale file removed; cool with a reset time in the output; quota, expiry (set the file's epoch in the past), pick, quota again doubles (the sequence, not two calls in a row); provider_ok clears; quota table hit and miss for both backends; provider_known rejects `foo`; spend_admit: two concurrent admissions with $3 left and $3 budgets, exactly one succeeds (start both in the background); settle corrects the ledger, and a reservation made before UTC midnight and settled after it corrects the reservation's day, not the new one (fake the date through an env override); a stale lock is taken over. tests/codex-cli.test.sh: three new cases with a fake `codex` that prints `You've hit your usage limit` and exits 1 and a fake `claude` that writes the expected file: (a) switch, outcome has `provider: claude` and `switched from codex: quota`; (b) both fake CLIs report quota: claim comment deleted, exactly one `waiting` comment, no bounce comment, and no worktree directory or `cli/*` branch left behind; (c) a fake codex that fails with test-red output does not start claude. Reuse the harness helpers that are there.
Proof: tests/provider.test.sh — bash tests/provider.test.sh && bash tests/codex-cli.test.sh
Must not: commit or push; touch any file not under May touch; add dependencies; change existing tests to make them pass; call any provider twice in one order; add a retry loop around a provider that reported quota; put the API key or any token on a command line, in a log or in a comment; touch team/CLOUD.md
```

## Tests
- `bash tests/provider.test.sh`, `bash tests/codex-cli.test.sh`, then all `tests/*.test.sh`; `wc -w team/CLOUD.md` unchanged (the file is not touched).
- Not tested on a real Mac (bash 3.2, `date -j`, Keychain, the real CLIs): the Operatör runs the install line and `bin/codex-cli-poll --dry-run` once, and a Conny-side check that `claude` is signed in with the API key item.
- Signal: next real quota hit.

## Risks / watch out for
- The reset-time parse is best effort: when the output has no time the 60-minute doubling applies. A provider that returns quota text in a normal answer would be misread: the check is only on failed runs.
- A Claude-backend build costs API credits (`BUILD_BUDGET_USD` per run, shared `DAILY_CAP_USD`); with the key missing the list degrades to `codex` alone and logs it.
- The shared budget lock is also a change in `bin/claude-api-poll` (judge and planner). It keeps its ledger file and format, so the Operatör needs no migration; the dry-run tick must still pass.
- Family rule (AE): AC does not choose the Judge. A PR built by Claude is judged by Claude until AE adds the rule; the outcome line `provider:` is what AE reads.
- Guard paths: the PR gets a merge card, as for every poller change.

## Out of scope
See the story: AE (Judge, planner), AF (Gemini, review fallback, story G), AG (Mistral), cloud threads.

## Plan attack
Rulebook story: Codex attacks the plan and the diff together on the PR, as for K–X.
