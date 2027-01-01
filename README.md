# dotfiles

Development environment for Linux and macOS, managed with [chezmoi](https://www.chezmoi.io/).

## Overview

- Shell, editor, terminal, and CLI tools for daily development.
- Instructions, skills, and helper commands for Claude Code, Codex, and opencode.
- Written for one person's machines. Read a file before you apply it, or copy only the parts you want.
- Most comments, and all instructions for the AI agents, are in Japanese.

## Quick start

To look around without changing your existing dotfiles, download the source and preview the changes. You need `curl` and `git`.

```bash
sh -c "$(curl -fsLS get.chezmoi.io)" -- -b ~/.local/bin init https://github.com/miya-masa/dotfiles.git
~/.local/bin/chezmoi diff
```

To apply everything on a new Ubuntu or Debian machine, install `curl`, `sudo`, and `git` with `apt`, and then run:

```bash
sh -c "$(curl -fsLS get.chezmoi.io)" -- init --apply miya-masa
```

On macOS, run the same command.

Applying overwrites existing files such as `~/.zshrc` and `~/.gitconfig`. It also runs the scripts in [`.chezmoiscripts/`](.chezmoiscripts/), which change the machine:

- Use `sudo` to install packages, including an SSH server and Docker, and add your user to the `docker` group.
- Set the system locale to Japanese.
- Generate SSH keys if you have none, and change your login shell to Zsh.
- Install Claude Code and Codex, add hooks for herdr to them, and rewrite the model, sandbox, and approval settings in `~/.codex/config.toml`.

To place the files without running the scripts:

```bash
chezmoi apply --exclude=scripts
```

## Usage

### Daily operations

```bash
chezmoi update    # Pull the latest changes and apply them
chezmoi diff      # Preview changes before applying
chezmoi apply     # Apply changes from the source directory
chezmoi edit ~/.zshrc
```

### What is included

| Area | Contents |
| --- | --- |
| Shell | Zsh with Zinit, fzf, and aliases |
| Editor | Neovim with LazyVim, set up for reading and reviewing code |
| Terminal | WezTerm, tmux, and [herdr](https://herdr.dev) |
| Languages | Go, Node.js, Python, and others through mise |
| Packages | [`Brewfile_linux`](Brewfile_linux) and [`Brewfile_mac`](Brewfile_mac) |
| AI agents | [`dot_claude/`](dot_claude/) for Claude Code, [`dot_codex/`](dot_codex/) for Codex, and [`dot_agents/`](dot_agents/) for shared skills |
| Commands | [`dot_local/bin/`](dot_local/bin/), such as `xfer` for file transfer and `rm-scoped` for guarded deletion |

Claude Code settings (`~/.claude/settings.json`) and hooks are not included, so some instructions refer to automation that you need to add yourself.

Some agent instructions and herdr keys work with [sebas](https://github.com/miya-masa/sebas), which runs several agents side by side and collects their questions in one place. Without sebas, those keys do nothing, and the `nvim-review` and `work-ws` skills stop with an error.

`xfer` needs `rclone`.

### herdr keys

The herdr prefix is `Ctrl+s`, the same as tmux. Start herdr outside tmux.

| Action | Key |
| --- | --- |
| Split right / down | `prefix+\|` / `prefix+-` |
| Previous / next tab | `prefix+Ctrl+p` / `prefix+Ctrl+n` |
| Pick a workspace | `prefix+s` |
| Move between panes | `Ctrl+h/j/k/l` |
| Jump to the pane that sent a notification | `prefix+o` |
| Send one line to every pane in the tab, except agents | `prefix+e` |
| Reload the configuration | `prefix+r` |
| Detach | `prefix+d` |

## Configuration

These files are yours. chezmoi does not manage them.

| File | Purpose |
| --- | --- |
| `~/.config/git/identity.inc` | Git author. Required, because `user.useConfigOnly` is on and Git refuses to commit without it |
| `~/.zprofile.local`, `~/.zshrc.local` | Settings for one machine |

Example of `~/.config/git/identity.inc`:

```ini
[user]
	name = Your Name
	email = you@example.com
```

## Development

Files follow the chezmoi naming rules: `dot_zshrc` becomes `~/.zshrc`, and files that end in `.tmpl` are templates.

The tests need `git`, `jq`, `yq` (the Go version), and `zsh`. The Neovim tests also need `nvim` with the plugins from this configuration.

```bash
python3 -m pip install pytest pyyaml
python3 -m pytest --ignore-glob="*test_nvim_*"   # Without Neovim
python3 -m pytest                                # Everything
```

This repository is a published snapshot of a private one, so changes arrive in large commits.

## License

[MIT](LICENSE). Parts from other projects keep their own licenses. See [`dot_claude/THIRD_PARTY_LICENSES/`](dot_claude/THIRD_PARTY_LICENSES/), [`dot_claude/skills/impeccable/LICENSE`](dot_claude/skills/impeccable/LICENSE), and [`dot_agents/skills/proofreading-ja/yomiyasu/LICENSE`](dot_agents/skills/proofreading-ja/yomiyasu/LICENSE).
