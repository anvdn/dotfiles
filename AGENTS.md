# dotfiles

Machine-level configuration for my laptops. `home/` mirrors `$HOME`: every file
under it is symlinked to the same path relative to `$HOME` by `./install.sh`.

Instructions for working *in* this repo live in this file. The global agent
rules in `home/.agents/AGENTS.md` are content shipped to `$HOME`, not guidance
for this repo.

## What belongs here

Two rules decide it.

**Nothing specific to a single repo.** Rules, paths and tooling that only make
sense inside one checkout belong to that checkout: its tracked `CLAUDE.md` when
the team shares them, its untracked `CLAUDE.local.md` when they are personal.

**Account-agnostic.** This repo sits outside both the work tree and the personal
one, and is read by whichever account is running. Nothing here may assume one
side: no employer-specific or customer-specific paths, no rules that hold for
only one account's repos.

And no secrets. A config may point at the macOS keychain; it must never carry
the value.

## Layout

- `home/<path>` links to `$HOME/<path>`. Add a file at the path it should have
  relative to `$HOME`, then re-run `./install.sh`. There is nothing else to
  register.
- Only leaf files are linked, and every directory along the way is created as a
  real directory. That is deliberate: the tools configured here keep runtime
  state beside their config (`~/.claude-pro/sessions`, `~/.config/herdr/*.log` and
  its sockets), and linking a whole directory would land that state inside this
  repo. Do not restructure it into directory links.
- `./install.sh --dry-run` prints every change without making one. It backs up
  any real file it replaces to `<name>.bak-<timestamp>` rather than deleting it.