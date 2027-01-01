#!/usr/bin/env bash
# 普段の Claude Code（~/.claude）に pstack の plugin を入れる。入っていれば何もしない。
# 有効化は ~/.claude/settings.json の enabledPlugins に足す。
set -euo pipefail

# macOS の chezmoi は Homebrew の jq を PATH に持たない
PATH="$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"

# 1. marketplace を足す
if ! claude plugin marketplace list --json | jq -e 'any(.[]; .name == "cursor-plugins")' >/dev/null; then
  claude plugin marketplace add cursor/plugins
fi

# 2. plugin を入れる
if ! claude plugin list --json | jq -e 'any(.[]; .id == "pstack@cursor-plugins")' >/dev/null; then
  claude plugin install pstack@cursor-plugins
fi
