---
id: rulebook-AF1
title: "Rulebook story. v0.8.41: agy (Gemini) builds in the poller's container when Codex's quota is spent, off until a trial on the host is green"
repo: conwad-lab/agent-team (main)
---

Rulebook story.

Lives in `backlog/` of agent-team (the repo has no `.team/`). Patch version v0.8.41 base main 1888672 (AC3, v0.8.40). First part of AF ("agy as the next provider"), which Conny ordered after AC on 2026-12-21 ("kör på plan"). AF is split in two: AF1 is the provider in the poller (this story); AF2 is the Coder loop's hand-over of its story to the poller (`backlog/forslag-af-overlamning-coder.md`, the Judge's M1–M3 and S1–S2 from #96), which has a point only once a host runs with agy switched on.

## Outcome
A host whose `BUILD_PROVIDERS` says `codex agy` builds an order with Gemini (`agy`, model `gemini-helium-medium`) in the same claim when Codex's quota is spent, instead of waiting for the reset. agy runs only in the poller's container, with a sign-in made inside the container, and is switched on by the human after one trial command on the host is green. Until then nothing changes: the default list is `codex`.

## Why
- 2026-12-21 to 2026-12-26: Codex's weekly quota is spent and every `codex-cli` order waits five days, while the Gemini quota stands at 88 %.
- The trial of 2026-12-21 (story 140, mondmodel): `gemini-helium-medium` built working code in 2 minutes, but agy needed full access to the Mac mini to run unattended. That must be walled in before any automation.
- agy on macOS signs in through the Keychain, which no build may reach. Whether it can sign in inside a Linux container without a keyring is not tried; the story builds everything around that question and makes the answer one command.

## Decided frames (Coordinator, 2026-12-24)
- agy runs only in the poller's container, never on the host, with no fallback to the host.
- Conny's Keychain is never mounted.
- The Claude API is not a fallback. Dignify and Dignami are outside (their hosts simply do not list agy).
- Gemini never reviews its own builds.
- The threshold is 10 % of Gemini's quota left.
- Off by default until the trial on the Mac mini is done; this story does not touch the mini.

## Signal
After the trial is green and the human has added `agy` to the list: the next time Codex's quota is spent with an order open, the issue gets `codex-cli: done` with `provider: agy` and `switched from codex: quota` instead of a `waiting` comment. Baseline: `codex-cli: waiting, all providers out until <time>`.

## Acceptance criteria
- [x] `agy` is a known provider in `bin/provider-lib`: its quota line (`error: … quota reached`), the reset span `Resets in 31h0m14s` read as an end time, and `provider_usage_left` (the lowest `remaining` percentage in `agy usage`'s text).
- [x] Off by default: `BUILD_PROVIDERS` stays `codex` in the env example and the installer never adds `agy`; with `AGY_HOME` in place and Codex out, an unlisted agy is never called.
- [x] Only in the container: `agy` listed without `CODEX_CONTAINER=1`, without `AGY_HOME`, or with an `AGY_HOME` whose resolved path (symlinks, `..`, doubled slashes followed) is the home folder or a parent of it, or is or lies under `~/Library`, `~/.gemini` or `~/.codex`, or cannot be resolved, stops the poller with exit 2 before any call; the installer refuses the same before it makes or mounts anything. No code path runs agy on the host.
- [x] The sign-in is the container's own: a run and a usage reading mount the tree (or an empty directory) and a throwaway copy of the resolved `AGY_HOME` (never a link to it), nothing else; no token, no Keychain, no Codex sign-in, no `-e`. The sign-in's token values never leave the host: redacted from comments and PR text, and a diff that holds one is stopped by the push guard.
- [x] A run: prompt on stdin, `--model AGY_MODEL`, `AGY_FLAGS`, `--output-format json`, `--print-timeout`; only exit 0 with `status: SUCCESS` is a finished run and its `response` gives the Hinder line; gates, guard, push and outcome as for Codex.
- [x] 10 %: before agy is called `agy usage` is read in a container (trusted 15 minutes); at `AGY_MIN_LEFT` or less, or unreadable, agy is not called and the order waits. A dry run asks nothing.
- [x] agy's own quota cools it down for the span it names; with Codex out too, the order waits with one comment and nothing bounces.
- [x] A build agy made carries `Built-by: agy (<model>)` in each of its commits and in the PR body, so `bin/model-review` and the merge workflow refuse a Gemini review of it (both already read that mark); the outcome says `provider: agy` and agy's model.
- [x] The trial is one command: `bin/codex-cli-install --agy` (image with agy, `agy login --no-browser` inside the container into `AGY_HOME`, then the check) and `bin/codex-cli-poll --agy-check` (sign-in, usage, one prompt; exit 0 only when all three hold; builds and posts nothing). Neither turns agy on.
- [x] `team/CODEX-CLI.md` § agy and § Install step 5; `team/WHY.md` [V5], [V6]; `team/CLOUD.md` untouched.
- [x] N5 from #96: alert markers of a stop that ended over a week ago are removed.
- [x] Tests: `tests/provider.test.sh`, `tests/provider-local.test.sh`, `tests/codex-cli.test.sh`; all `tests/*.test.sh` green. Version v0.8.41.

## Merge
Guard paths (`bin/codex-cli-poll`, `bin/codex-cli-install`, `bin/provider-lib`, `bin/provider-local`, `team/CODEX-CLI.md`). No `@codex review` is asked for (quota out until 2026-12-26); the Coordinator arranges the Judge and decides whether a card is needed.

## Operatör (after merge, at the Mac mini; this is the trial)
1. `cd ~/agent-team-builds/agent-team && git pull`
2. `bin/codex-cli-install --agy` — builds the image with agy, asks you to sign agy in inside the container (a link, then a code), runs the check. Nothing is switched on.
3. Read the three lines of the check. All three green: agy can sign in and answer in a Linux container without the Keychain.
4. Run `bin/codex-cli-poll --agy-check` again the next day: still green means the copied sign-in survives a day.
5. Only then, to switch on: `BUILD_PROVIDERS="codex agy"` in `~/.config/agent-team/codex-cli.env`.
Not green at 3 or 4: change nothing and send the printout to the Coordinator.

## Out of scope
- **AF2:** the Coder loop hands its story to the poller when Codex is out (`backlog/forslag-af-overlamning-coder.md`).
- A Gemini reserve for reviews (story AW covers it), agy as Judge or planner (AE), Mistral (AG).
- N6 and N7 from #96 (the alert text after a guessed cooldown; `PROVIDER_GH` left in a test): they sit in the local loops' files, see `backlog/forslag-ac2-granskningsrester.md`.
- Choosing the Gemini model per order; a host fallback of any kind.

## Log
- 2026-12-21: Conny "kör på plan" (AC first, then AF). Trial of agy models on story 140.
- 2026-12-24: AC1 (#89) and AC2 (#96) merged. AF split into AF1 and AF2; AF1 written and built in the thread "Bygg med Gemini när Codex är slut".
