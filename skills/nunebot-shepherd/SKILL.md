---
name: nunebot-shepherd
description: Take the current branch all the way to a pull request ready to merge by running nunebot-review then nunebot-pr back to back. Use only when I name it. Pass "light" and "unattended" through to nunebot-review.
---

# nunebot-shepherd

Run two skills back to back on the current branch. A nested skill returning does not end your turn: when the first one finishes, even with its own report or status block, go straight to the second.

1. **Review:** use the `nunebot-review` skill, passing along `light` and `unattended` if my arguments include them.
2. **PR:** use the `nunebot-pr` skill. It reads the ledger the review just left. On `GAVE_UP` or `BLOCKED` it pushes the branch and reports the open findings without opening a PR, so let it.

Never merge. That's `nunebot-land`.

Report the review status, the PR URL (or why there isn't one), and any John steps.
