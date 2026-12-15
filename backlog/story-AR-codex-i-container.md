---
id: rulebook-AR
title: "Rulebook story. v0.8.31: Codex and the gates run in a container on the mini, with network on and no secrets inside"
repo: conwad-lab/agent-team (main)
---

Rulebook story.

Lives in `backlog/` of agent-team. Patch version v0.8.31, after AQ (both change `bin/codex-cli-poll` and `team/CODEX-CLI.md`; parked-until AQ merged). Asked for by Conny 2026-12-15 (thread "Utred varför Astra kör utan nät"): "Astra får nät och kör testerna själv i en container på minin."

## Outcome
Astra runs with network in a container on the Mac mini and runs the repo's tests itself, including those that need network (registry, Go modules, a database in the same container). The token and the human's macOS login are not reachable from where Codex's code runs, which also closes the gap [K5] names today ("Test before commit runs the code Codex wrote … can read the Keychain").

## Why
- 2026-12-15 investigation: offline Codex cannot run network tests, Lighthouse, renders or Go/Python dependency fetches; those end `blocked` or `bounced`. AQ fixes the npm part; the rest needs network.
- Upstream (fltman/agent-team) gives Codex full access and relies on the human merging. We run unattended, so the boundary must be a container, not trust: the OrbStack container is already named "later hardening" in `team/CODEX-CLI.md`; the mini has OrbStack (gratis personlig licens, Conny 12-14).
- With network on and a prompt-injectable repo text, the risk is exfiltration. What is inside the container is only: the worktree copy (private repo code that Codex already sends to OpenAI), and a read-only copy of Codex's own sign-in file. No GitHub token, no Keychain, no home directory.

## Signal
Baseline 2026-12-15: a mondmodel order whose test needs network ends `blocked` ("no network") or `bounced: test red`. After merge, on the mini: `bin/codex-cli-poll --dry-run --container` prints the `docker run` line it would use, and a real order whose tests need network ends `done` with `Test before commit: green`; `docker run … env` inside shows no `GH_TOKEN`/`GITHUB_TOKEN`; the Keychain item is unreadable from inside.

## Acceptance criteria
- [ ] New config `CODEX_CONTAINER=1` and `CODEX_IMAGE` in `codex-cli.env` (default off; the MacBook and any host without Docker keep today's behaviour). With it on, `codex exec` runs as `docker run --rm` (OrbStack) with: the run's worktree as a copy mounted read-write at `/work` (the worktree's `.git` is a file pointing outside, so the poller mounts an export of the tree, `git worktree`'s checkout without `.git`, and commits from the host side as today), a read-only copy of the Codex auth file only, `-e` of nothing else, no host mounts besides those, CPU and memory limits (`CODEX_CONTAINER_LIMITS`), `--cap-drop ALL`, non-root user, `-s danger-full-access` inside (the container is the boundary).
- [ ] Network: on inside the container. Optional egress allowlist via `CODEX_EGRESS` (a list of domains; implemented as an HTTP(S) proxy sidecar or the image's own filter); default is open egress, and the story's Why states the exfiltration risk plainly in `team/CODEX-CLI.md`.
- [ ] The install command (AQ) runs inside the container before Codex and before each gate, because the exported tree has no `node_modules`.
- [ ] **Test before commit** and the Proof run in the same container, not on the host, so the code Codex wrote never runs with the Keychain in reach. The poller's token handling is unchanged (host only: claim, push, comments).
- [ ] The image: `assets/codex-cli/Dockerfile` (Node 22, Go, Python 3, git, jq, chromium for renders; no `gh`, no `sudo`), built by `bin/codex-cli-install --container` and pinned by digest in the env file; the install prints the one command the human runs (`docker build`) and checks `docker info`.
- [ ] Prompt changes again: network available, run everything the repo's checks need; no `git push`, no credentials.
- [ ] Failure modes: Docker not running = `bounced: container host down` and one `poller-down`-style card line; container killed at the run's time limit and stall watch (the watch reads the same session files, mounted at the same place, or the container's own log).
- [ ] Tests in `tests/codex-cli.test.sh` with a fake `docker` (records its arguments): the argument list has no `GH_TOKEN`, no `~/.config`, no Keychain, no home mount; `CODEX_CONTAINER=0` keeps the old `codex exec -s workspace-write` line; Test before commit goes through the container; guard and push stay on the host. All `tests/*.test.sh` pass.
- [ ] `team/CODEX-CLI.md` (§ Keys, § Install; the "does not protect against" paragraph rewritten), `team/WHY.md` (new id, [K5] amended), version v0.8.31; `team/CLOUD.md` not longer than on main.
- [ ] Operator row after merge (Conny, on the mini): `bin/codex-cli-install --container`, then `bin/codex-cli-poll --dry-run --container` and one real order in a repo with a network test.

## Out of scope
- A Docker socket in the container, or the container starting other containers.
- Moving the Claude API loop or the runner into containers.
- A per-repo image (one image first; add toolchains by editing the Dockerfile).
- Egress filtering beyond the optional allowlist.

## Log
- 2026-12-15: written by the thread "Utred varför Astra kör utan nät" on the Coordinator's note after Conny's ja; recommended second in line after AQ.
