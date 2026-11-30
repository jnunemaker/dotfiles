---
name: nunebot-states
description: Find every explicit and implicit state machine in a codebase, model the risky ones in TLA+, check them, and report the missing states and real bugs. Use only when I name it. Pass a path or area to narrow it, and "unattended" when nobody is watching.
---

# nunebot-states

Find the state machines hiding in this codebase, write down what each one really is, prove which cases nobody thought through, and report it.

This comes from Tobi Lütke on David Senra (Nov 22, 2026, around 42:50). His recipe: ask the AI to find all the implicit state machines in a codebase, then have it make a TLA+ model of each one so every case is specified. You'll learn how many states nobody planned for, and the model finds the bugs. Code review is a weak human version of formal verification; this is the stronger one.

This is an investigation. Don't change app code, commit, or open a PR. Writing the report and the specs is the only output. The repo's `AGENTS.md` or `CLAUDE.md` wins over anything here.

Arguments, if any, narrow the scope, such as `app/models/order.rb`, `billing`, or `checkout`. Without one, cover the whole repo. If the arguments include `unattended`, nobody is watching: take the default whenever this says to ask me.

Write everything to `.nunebot/states/` in the repo root. If `.nunebot/` is new, put a `.gitignore` containing `*` in it, so the folder never gets committed. Keep `REPORT.md` there up to date after each step, so the work survives a compacted context.

## 1. Learn the domain

Read the README, the schema (`db/schema.rb`, `structure.sql`, migrations, Prisma or SQL files), the models, and the routes. List the nouns that change over time: orders, subscriptions, invites, imports, posts, deploys, jobs. Those are where state machines live.

For a large repo, split it by area and send each area to its own subagent with steps 2 and 3, then merge their lists here. If you can't start subagents, for example inside a Nunebot repo subagent, do the areas one at a time. Write each area's list to `.nunebot/states/areas/<area>.md` before starting the next, so a compacted context loses nothing.

In a gem or library there may be no schema. The nouns are adapters, buffers, caches, connections and background threads, and the actors are threads, forked processes and several app processes sharing one store.

## 2. Find every state machine

**Explicit ones** are easy: state machine libraries (`aasm`, `state_machines`, `statesman`, `workflow`, XState, Go or Rust enums with a transition function), Rails `enum status:`, and status constants with a `transition_to`-style method.

**Implicit ones** are the point. Look for:

- **Status columns with no rules.** `status`, `state`, `stage`, `phase`, or `kind` strings or integers that any code can set to anything (`update(status: "paid")` scattered across controllers, jobs, and webhooks).
- **Flag clusters.** Several booleans or nullable timestamps that together mean one state: `paid`, `shipped`, `canceled_at`, `archived_at`, `deleted_at`, `confirmed_at`, `trial_ends_at`. Write out every combination the schema allows and ask which ones make sense. `canceled_at` set with `paid = false` and `shipped = true` is a state, whether or not anyone meant it.
- **Nil as state.** `if record.token.nil?`, `return unless processed_at`, presence checks that branch the flow.
- **Mirrored outside state.** Stripe subscription status, OAuth tokens, social account connections, DNS or certificate status, or anything a webhook or poller copies in and the app acts on.
- **Job chains and retries.** Background jobs that move a record forward, retry, or give up; cron jobs that sweep records stuck in a state; locks and `in_progress` markers.
- **Multi-step flows.** Signup, onboarding, checkout, imports, uploads, wizards, invites, and approvals, including ones held in the session, the URL, or the browser.
- **Rollouts.** Feature flags and settings that change which path a record takes partway through its life.

Search the code, but read it too: grep finds the columns, while only reading finds who writes them. For each candidate, record where its state is stored and every place that writes it (`file:line`).

## 3. Write down each machine

For each machine, in `REPORT.md`:

- **States**, including the ones the code never names but the data allows.
- **Transitions:** from, to, trigger (request, job, webhook, cron, admin, console), guard, and `file:line`.
- **Actors** that can act at the same time: two browser tabs, a retrying job, a late or duplicate webhook, a cron sweep, an admin.
- **What protects it:** database constraints, unique indexes, locks, transactions, idempotency keys, or nothing.
- **Invariants** it should always hold, in plain words: "a refunded order is never shipped", "an account has at most one active subscription", "every import that starts finishes or fails".
- **Smells:** states with no way out, states nothing ever enters, transitions that skip a guard, writes outside a transaction, and flag combinations that make no sense.

