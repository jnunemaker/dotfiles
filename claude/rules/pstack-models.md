# pstack model configuration. One line per role. Delete a line to fall back to the skill default.
# `inherit-parent` or `auto` as a value: the role runs on the parent chat model (omit Task `model`). Alias entries in a panel list still count toward its fan-out.
# defaults: 3
# budget: large (xhigh)
feature, refactoring: inherit-parent
bug-fix: inherit-parent
perf-issue: inherit-parent
hillclimb: inherit-parent
judgment and prose: opus xhigh
arena runners: opus high, inherit-parent
arena cross-judge pool: gemini-4-neon-xhigh, codex
swarm workers: inherit-parent
interrogate reviewers: opus high, gemini-4-neon-xhigh, codex
