---
id: rulebook-AR
verdict: plan
---

# Plan AR (v0.8.31): Codex and the gates in a container on the mini

Story: `backlog/story-AR-codex-i-container.md`. Repo conwad-lab/agent-team, base main after AQ (v0.8.30). Branch `rulebook/v0.8.31-codex-container`. `parked-until: AQ`.

## Estimate
size: M
risk: human-merge (Guard paths `bin/codex-cli-poll`, `bin/codex-cli-install`, `team/CODEX-CLI.md`; changes the security boundary, so the card names the PR and Conny reads the new "does not protect against" paragraph)
files: 8
codex-rounds: 3
builder: claude — `Rulebook story.`, Guard paths, a security boundary
model: strongest

## Approach
1. **Wrapper.** Functions `run_codex()` and `gate()` in `bin/codex-cli-poll` pick host or container by `CODEX_CONTAINER`. Container: `docker run --rm --name cli-$RUN_ID --user 1000:1000 --cap-drop ALL --security-opt no-new-privileges --memory … --cpus … -v $RUN_DIR/tree:/work -v $RUN_DIR/codex-home:/home/codex/.codex:ro-for-auth -w /work $CODEX_IMAGE bash -c …`. `$RUN_DIR/tree` is `git -C $WT checkout-index -a --prefix=…` (no `.git`); after the run the poller copies changed files back into `$WT` (`rsync --delete` excluding `.git`), then `git add -A` as today, so the commit, guard and push stay on the host. `codex-home` is a fresh dir holding only a copy of `auth.json` and a `config.toml` written by the poller (model, no MCP, `sandbox_mode = "danger-full-access"`); sessions are written there and the stall watch reads that directory (`SESSIONS_DIR` per run).
2. **Gates.** Test before commit and Proof run through the same wrapper against a fresh export of the committed tree, so what is tested is what is pushed. An export holds tracked files only (no `node_modules`, and `--rm` drops the container layer), so the gate workspace first runs the same install command as AQ inside the container (with network) and then the gate; Codex's own run does the same before Codex starts. The test asserts the order install, then gate, in the fake `docker` log.
3. **Kill.** The time limit and stall watch call `docker rm -f cli-$RUN_ID` instead of killing the process group.
4. **Install.** `bin/codex-cli-install --container`: checks `docker info`, writes `CODEX_CONTAINER`, `CODEX_IMAGE` with the digest after `docker build assets/codex-cli`, prints the one command the human runs if the image is missing. `assets/codex-cli/Dockerfile`.
5. **Docs.** `team/CODEX-CLI.md`: § Keys (container is the boundary), the paragraph "What this does not protect against" rewritten (token is no longer reachable; what remains: open egress with the worktree copy and the Codex auth copy inside), § Install. `team/WHY.md` new id. Version line.

## Files
- `bin/codex-cli-poll`
- `bin/codex-cli-install`
- `assets/codex-cli/Dockerfile`
- `assets/codex-cli/codex-cli.env.example`
- `tests/codex-cli.test.sh`
- `team/CODEX-CLI.md`
- `team/WHY.md`
- `assets/cloud/project-instructions.md`

## Tests
- Fake `docker` on `PATH` records its argv; assertions as in the story. All `tests/*.test.sh` pass; `wc -w team/CLOUD.md` ≤ main.
- Not provable in the cloud: a real container run. Operator row (story) on the mini; the Builder's PR says so and the Judge treats the row as open, not as a failure.

## Plan attack
Rulebook story: Codex attacks plan and diff on the PR. Expected points: open egress lets repo text exfiltrate the worktree copy or the Codex auth copy (stated in the docs, allowlist optional); the copy-back step must refuse paths outside `/work` and symlinks pointing out; the container user and mounts must be asserted by the test, not described.

## Work order
(Written by the Coordinator when the story is queued.)