## 4. Pick what to model

Rank the machines by what a mistake costs: money, data loss or leaks, security, customer-facing breakage, then how many actors write it and how much concurrency it sees. Model the top three. If more than three look risky, ask me how many to model; unattended, do the top five.

## 5. Write the TLA+ models

For each chosen machine, write `.nunebot/states/specs/<Machine>.tla` and a matching `<Machine>.cfg`.

- Model the states and transitions exactly as the code does them, not as they should be. The model's job is to find where the code is wrong.
- Model each actor from step 3 as its own process, so TLC tries every ordering. PlusCal is fine when it's clearer.
- Model failures the code has to survive: jobs that crash partway and retry, webhooks that arrive late, twice, or out of order, requests that time out after writing.
- Keep it small enough to check: two or three records, two or three actors, small bounds.
- Write the invariants from step 3 as `INVARIANT`s, and add a `PROPERTY` for liveness where "eventually" matters, like "every started import eventually finishes or fails".
- Comment each action with the `file:line` it models.

## 6. Check the models

Run TLC on each spec:

```
java -XX:+UseParallelGC -jar tla2tools.jar -workers auto -config <Machine>.cfg <Machine>.tla
```

Look for `tla2tools.jar` in `~/.tlaplus/`, then on the `PATH` as `tlc`. If Java or TLC is missing, ask me before installing anything. Get `tla2tools.jar` only from the official `tlaplus/tlaplus` GitHub releases, into `~/.tlaplus/`. Unattended, skip running and mark every spec **unchecked**.

When TLC finds a violation, save its trace next to the spec. If the trace is caused by the model being wrong rather than the code, fix the model and run it again. Say in the report when you did that.

## 7. Prove the bugs in the code

TLC traces are leads, not bugs. For each one:

1. Walk the trace through the real code path, `file:line` by `file:line`.
2. Prove it where you can, with a failing test or a script run against a local or test database. Never touch production or real customer data. Delete anything you added outside `.nunebot/` when you're done.
3. Grade it:
   - **Confirmed:** reproduced with a test or script.
   - **Likely:** the code path is clear, but it needs timing or data you couldn't set up.
   - **Model only:** TLC found it, but the code may prevent it in a way the model leaves out. Say what to check.

Use uneven test data. With a count of 1 in every row, a double count at one edge and a gap at another can cancel out, and the test passes. That happened on the first run.

Do the same for the smells from step 3 that matter, even when no model covers them.

## 8. Report

Finish `REPORT.md`, then answer me with its summary. The report has:

1. **Summary:** how many machines you found, explicit versus implicit, how many you modeled, and the bugs by grade.
2. **Bugs**, worst first. Each with the machine, grade, what goes wrong for a customer or the business, the trace in plain steps, `file:line`, and the smallest fix.
3. **Machines:** a table of every machine with its name, explicit or implicit, where its state lives, number of states, number of writers, and risk.
4. **Each machine in detail:** the inventory from step 3, the spec path, the TLC result (passed, violated, unchecked), and the states or transitions nobody planned for.
5. **Make it explicit:** for the riskiest implicit machines, what it would take to make each one explicit: one status column, named transitions with guards, a database constraint or unique index, and where the TLA+ spec should live so it stays true.
6. **Next:** the one change I should make first.

In the chat answer, give me the summary, the top bugs as one line each with their grade and `file:line`, and the path to `REPORT.md`. Link a PR or issue as `owner/repo#123`.

If this is part of a Nunebot run, or I ask, save it to brain, following that repo's rules for committing. `.nunebot/` is ignored and worktrees get deleted, so the report isn't kept anywhere else:

- Copy `.nunebot/states/` (the report, areas, specs, traces and proof tests) to `~/github/brain/nunebot/plans/<YYYY-MM-DD>-<repo>-state-machines/`.
- In `~/github/brain/nunebot/findings/<repo>.md`, add a dated section with one line per bug, numbered `SM<n>` after any existing SM items. Give each its grade, `file:line` and smallest fix, and link the report. Mark items that duplicate an existing finding ("= W1").
- Add or update the `nunebot-states` row in that file's audits table with the date, the commit and the counts.
