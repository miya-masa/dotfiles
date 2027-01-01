# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Common Commands

### Initial Setup

```bash
# Full setup from scratch (on a new machine)
apt update && apt install -y curl sudo git
sh -c "$(curl -fsLS get.chezmoi.io)" -- init --apply miya-masa
```

### Daily Operations

```bash
chezmoi update    # Pull latest changes and apply
chezmoi apply     # Apply changes from source state
chezmoi diff      # Preview changes before applying
chezmoi edit      # Edit source files (opens in $EDITOR)
```

### Package Management

```bash
brew bundle --file=Brewfile_mac     # macOS packages
brew bundle --file=Brewfile_linux   # Linux packages
mise install                         # Install all language versions
```

## Architecture Overview

This is a **chezmoi-managed dotfiles repository** for Unix/Linux development environments.

### Chezmoi File Naming Convention

Chezmoi uses special prefixes to manage dotfiles:

- `dot_` → `.` (e.g., `dot_zshrc` becomes `.zshrc`)
- `dot_config/` → `.config/`
- `.chezmoiscripts/` → Auto-executed installation scripts
- `symlink_` → symlink (e.g., `dot_claude/skills/symlink_foo` creates `.claude/skills/foo` as symlink)
- `dot_codex/` → `.codex/` (Codex controller instructions, Codex-only skills, and native agents)
- `dot_agents/` → `.agents/` (skills shared by Claude Code / Codex / opencode, plus shared `references/`)

### Pitfalls

- Manage only individual files under `dot_config/herdr/` (`config.toml`, `layouts/*.json`). A running herdr server keeps its socket, `session.json`, and logs in `~/.config/herdr/`, so it must never become an `exact_` target.
- The herdr agent integration hook files are owned by the herdr installer (`.chezmoiscripts/run_onchange_after_17-install-herdr-integrations.sh`); do not manage them with chezmoi.
- A `symlink_` source is a regular file whose content is the link target path. Write it with `printf`, never `ln -s` (a real symlink breaks after a worktree merge and makes `chezmoi diff` fail).
- The Neovim config is read-oriented: the human reads and reviews while Claude Code / Codex write the code. Do not add test runners, task runners, or hand-editing plugins.

### Platform Differences

Templates (`.tmpl` files) use Go templating with `{{ if eq .chezmoi.os "linux" }}` for platform-specific logic. Separate Brewfiles exist for macOS (`Brewfile_mac`) and Linux (`Brewfile_linux`).

### Applying to the Local Machine

Ask before you run `chezmoi apply`. It overwrites files in the home directory and runs the install scripts.

- If `chezmoi apply` stops because a target file was edited on the live side (e.g. `could not open a new TTY`), do not pass `--force` blindly. Check `chezmoi diff`: `-` lines are live-side edits that `apply` would discard. If any exist, report them instead of overwriting.
