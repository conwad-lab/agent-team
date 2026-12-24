---
id: rulebook-AX
verdict: plan
---

# Plan AX: unread files in a Gemini receipt, and a dry run

Story: `backlog/story-AX-model-review-unread.md`. Base main, branch `rulebook/ax-model-review-unread`.

## Estimate
size: XS
risk: `bin/model-review` is a Guard path, so this is not a green rule change; it merges on agreement (Judge plus a clean review).

## Steps
1. `bin/model-review`: collect files over 200000 characters, rewrite the review text with M lines and `VERDICT: FINDINGS`, add `--dry-run`.
2. `tests/model-review.test.sh`: two cases. `team/SETUP.md` § Model review: one paragraph.
