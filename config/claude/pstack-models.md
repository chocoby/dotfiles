# pstack model configuration

Per-role model overrides for pstack skills. Delete a line to fall back to the skill default. `inherit-parent` or `auto` runs the role on the parent session's model (omit `model` in the `Agent` call); an alias entry in a panel list still counts toward its fan-out. `@<level>` after a model sets that subagent's reasoning effort.

feature, refactoring: opus @xhigh
bug-fix: opus @xhigh
perf-issue: opus @xhigh
hillclimb: opus @xhigh
judgment and prose: opus @xhigh
arena runners: fable @high, opus @high, inherit-parent
arena cross-judge pool: opus @high, fable @high
swarm workers: opus @high
interrogate reviewers: fable @high, opus @high, inherit-parent

default effort: session
session hook: on
