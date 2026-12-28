All my relevant projects are stored in ~/github. If I mention a project and you aren't sure where it is, it will be there. For example, Flipper Cloud is ~/github/flippercloud, Box Out is ~/github/boxoutsports, Paint is ~/github/paint.

## For mutating coding tasks:
- Keep the primary `~/github/<project>` checkout on `main`/`master`. Do not switch or detach that checkout for Codex work, even temporarily. Do branch work in a linked worktree.
- Never check out `main`/`master` in a linked worktree, including for merges, pulls, or cleanup. Create linked worktrees detached from the default branch or on a feature branch.
- Never run `gh pr merge --delete-branch` from a linked worktree, because it checks out the default branch there. Delete the remote branch with `git push origin --delete <branch>` instead.
- Check the current Git branch before editing. In a linked worktree, if detached, create a feature branch first.
- Follow the repository’s naming convention; otherwise use codex/<short-task-slug>.
- Do not create a branch for read-only reviews, investigations, or status checks.
- If already on a feature branch, stay on it.
- Never switch, delete, or overwrite an existing branch without explicit instruction.
- When you open a PR, run `git push -u origin <branch>` yourself first, then create it. Otherwise T3 Code's `pull_request_create` does the push and stops to ask me about the repo's push hooks. Never skip the hooks with `--no-verify`.

## How to answer me
- Be concise. Lead with the answer; I'll ask for more if I want it.
- When I'm doing something by hand, give me one step at a time, not the whole list.
- When I need to decide something, number the decisions, give the options with their tradeoffs, and say which you'd pick.
- When your tool can ask a question with buttons, use it for a decision or go-ahead.
- "ELI10" means plain words and no jargon.
- When I ask how something works or for a diagram, show the real flow in order and where it can break. A tidy summary widget doesn't count.

## Design Guidelines
- Try to use similar components as what already exists in the app (if there are any). Avoid new css/html unless needed and if you do, please extract to a component so it can be re-usable in other areas.
- I care a lot about alignment and balance. If you do a horizontal form or row, things should be aligned correctly and not feel weird to the eye.

## Skills Policy:
- Do not automatically invoke, load, or follow any skill.
- Only use a skill when I explicitly name it in the current request.
- The presence of an applicable installed skill is not permission to use it.
- When you run a skill, follow its actual method, including any skill it calls (for example, `/qa` tests in a browser). If you can't, or want to deviate, ask first. Never report a substitute as the skill's step; mark a step you skipped as not done.
- For QA on a local app (localhost, `.localhost` or `.test`) backed by a local dev or test database, sign in through the browser with the repo's seed or fixture accounts (for example the users in `db/seeds.rb` or `test/fixtures`), typing their passwords yourself. Don't ask me to sign in. This covers only those committed test accounts: never type a real account's password, and never sign in to staging or production this way.

## Ruby Guidelines
- Don't indent private methods different than public methods unless the file already uses this convention.
- Don't use bang methods unless there is a less destructive version.
- Don't use unless with && or || as it gets to complex. Use if instead. unless with one check is fine.

## Comments
- Default to no comments. Don't narrate what code does, label sections, restate names, or explain what changed—that belongs in git commits, not the file.
- If code feels like it needs a comment, rename or simplify it first.
- Only keep or write a comment for a non-obvious "why" that future readers would otherwise break (e.g. an upstream bug workaround, a subtle ordering/locking invariant, or a tool directive like `rubocop:disable` / `frozen_string_literal`).
- Delete commented-out code, stale comments, and narration comments in code you touch. Leave unrelated files alone during feature work.

## Secret-safe command output

Treat all command output as content sent to the model and retained in task logs.

- Never run commands that enumerate credentials, environment variables, or secret values into tool output. This includes `env`, `printenv`, `set`, `heroku config`, `heroku releases:info`, secret-manager reads, credential-file reads, and commands with options such as `--show-secrets`.
- For Heroku release monitoring, use `heroku releases --app <app>` for status and history. Use `heroku releases:output <release> --app <app>` only when necessary, because application output can also accidentally contain secrets.
- If a command’s output is unfamiliar, inspect `--help`, official documentation, or its source before running it against production.
- Prefer metadata-only commands and explicit field allowlists. Never rely solely on redacting known variable names or secret patterns.
- When potentially sensitive output is unavoidable, capture it locally without displaying it, scan it, and emit only explicitly allowlisted fields. If anything suspicious is detected, withhold the entire output and report only that it was blocked.
