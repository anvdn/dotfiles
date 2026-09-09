#!/usr/bin/env bash
#
# One-command setup for a new machine: install the Homebrew packages the config
# depends on, point ~/.zshrc at this repo's shell config, then link the configs.
#
# install.sh deliberately does no package management and touches nothing that is
# not tracked under home/, which is what keeps it working offline and its
# --dry-run honest. Machine setup that falls outside that lives here instead.
#
# Homebrew and oh-my-zsh are prerequisites; see README.md.
#
# Usage:
#   ./bootstrap.sh              apply
#   ./bootstrap.sh --dry-run    print what would happen, change nothing
set -euo pipefail

DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null && pwd -P)"

dry_run=false
case "${1:-}" in
    -n | --dry-run) dry_run=true ;;
    "") ;;
    *)
        printf 'usage: %s [-n|--dry-run]\n' "$0" >&2
        exit 2
        ;;
esac

if ! command -v brew >/dev/null; then
    printf 'error: Homebrew is required, see https://brew.sh\n' >&2
    exit 1
fi

printf 'brew       bundle\n'
if $dry_run; then
    printf '           would: brew bundle --file %s/Brewfile\n' "$DIR"
else
    brew bundle --file "$DIR/Brewfile"
fi

# ~/.zshrc is untracked on purpose: it carries per-machine PATH and aliases.
# All it owes this repo is the line that sources the shell config, appended
# last so plugins.zsh still wraps every widget defined before it.
zshrc="$HOME/.zshrc"
source_line='source ~/.config/zsh/_source_all_in_order.zsh'

if [ -e "$zshrc" ] && grep -qF '_source_all_in_order.zsh' "$zshrc"; then
    printf 'ok         .zshrc\n'
elif $dry_run; then
    printf 'append     .zshrc\n'
    printf "           would: append '%s'\n" "$source_line"
else
    printf 'append     .zshrc\n'
    # A file not ending in a newline would otherwise swallow the line onto its
    # last one. Command substitution strips a trailing newline, so this is
    # empty exactly when the file already ends in one.
    if [ -s "$zshrc" ] && [ -n "$(tail -c 1 "$zshrc")" ]; then
        printf '\n' >>"$zshrc"
    fi
    printf '%s\n' "$source_line" >>"$zshrc"
fi

"$DIR/install.sh" "$@"

# Last, so it is not buried under install.sh's output. oh-my-zsh has no formula,
# so bootstrapping cannot install it, and omz.zsh no-ops when it is absent -
# quiet enough to be worth saying out loud.
if [ ! -f "$HOME/.oh-my-zsh/oh-my-zsh.sh" ]; then
    printf '\nnote: oh-my-zsh is not installed; see the install steps in README.md\n' >&2
fi
