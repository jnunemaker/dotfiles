---
name: nunebot-crosscheck
description: Have the other model review the current branch, fix what's legitimate, then have it review only the fixes, up to 3 rounds (Codex reviews in Claude Code, Claude reviews in Codex). Use only when I name it. Pass "commit <sha>" to start from one commit instead of the whole branch, "rounds <n>" to lower the limit, and "unattended" when nobody is watching.
---

# nunebot-crosscheck

The other model reviews the change on the current branch, so the author never grades its own work. You fix what it finds, and it reviews only the fixes.

A nested skill returning does not end your turn: when the other model's review comes back, even with its own report or status block, carry on here.

If the arguments include `unattended`, nobody is watching. When a skill stops to ask a question, take its recommended option and report the choice. Otherwise ask me.

Never run `git stash` (it's shared across worktrees), and never touch the default branch. The repo's `AGENTS.md` or `CLAUDE.md` wins over anything here.

## 1. Review the whole change

Skip to step 2 when the arguments include `commit <sha>`: that commit is the first round's fix commit, already made.

Commit any uncommitted work that belongs to the change, so each round's fixes stay in their own commit. If you're on the default branch, or there's no diff against the base, report that and stop.

- **In Claude Code:** the `codex` skill, as `/codex review`.
- **In Codex:** the `claude-code` skill, as `$claude-code review`.

In Codex, run every Claude Code call with `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1` set. Codex's sandbox only lets Claude reach Anthropic, and a blocked telemetry request fails the whole call.

Decide on each finding: fix it if it's legitimate, reject it with a reason if it isn't. If nothing is legitimate, go to step 3.

## 2. Loop on the fixes only

Do at most 3 rounds, or the number in `rounds <n>`, of:

1. Commit the fixes as one commit, rerun the focused tests, and note its SHA.
2. Have the other model review only that commit, never the whole change again.
   - **In Claude Code:** `codex review --commit <sha>`. Run it in the foreground and keep only its final message; run in the background, its output is lost.
   - **In Codex:** not `$claude-code review`, which always sends the whole branch. Write a temporary prompt file outside the repo asking for a review of this diff only, with findings labelled `[P1]`, `[P2]`, `[P3]` or `NO_FINDINGS`, followed by the output of `git show <sha>`. Then run `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1 ~/.codex/skills/gstack/bin/gstack-claude-code --user-invoked --cwd "$(git rev-parse --show-toplevel)" --access none --timeout-ms 600000 < <prompt-file>` and read `result` from the JSON it prints.
3. Decide on each finding as in step 1. If nothing is legitimate, go to step 3.

If a fix round makes the change bigger instead of smaller, shrink it: drop the part that keeps drawing findings rather than patching it again.

If the last round still has legitimate findings, stop and commit nothing else. The status is `GAVE_UP`. Chasing zero findings is how small changes turn into 3,000 line PRs.

If a review fails, it didn't happen, so the status is `BLOCKED`.

## 3. Report

- **Status:** `DONE`, `GAVE_UP` or `BLOCKED`.
- **Each review:** what was reviewed (the branch or a SHA), the findings fixed, and the findings rejected and why.
- **Rounds:** how many were used and how many are left.
- **Open findings:** only for `GAVE_UP`.

Don't write `.nunebot/review.md`. That ledger says a full `nunebot-review` ran, and `nunebot-pr` and `nunebot-land` trust it. When `nunebot-review` called this, it records the report there itself.

Don't push. That's `nunebot-pr`.
