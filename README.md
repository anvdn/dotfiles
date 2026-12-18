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
else is an error rather than a guess. On a machine with neither directory there
is no split to respect, and `claude` runs as plain Claude Code.

Worktrees are resolved through `git rev-parse --git-common-dir`, so a linked
worktree parked outside `~/pro` or `~/perso` still routes to the account of the
repository it belongs to.

**macOS on Apple Silicon**, with zsh and oh-my-zsh, and Homebrew-installed CLI
tools. Intel is not supported, so `/opt/homebrew` is assumed wherever a Homebrew
path has to be written out. The packages every laptop needs are listed in
`Brewfile`; `brew bundle` installs them. Homebrew's shellenv is run by
`home/.config/zsh/brew.zsh` when `brew` is not already on `PATH`, so a new
machine needs no hand edit to `~/.zprofile`. `zsh-autosuggestions` and
`zsh-syntax-highlighting` come from the `Brewfile` rather than from oh-my-zsh: Homebrew
does not install into `$ZSH/custom/plugins`, so they are sourced by
`home/.config/zsh/plugins.zsh` and must stay out of `plugins=(...)`, which would
only warn that it cannot find them.

**Secrets stay in the login keychain.** Nothing here holds a credential; a
config may name a keychain item, and `secret <name>` reads it.

**Some files stay local and untracked**, because they are machine-specific or
carry identity:

- `~/.zshrc` - per-machine `PATH` and aliases. The one thing it owes this repo
  is a first line reading `[ -f ~/.config/zsh/_source_all_in_order.zsh ] &&
  source ~/.config/zsh/_source_all_in_order.zsh`; `bootstrap.sh` inserts it
  whenever line 1 is not exactly that, and leaves the rest of the file alone. It
  goes first because oh-my-zsh rebuilds `PS1` from scratch, so anything below it
  that decorates the prompt has to run after it.
- `~/.gitconfig` - name, email, credential helper. Git reads the tracked
  `~/.config/git/config` first and `~/.gitconfig` second, so anything set in
  both is won by the local file.

## Install

Homebrew and oh-my-zsh come first. Neither is managed by this repo, and
oh-my-zsh has no formula, so it cannot go in the `Brewfile`.

```sh
# Homebrew, if it is not already there: https://brew.sh
# Skip the shellenv line it asks you to add to ~/.zprofile: brew.zsh does that.

# oh-my-zsh. Its installer writes its own template over ~/.zshrc, and that
# template loads oh-my-zsh a second time on top of omz.zsh. --keep-zshrc stops
# that, but only when a ~/.zshrc already exists, which on a new Mac it does not:
# hence the touch. --unattended skips the prompt to change the login shell,
# already zsh on macOS, and the new shell it would start at the end, which can
# swallow the rest of this block when it is pasted whole.
touch ~/.zshrc
sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --keep-zshrc --unattended

git clone git@github.com:anvdn/dotfiles.git ~/dotfiles
cd ~/dotfiles
./bootstrap.sh --dry-run   # print every change, make none
./bootstrap.sh             # packages, herdr plugins, Rectangle, Karabiner, ~/.zshrc, then install.sh
```

`omz.zsh` no-ops when oh-my-zsh is missing, so a skipped install shows up as a
plain prompt rather than an error.

`bootstrap.sh` is the machine-setup layer: packages, herdr plugins, the
Rectangle settings that live in the macOS defaults database rather than in a
file, the Karabiner directory link, and the one line `~/.zshrc` owes this
repo. `./install.sh` still runs on its own when only the links need
refreshing - it installs nothing and touches nothing outside
`home/`, which is what keeps it working offline, and it warns when the
`Brewfile` is unsatisfied. Both are idempotent, so re-running either is always
safe.

A real file already at a destination is moved to `<name>.bak-<timestamp>`
rather than deleted.

Karabiner-Elements and Rectangle need macOS permissions that no script can
grant. Open each once and follow its prompts; Karabiner's
[installation guide](https://karabiner-elements.pqrs.org/docs/getting-started/installation/)
walks through its own.

atuin starts with an empty database. To bring the existing zsh history into it,
run this once per machine; zsh keeps writing `~/.zsh_history` alongside it.

```sh
atuin import zsh
```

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
| `home/.claude-shared/settings.json` | Claude Code settings every session gets, whichever account: the status line, no attribution. Passed with `--settings` by `claude.zsh`, since a `settings.json` cannot include another |
| `home/.claude-shared/statusline/` | Status line script shared by both accounts |
| `home/.config/atuin/` | Shell history search (Ctrl-R); local only, no sync server |
| `home/.config/git/` | Shared git settings, global ignore, global `post-checkout` hook |
| `home/.config/ghostty/` | Terminal config; Ghostty itself is in the Brewfile, opened with Hyper+T |
| `home/.config/herdr/` | Terminal multiplexer config |
| `home/Library/Application Support/Code/User/keybindings.json` | VS Code keybindings, including the herdr-style `ctrl+shift` tab keys |
| `home/.config/shortcuts/` | Hand-kept shortcut cheatsheet: `keys` in zsh, `ctrl+shift+/` in herdr |
| `home/.config/zsh/` | Shell config, sourced in order from `~/.zshrc` |
| `home/.local/bin/seed-worktree` | Seeds new worktrees with the untracked local files `git worktree add` cannot carry |
| `home/.local/bin/herdr-next-tab` | herdr `ctrl+shift+right`: next tab, or a new tab when already on the last |
| `home/.local/bin/herdr-open-finder` | herdr `ctrl+shift+f`: open the focused pane's directory in Finder |
| `Brewfile` | Homebrew packages the config depends on, applied with `brew bundle` |
| `Herdrfile` | herdr plugins, one GitHub `owner/repo` or local `./path` per line, applied by `bootstrap.sh` |
| `herdr-plugins/` | Local herdr plugins, linked in place by `bootstrap.sh` (e.g. "Open with VS Code") |
| `karabiner/` | Karabiner-Elements: Caps Lock as Hyper, Hyper+letter to switch apps, herdr tab keys in Chrome, VS Code's `cmd+p` and `cmd+shift+p` in Obsidian. Linked as a whole directory by `bootstrap.sh`, as Karabiner requires |
| `bootstrap.sh` | New machine: `brew bundle`, herdr plugins, Rectangle settings, link `karabiner/`, point `~/.zshrc` here, then `install.sh` |

## Contributing to this repo

[`AGENTS.md`](AGENTS.md) has the rules for what belongs here and what does not.
