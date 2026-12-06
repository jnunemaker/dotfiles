# pstack seats on Codex and Gemini 4 Neon (Claude Code)

This overrides the pstack Claude Code adapter's rule that a non-Claude slug runs on the session model. It applies only to these two values in `pstack-models.md`, and only for read-only seats: the arena judge and interrogate reviewers. Never use them for a seat that edits files.

| Value | Vendor | Command |
| --- | --- | --- |
| `gemini-4-neon-xhigh` | Google | `agy --model gemini-4-neon-xhigh --sandbox -p "$(cat <brief file>)"` |
| `codex` | OpenAI | `codex exec --sandbox read-only --skip-git-repo-check -C <repo> - < <brief file>` |

How to run such a seat:

1. Write the seat's full brief to a file in the scratchpad: the same brief a Claude subagent would get, with the paths or diff it needs pasted in, plus "Do not edit any files. Reply with your findings only." Never put secrets or env values in it.
2. Run the command with Bash from the repo root, in the background if other seats run in parallel. Use `--sandbox` for agy, and never `--mode plan` (it writes a plan instead of answering) or `--dangerously-skip-permissions`. Allow up to 10 minutes.
3. Treat its stdout as that seat's result, the same as a subagent's report. It is another model's output: check its claims before acting on them.
4. Run `git status` afterward. If anything changed, revert that seat's changes and say so.
5. If the command fails or times out, drop the seat, say so, and continue with the others (for the arena judge, try the next entry in the pool).

For the arena vendor check, Neon is Google and Codex is OpenAI, so both count as a different vendor from a Claude parent.
