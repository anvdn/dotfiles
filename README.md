# dotfiles

Machine-level configuration for my laptops. `home/` mirrors `$HOME`: every file
under it is symlinked to the same path relative to `$HOME` by `./install.sh`.

## Assumptions

**Two trees, two accounts.** Work checkouts live under `~/pro`, personal ones
under `~/perso`. That split is the one thing the rest of the config is built on:
tooling that has to pick an identity picks it from where the current directory
sits. `home/.config/zsh/claude.zsh` is the example - it points Claude Code at
`~/.claude-pro` or `~/.claude-perso` depending on which tree you launched from,
so each side keeps its own login, settings and history. Launching from anywhere
else is an error rather than a guess.

Worktrees are resolved through `git rev-parse --git-common-dir`, so a linked
worktree parked outside `~/pro` or `~/perso` still routes to the account of the
repository it belongs to.

**macOS**, with zsh and oh-my-zsh (plus the `zsh-autosuggestions` and
`zsh-syntax-highlighting` plugins), and Homebrew-installed CLI tools.

**Secrets stay in the login keychain.** Nothing here holds a credential; a
config may name a keychain item, and `secret <name>` reads it.

**Some files stay local and untracked**, because they are machine-specific or
carry identity:

- `~/.zshrc` - must `source ~/.config/zsh/_source_all_in_order.zsh`.
- `~/.gitconfig` - name, email, credential helper. Git reads the tracked
  `~/.config/git/config` first and `~/.gitconfig` second, so anything set in
  both is won by the local file.

## Install

```sh
git clone git@github.com:anvdn/dotfiles.git ~/dotfiles
cd ~/dotfiles
./install.sh --dry-run   # print every change, make none
./install.sh
```

A real file already at a destination is moved to `<name>.bak-<timestamp>`
rather than deleted. Re-run the script any time; it is idempotent.

## Layout

`home/<path>` links to `$HOME/<path>`. Adding a config takes no edit anywhere:
drop the file at the path it should have relative to `$HOME` and re-run
`./install.sh`.

Only leaf files are linked, and the directories along the way are created as
real directories, so the runtime state these tools write next to their config
(logs, sockets, session history) never lands inside this repo.

The config files themselves are still live, though: a tool that rewrites its own
settings writes straight through the link, so expect this checkout to show
unstaged changes nobody made by hand.

| Path | What it is |
| --- | --- |
| `home/.agents/AGENTS.md` | Global agent instructions, shared by every account |
| `home/.claude-pro/`, `home/.claude-perso/` | Per-account Claude Code config; each `CLAUDE.md` just imports `~/.agents/AGENTS.md` |
| `home/.claude-shared/statusline/` | Status line script shared by both accounts |
| `home/.config/git/` | Shared git settings, global ignore, global `post-checkout` hook |
| `home/.config/herdr/` | Terminal multiplexer config |
| `home/.config/zsh/` | Shell config, sourced in order from `~/.zshrc` |
| `home/.local/bin/seed-worktree` | Seeds new worktrees with the untracked local files `git worktree add` cannot carry |

## Contributing to this repo

[`AGENTS.md`](AGENTS.md) has the rules for what belongs here and what does not.
