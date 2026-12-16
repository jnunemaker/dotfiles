---
name: nunebot-review
description: Run my full review loop on the current branch (simplify, QA, cross-model review of the change then only its fixes, performance and compatibility, proof). Use only when I name it. Pass "light" to skip QA and most proof and do a quick security pass, and "unattended" when nobody is watching.
---

# nunebot-review

Take the change on the current branch from written to proven, and leave a ledger for `nunebot-pr`.

This is a checklist. A nested skill returning does not end your turn: when one finishes, even with its own report or status block, go straight to the next step. You are done only after step 9.

If the arguments include `unattended`, nobody is watching. When a skill stops to ask a question, take its recommended option and record the choice in the ledger. Otherwise ask me.

If the arguments include `light`, skip QA (step 3), make security a quick pass (step 7), and in step 8 run only the focused tests and lint.

Never run `git stash` (it's shared across worktrees), and never touch the default branch. The repo's `AGENTS.md` or `CLAUDE.md` wins over anything here.

## 1. Set up

- Find the base branch: `gh pr view --json baseRefName -q .baseRefName`, otherwise the branch `origin/HEAD` points at. Fetch it.
- If you're on the default branch, create `nunes/<short-description>` first.
- Commit any uncommitted work that belongs to the change.
- If there's no diff against the base, report that and stop.
- Start the ledger fresh at `.nunebot/review.md` in the worktree root. If `.nunebot/` is new, put a `.gitignore` containing `*` in it, so the folder never gets committed. Update the ledger after every step, so it survives a compacted context.

## 2. Simplify

Use the `simplify` skill to shave the change down. Commit what it trims.

## 3. QA

Use the `qa` skill to actually use the thing and fix what's really broken. Commit the fixes.

## 4. Review by the other model

The other model reviews, so the author never grades its own work.

- **In Claude Code:** the `codex` skill, as `/codex review`.
- **In Codex:** the `claude-code` skill, as `$claude-code review`.

In Codex, run every Claude Code call with `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1` set. Codex's sandbox only lets Claude reach Anthropic, and a blocked telemetry request fails the whole call.

Decide on each finding: fix it if it's legitimate, reject it with a reason if it isn't. If nothing is legitimate, go to step 6.

## 5. Loop on the fixes only

Do at most 3 rounds of:

1. Commit the fixes as one commit, rerun the focused tests, and note its SHA.
2. Have the other model review only that commit, never the whole change again.
   - **In Claude Code:** `codex review --commit <sha>`. Run it in the foreground and keep only its final message; run in the background, its output is lost.
   - **In Codex:** not `$claude-code review`, which always sends the whole branch. Write a temporary prompt file outside the repo asking for a review of this diff only, with findings labelled `[P1]`, `[P2]`, `[P3]` or `NO_FINDINGS`, followed by the output of `git show <sha>`. Then run `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1 ~/.codex/skills/gstack/bin/gstack-claude-code --user-invoked --cwd "$(git rev-parse --show-toplevel)" --access none --timeout-ms 600000 < <prompt-file>` and read `result` from the JSON it prints. If it fails, the review didn't happen, so the status is `BLOCKED`.
3. Decide on each finding as in step 4. If nothing is legitimate, go to step 6.

If a fix round makes the change bigger instead of smaller, shrink it: drop the part that keeps drawing findings rather than patching it again.

If the third review still has legitimate findings, stop. Commit nothing else, record the open findings, and go to step 9 with status `GAVE_UP`. Chasing zero findings is how small changes turn into 3,000 line PRs.

## 6. Performance and compatibility

Answer both from the final code, for someone who hasn't read it:

- **Performance: fewer and faster.** Count the work the change adds or removes on every path it touches, then time what's left.
  - **Count network calls** per request, job or command: SQL queries, Redis commands, HTTP and vendor API calls, cache reads. Give before and after counts from the log or a query counter, not an estimate. More calls on a hot path is a finding.
  - **Never query the same thing twice:** N+1s, a `count` followed by loading the same rows (load once and use `size`), or reloading records already in memory.
  - **Limit everything:** every new `SELECT`, `UPDATE`, `DELETE`, loop over user data, queue and outbound call needs a bound: a `LIMIT` or pagination, batches for writes, a timeout. An unbounded one is a finding even when today's data is small.
  - **Indexes fit the queries:** every new `WHERE` and `ORDER BY` is served by an index, composite in query order or partial when it filters a constant. Check with `EXPLAIN` when the table is big. A new index costs every write, so say why it's worth it.
  - **Name the worst case, not the average:** the biggest account, the last page, the largest payload. Say how the cost grows with data.
  - **Measure claims:** anything that claims to be faster or cheaper needs before and after numbers, using `benchmark-ips` for library code. "No runtime impact" is a fine answer when it's true.
- **Compatibility:** is it mostly additive, checking more without breaking anything existing and legitimate? Name who or what could break, including stored data and API callers.

## 7. Security

Review the branch's diff for security problems: auth and permission checks, injection, secrets, unsafe input handling, and data exposure.

- **In Claude Code:** the `security-review` skill, run inside a general-purpose subagent with `run_in_background: false`, never by calling the skill yourself. That skill ends by making its report your whole final reply, which ends the turn and stops the review. Tell the subagent to run the skill against this branch and return its findings. Then carry on with the rest of this step.
- **In Codex:** the `security-audit` skill, asked for a focused review of `git diff origin/<base>...HEAD` only, not a full audit.
- **Light:** skip the skill. Read the diff yourself once against that list, and look only at code the diff touches.

Decide on each finding as in step 4. A fix gets its own commit and a review as in step 5, using any rounds left. If none are left, the status is `GAVE_UP`. "No security findings" is a fine answer when it's true.

## 8. Prove it

On the final branch, gather every one of these that applies. Keep the actual output, not a description of it.

- **Failing, then passing:** a test that fails on the base branch and passes here, with both outputs.
- **Focused tests:** run the tests for what changed and for what the change could break, such as its callers, shared code it touches, and the views or jobs that use it. Lint the changed files. Don't run the full suite here; CI runs it, so say CI covers the rest. In a repo whose `config/ci.rb` runs `gh signoff`, CI is `bin/ci` on the Mac, which `nunebot-pr` runs after pushing.
- **Seen running:** run the app and exercise the change. For a gem or library, a script or console session.
- **Screenshots, when a person would see the change:** views, CSS, copy, emails, and new UI states, including transient ones like loading. A before and after pair at the same viewport, cropped to the change, about 4 images at most. Save them to `.nunebot/proof/` and never commit them. Skip them where another proof is stronger: text diffs for machine-readable output, curl output for status codes and auth, a byte-identical render diff for refactors, a terminal transcript for CLI and backend work.
- **Proven unused:** for removals, the searches and signals showing nothing references the code, plus the line count removed.
- **Measured:** before and after numbers for anything claiming to improve speed, cost, errors, or query load.

A fix made while proving gets its own commit and a review as in step 5, using any rounds left. If none are left, the status is `GAVE_UP`.

If you can't produce the proof, fix the change until you can. If that's not possible, the status is `BLOCKED`, with what you tried and everything you did prove.

## 9. Finish the ledger and report

Write the ledger in this shape, leaving out anything that doesn't apply:

```markdown
Status: DONE | GAVE_UP | BLOCKED
Mode: full | light
Branch: <branch>
Base: <branch>
Head: <sha>

## Simplify
What it trimmed, or that it changed nothing.

## QA
What it tested and found.

## Review
Each round: what was reviewed, findings fixed, findings rejected and why.

## Performance & compatibility

## Security
What the security review checked and found.

## Proof
The actual outputs and tables.

## Screenshots
Absolute path and alt text for each image.

## Risk and rollback

## Open findings
Only for GAVE_UP.

## Choices made unattended

## Skipped
Only for light: QA, the full security review (a quick pass ran instead), and proof beyond the focused tests and lint.

## Steps for John
Anything only I can do before or after merge, such as a production check, a deploy step, or a setting.
```

Report the status, the ledger path, and one line per step. Don't push or open a PR. That's `nunebot-pr`.
