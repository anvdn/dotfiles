# dotfiles

My macOS setup: shell, git, terminal and keyboard shortcuts, plus an opt-in
setup for a coding agent. One script takes a new Mac from nothing to configured,
and every config file is a symlink into this repo, so an edit on either side is
the same edit.

What it sets up:

- **Shell** - zsh with oh-my-zsh, autosuggestions, syntax highlighting, and
  [atuin](https://atuin.sh) for history search on Ctrl-R.
- **Claude Code**, only if you opt in - separate work and personal accounts,
  picked from the directory you launch it in, plus a shared status line.
- **Keyboard** - Caps Lock as a Hyper key, Hyper+letter to switch apps, and the
  same tab keys in Chrome, VS Code and the terminal.
- **Terminal** - [Ghostty](https://ghostty.org) running
  [herdr](https://herdr.dev), a terminal multiplexer.
- **Git** - new worktrees are seeded with the untracked local files that
  `git worktree add` leaves behind.

## Install

You need a Mac with Apple Silicon. Intel is not supported: `/opt/homebrew` is
assumed throughout.

1. Install [Homebrew](https://brew.sh). Skip the lines it asks you to add to
   `~/.zprofile`; `brew.zsh` does that job.

2. Install oh-my-zsh. The `touch` matters: without a `~/.zshrc`, the installer
   ignores `--keep-zshrc` and writes one that loads oh-my-zsh a second time.

   ```sh
   touch ~/.zshrc
   sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --keep-zshrc --unattended
   ```

3. Clone, preview, apply. A file already at a destination is renamed to
   `<name>.bak-<timestamp>`, never deleted.

   ```sh
   git clone https://github.com/anvdn/dotfiles.git ~/dotfiles
   cd ~/dotfiles
   ./bootstrap.sh --dry-run   # print every change, make none
   ./bootstrap.sh
   ```

   The first run asks whether to set up each coding agent under `agents/`,
   which today means Claude Code. Answering no installs none of it.
   `./bootstrap.sh --with claude` answers ahead of time.

4. Finish what a script cannot do:

   - Open Karabiner-Elements and Rectangle once each and grant the permissions
     they ask for. Karabiner has a
     [guide](https://karabiner-elements.pqrs.org/docs/getting-started/installation/).
   - Set your git identity: `git config --global user.name "..."` and
     `git config --global user.email "..."`.
   - Optionally, `atuin import zsh` to bring in your existing shell history.
     Run it once.

Then open a new terminal.

### If you are not me

Fork it rather than installing it as is, and look at these first:

- `claude.zsh` defines `ccd`, an alias that runs Claude Code with permission
  checks disabled. Remove it, or
  [run Claude Code in a sandbox](#the-split-is-not-a-security-boundary).
- `home/.agents/AGENTS.md` holds my instructions to coding agents.
- `karabiner/karabiner.json` maps Hyper+letter to the apps I use.
- `Brewfile` and `Herdrfile` list what gets installed.

## Everyday use

| To | Do |
| --- | --- |
| Look up a shortcut | `keys`, `keys <word>`, or `ctrl+shift+/` in herdr |
| Add a shortcut to that list | `keys add` |
| Add a config file | Put it under `home/` at its path relative to `$HOME`, then `./install.sh` |
| Add a config file for one agent | The same, under `agents/<name>/home/` |
| Add a package | Add it to `Brewfile`, or to `agents/<name>/Brewfile`, then `./bootstrap.sh` |
| Set up a coding agent | `./bootstrap.sh --with claude` |
| Stop setting one up | `./install.sh --without claude` |
| Add a herdr plugin | Add it to `Herdrfile`, then `./bootstrap.sh` |
| Read a secret from the login keychain | `secret <item-name>` |
| Link an extra untracked file into a repo's new worktrees | In that repo, `git config --add seed-worktree.link <path>` |

Both scripts are safe to re-run. `install.sh` only adds and removes links, and
works offline. `bootstrap.sh` also handles packages, plugins and app settings, then
runs `install.sh`.

## How it works

### Files are linked one by one

`home/` mirrors `$HOME`, and `install.sh` links each file in it to the same path
under `$HOME`. Directories are created for real, not linked, so the logs,
sockets and history that tools write beside their config stay out of this repo.

The links are live. A tool that saves its own settings writes into this
checkout, so expect unstaged changes nobody made by hand.

`karabiner/` is the exception. Karabiner stops noticing changes when its config
file is a symlink, so `bootstrap.sh` links the whole directory.

### Coding agents are opt-in

Everything that only one coding agent needs is in `agents/<name>/`: a `home/`
tree linked like the top-level one, and a `Brewfile`. Neither is applied until
the machine opts in with `--with <name>`. The choice is kept in
`agents/.selected`, which git ignores, so later runs need no flag.

`--without <name>` removes that agent's links. It leaves its packages installed
and its directories in place, since those hold the agent's own state.

Adding another agent is a new directory under `agents/`, with no edit to either
script. A shell file at `agents/<name>/home/.config/zsh/agents/<name>.zsh` is
loaded by every new shell once linked. `home/.agents/AGENTS.md` is not part of
any agent: it is the one set of instructions each of them is pointed at.

### Claude Code picks the account from the directory

This is the `claude` agent.

| Launched from | Config directory |
| --- | --- |
| `~/pro` | `~/.claude-pro` |
| `~/perso` | `~/.claude-perso` |
| Anywhere else | None: it stops with an error rather than guess |
| Anywhere, when neither `~/pro` nor `~/perso` exists | Claude Code's default |

Each config directory has its own login, settings and history. A git worktree
counts as being where its main repository is. `claude-pro` and `claude-perso`
pick an account explicitly. The optional hooks are described in
[`claude.zsh`](agents/claude/home/.config/zsh/agents/claude.zsh).

The status line shows usage limits. To get them it reads Claude Code's own login
token from the keychain and calls Anthropic's API with it. It also checks GitHub
for a new version once a day; set `STATUSLINE_CHECK_UPDATES=false` to stop that.

### The split is not a security boundary

`~/pro` and `~/perso` keep accounts apart, not data. Both belong to the same
macOS user, so an agent started in one can read the other, along with your SSH
keys. If you keep work and personal files on one laptop, check that your
employer allows it, and run agents in a sandbox.

[Agent Safehouse](https://agent-safehouse.dev) does this on macOS: an agent gets
the repo it was started in plus whatever you grant, and most of the rest of your
home directory is blocked. Once it is installed, set a wrapper per account in
`~/.zshrc`. This is a minimal starting point:

```sh
_claude="$HOME/dotfiles/agents/claude/home"
_shared="$HOME/.claude-shared:$HOME/dotfiles/home:$_claude"
claude_pro_wrap=(safehouse --env-pass=CLAUDE_CONFIG_DIR --add-dirs-ro="$_shared"
  --add-dirs="$HOME/.claude-pro:$_claude/.claude-pro" --)
claude_perso_wrap=(safehouse --env-pass=CLAUDE_CONFIG_DIR --add-dirs-ro="$_shared"
  --add-dirs="$HOME/.claude-perso:$_claude/.claude-perso" --)
```

The sandbox checks where a symlink leads, not where it sits, so the config
directories need their counterparts in this repo granted too. Add the caches,
credentials and environment variables your tools need to the account that needs
them. Whatever you grant is what an agent can reach, so keep one account's
directories and tokens out of the other's wrapper.

What to know before relying on it:

- The login keychain stays reachable, because Claude Code keeps its login there.
  That includes anything `secret` can read, and the `gh` login if you use one.
- An agent that can write to `home/.config/zsh/`, or to the `.config/zsh/` of an
  agent's own `home/`, can change what your next shell runs, outside the
  sandbox. The example leaves both read-only.
- On a machine without the split, `claude` does not use a wrapper.
- Its authors call it a hardening layer, not a perfect security boundary.

### One git hook directory serves every repo

`core.hooksPath` points every repository at `~/.config/git/hooks`, where
`post-checkout` seeds new worktrees. Git then ignores each repo's own
`.git/hooks`, so the other files there pass the call on to them.

The `pre-commit` tool refuses to install while `core.hooksPath` is set. Get
past it with `GIT_CONFIG_GLOBAL=/dev/null pre-commit install`.

### Some files stay out of the repo

- `~/.zshrc` holds per-machine `PATH` entries and aliases. `bootstrap.sh` adds
  one line at the top, which loads the shell config from here. Keep it first:
  oh-my-zsh resets the prompt, so anything that changes the prompt goes below.
- `~/.gitconfig` holds your identity and credential helper, and overrides the
  tracked git config. `bootstrap.sh` creates it empty when it is missing,
  because without it `git config --global` would write into this repo.
- Secrets live in the login keychain. A config may name an item, never its value.

## Layout

| Path | What it is |
| --- | --- |
| `bootstrap.sh` | Full machine setup |
| `install.sh` | Links `home/`, and the `home/` of each agent you opted into, into `$HOME` |
| `Brewfile` | Homebrew packages and apps |
| `agents/` | One directory per coding agent, applied only on request |
| `agents/claude/Brewfile` | Claude Code itself |
| `agents/claude/home/.claude-pro/`, `.claude-perso/` | Claude Code instructions per account |
| `agents/claude/home/.claude-shared/` | Claude Code settings and status line used by every account |
| `agents/claude/home/.config/zsh/agents/` | The `claude` shell function that picks the account |
| `Herdrfile` | herdr plugins, from GitHub or from `herdr-plugins/` |
| `herdr-plugins/` | herdr plugins kept in this repo |
| `karabiner/` | Karabiner-Elements config: Hyper key, app keys, per-app remaps |
| `home/.agents/` | Instructions shared by every coding agent |
| `home/.config/atuin/` | Shell history search, local only |
| `home/.config/ghostty/` | Terminal appearance |
| `home/.config/git/` | Shared git settings, global ignore, hooks |
| `home/.config/herdr/` | herdr settings and key bindings |
| `home/.config/shortcuts/` | The list `keys` prints |
| `home/.config/zsh/` | Shell config, loaded in the order set by `_source_all_in_order.zsh` |
| `home/.local/bin/` | Helper scripts for herdr and git worktrees |
| `home/Library/` | VS Code key bindings |

[`AGENTS.md`](AGENTS.md) has the rules for changing this repo.

## License

[MIT](LICENSE). The status line is adapted from
[ClaudeCodeStatusLine](https://github.com/daniel3303/ClaudeCodeStatusLine) by
Daniel Oliveira, under the
[MIT license](agents/claude/home/.claude-shared/statusline/LICENSE).
