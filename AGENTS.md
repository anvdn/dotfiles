# dotfiles

Machine-level configuration for my laptops. `home/` mirrors `$HOME`: every file
under it is symlinked to the same path relative to `$HOME` by `./install.sh`.
`README.md` covers the setup and the assumptions it makes.

Instructions for working *in* this repo live in this file. The global agent
rules in `home/.agents/AGENTS.md` are content shipped to `$HOME`, not guidance
for this repo.

## What belongs here

Two rules decide it.

**Nothing specific to a single repo.** Rules, paths and tooling that only make
sense inside one checkout belong to that checkout: its tracked instructions
file when the team shares them, an untracked local one when they are personal.

**Account-agnostic.** This repo sits outside both the work tree and the personal
one, and is read by whichever account is running. Nothing here may assume one
side: no employer-specific or customer-specific paths, no rules that hold for
only one account's repos.

And no secrets. A config may point at the macOS keychain; it must never carry
the value.

## Committing

These files are live config, and the tools that read them write back to them:
picking a model rewrites `.claude-*/settings.json`, dismissing herdr's
onboarding prompt rewrites `config.toml`. The link points into this repo, so
that write lands here as an unstaged change.

A dirty tree is therefore the normal state, and most of what is dirty is drift
nobody sat down to make. Stage by explicit path - never `git add -A`, never
`git commit -a` - and commit only the files the task at hand deliberately
changed. Leave the rest dirty; keeping or discarding it is the user's call.

## Layout

- `home/<path>` links to `$HOME/<path>`. Add a file at the path it should have
  relative to `$HOME`, then re-run `./install.sh`. There is nothing else to
  register.
- Only leaf files are linked, and every directory along the way is created as a
  real directory. That is deliberate: the tools configured here keep runtime
  state beside their config (session and history files, `~/.config/herdr/*.log`
  and its sockets), and linking a whole directory would land that state inside
  this repo. Do not restructure it into directory links.
- `./install.sh --dry-run` prints every change without making one. It backs up
  any real file it replaces to `<name>.bak-<timestamp>` rather than deleting it.
