# dotfiles

Machine-level configuration for my laptops. `home/` mirrors `$HOME`: every file
under it is symlinked to the same path relative to `$HOME` by `./install.sh`.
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

These files are live config, and the tools that read them write back to them:
picking a model rewrites `.claude-*/settings.json`, changing a setting in
herdr's UI rewrites `config.toml`. The link points into this repo, so that
write lands here as an unstaged change.

A dirty tree is therefore the normal state. Stage by explicit path - never
`git add -A`, never `git commit -a` - and commit only the files the task at
hand deliberately changed. Leave the rest dirty; keeping or discarding it is
the user's call.

A write-back is not automatically drift. What decides is whether the value is
a preference a new machine should inherit. herdr's theme and notification
settings are: they belong here, committed, even though herdr wrote them and
even though it appends them above the following section header rather than
under their doc comments. A model or effort pick is not - it turns over per
session and says nothing about how the machine is set up - so leave those
dirty. One file can hold both, as `.claude-*/settings.json` does; stage the
deliberate lines alone rather than committing the model pick along with them.

Before committing a write-back, read the diff for values that are not fit to be
public: Claude Code can add permission rules, hooks and paths to
`settings.json`.

## Layout

- `home/<path>` links to `$HOME/<path>`. Add a file at the path it should have
  relative to `$HOME`, then re-run `./install.sh`. There is nothing else to
  register.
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
