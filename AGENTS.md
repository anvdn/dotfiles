# dotfiles

Machine-level configuration for my laptops. `home/` mirrors `$HOME`: every file
under it is symlinked to the same path relative to `$HOME` by `./install.sh`.
`agents/<name>/home/` does the same for one coding agent, on machines that
opted into it.
`README.md` covers the setup and the assumptions it makes.

Instructions for working *in* this repo live in this file. The global agent
rules in `home/.agents/AGENTS.md` are content shipped to `$HOME`, not guidance
for this repo.

## What belongs here

Three rules decide it.

**Nothing specific to a single repo.** Rules, paths and tooling that only make
sense inside one checkout belong to that checkout: its tracked instructions
file when the team shares them, an untracked local one when they are personal.

**Account-agnostic.** This repo sits outside both the work tree and the personal
one, and is read by whichever account is running. Nothing here may assume one
side: no employer-specific or customer-specific paths, no rules that hold for
only one account's repos.

**Fit to be public.** Treat every commit, its message and its author email as
readable by anyone. No secrets: a config may point at the macOS keychain, it
must never carry the value. No names of employers, customers, internal hosts,
projects or tickets either, including in comments and examples.

## Committing

These files are live config, and a tool that reads one may write back to it:
changing a setting in herdr's UI rewrites `config.toml`. The link points into
this repo, so that write lands here as an unstaged change.

A dirty tree is therefore a normal state. Stage by explicit path - never
`git add -A`, never `git commit -a` - and commit only the files the task at
hand deliberately changed. Leave the rest dirty; keeping or discarding it is
the user's call.

A write-back is not automatically drift. What decides is whether the value is
a preference a new machine should inherit. herdr's theme and notification
settings are: they belong here, committed, even though herdr wrote them and
even though it appends them above the following section header rather than
under their doc comments.

Claude Code's per-account `settings.json` fails that test, so it is not
tracked. Nearly all Claude Code writes there is a model or effort pick, which
turns over per session and says nothing about how the machine is set up, and
it can add permission rules, hooks and paths that are not fit to be public.
Do not add one under `agents/claude/home/.claude-pro/` or its `.claude-perso/`.
A setting every account should inherit goes in
`agents/claude/home/.claude-shared/settings.json`,
which `claude.zsh` passes with `--settings`. A value set there wins over the
account's own file, so an in-session change to the same key does not stick.

Before committing a write-back, read the diff for values that are not fit to be
public.

## Layout

- `home/<path>` links to `$HOME/<path>`. Add a file at the path it should have
  relative to `$HOME`, then re-run `./install.sh`. There is nothing else to
  register.
- `agents/<name>/` holds what only one coding agent needs: a `home/` tree linked
  the same way, and an optional `Brewfile`. It is applied only on a machine that
  opted in with `--with <name>`, a choice recorded in the untracked
  `agents/.selected`. Anything that only makes sense with one agent goes there
  and not under `home/`: the base install has to work with no agent, or with a
  different one. An agent's shell config goes in its
  `home/.config/zsh/agents/<name>.zsh`, which `_source_all_in_order.zsh` loads
  by glob. `home/.agents/` is the opposite case, instructions every agent
  shares, and stays in the base.
- `install.sh` removes a link whose file left the repo, and the links of an
  agent that was opted out of. It never removes a directory or a real file.
- Only leaf files are linked, and every directory along the way is created as a
  real directory. That is deliberate: the tools configured here keep runtime
  state beside their config (session and history files, `~/.config/herdr/*.log`
  and its sockets), and linking a whole directory would land that state inside
  this repo. Do not restructure it into directory links.
- `home/.config/git/hooks/` has one entry per git hook. All but `post-checkout`
  are symlinks to `run-repo-hook`, which runs the repo's own hook of that name.
  Do not add server-side hooks such as `push-to-checkout`: git changes its
  behaviour when they merely exist.
- The one directory link is `karabiner/`, which `bootstrap.sh` links to
  `~/.config/karabiner`: Karabiner-Elements stops reloading its config when
  `karabiner.json` itself is a symlink. Its runtime state is kept out of git by
  `karabiner/.gitignore`. Do not move it under `home/`.
- `./install.sh --dry-run` prints every change without making one. It backs up
  any real file it replaces to `<name>.bak-<timestamp>` rather than deleting it.
