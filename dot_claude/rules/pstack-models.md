# pstack model configuration. One line per role. Delete a line to fall back to the skill default.
# `inherit-parent` or `auto` as a value: the role runs on the parent chat model (omit Task `model` and spawn `generalPurpose`). Alias entries in a panel list still count toward its fan-out.
# Values use the Claude Code form `<model> <effort>` (docs/harness/claude-code.md). The Gemini panel seat is `inherit-parent` because Claude Code has no Gemini model.
# Managed by chezmoi (dot_claude/rules/pstack-models.md). Re-running /setup-pstack overwrites this file, so change it in chezmoi instead.
# defaults: 3
# budget: medium (high)
feature, refactoring: opus high
bug-fix: opus high
perf-issue: opus high
hillclimb: opus high
judgment and prose: opus high
arena runners: fable high, opus high, inherit-parent
arena cross-judge pool: opus high, inherit-parent
swarm workers: sonnet medium
interrogate reviewers: fable high, opus high, inherit-parent
