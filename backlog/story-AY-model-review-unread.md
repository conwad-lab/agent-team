---
id: rulebook-AY
title: "Rulebook story. A Gemini receipt names every file it did not read, and bin/model-review gets a dry run"
repo: conwad-lab/agent-team (main)
---

Rulebook story.

Found by the first real run of `bin/model-review` on the Mac mini (coordinator, 2026-12-24 06:47Z, against #89).

## Outcome
A clean Gemini receipt can no longer cover a file Gemini did not read. `bin/model-review --dry-run` shows the review, the digest and the dispatch command without posting.

## Rule
- A changed file over 200000 bytes, a binary, a Git LFS pointer, a symlink or a submodule is replaced in the material by a note. The script lists each such file in the review text as `M901:`, `M902:` ... (before the 60000-character check) and ends the text with `VERDICT: FINDINGS`; the merge job already blocks on an M code, so such a receipt never counts as a clean review. No change to the merge job or the receipt workflow, and no version bump.
- The script refuses a file list that does not match `changed_files`, 3000 files and a file name with a line break. `--dry-run` (any position; unknown flags and more than two arguments refused) stops before `gh workflow run`: it prints the review, head, digest, unread files and the command, and nothing is dispatched or commented.
- team/SETUP.md § Model review gets a paragraph about this in a later PR (it would conflict with #91 now).
- The first real dispatch is tried once on a throwaway PR while `GEMINI_REVIEWER` is unset, with `REVIEW_CMD` replacing agy so it takes a minute: the receipt is posted by `github-actions[bot]` and the job ignores it.

## Acceptance criteria
- [ ] tests/model-review.test.sh covers the unread file (listed, FINDINGS, no CLEAN) and the dry run (no dispatch, no comment, digest printed).
