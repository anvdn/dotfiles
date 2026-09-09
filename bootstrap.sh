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

# ~/.zshrc is untracked on purpose: it carries per-machine PATH and aliases. All
# it owes this repo is one line, kept first because omz.zsh rebuilds PS1 from
# scratch, so anything below it that decorates the prompt has to run after it.
# Guarded because the path is a symlink into this repo: move the checkout and an
# unguarded source would error on every new shell.
zshrc="$HOME/.zshrc"
source_line='[ -f ~/.config/zsh/_source_all_in_order.zsh ] && source ~/.config/zsh/_source_all_in_order.zsh'

first_line=''
elsewhere=0
if [ -f "$zshrc" ]; then
    first_line="$(head -n 1 "$zshrc")"
    elsewhere="$(grep -cF '_source_all_in_order.zsh' "$zshrc" || true)"
fi

if [ "$first_line" = "$source_line" ]; then
    printf 'ok         ~/.zshrc\n'
    elsewhere=$((elsewhere - 1))
elif $dry_run; then
    printf 'prepend    ~/.zshrc\n'
    printf '           would: insert as line 1: %s\n' "$source_line"
else
    printf 'prepend    ~/.zshrc\n'
    tmp="$(mktemp)"
    printf '%s\n' "$source_line" >"$tmp"
    if [ -s "$zshrc" ]; then
        cat "$zshrc" >>"$tmp"
    fi
    # Keeps the file's permissions, and writes through a symlinked ~/.zshrc.
    cat "$tmp" >"$zshrc"
    rm -f "$tmp"
fi

if [ "$elsewhere" -gt 0 ]; then
    printf '           note: ~/.zshrc sources the shell config further down too; remove that line\n'
fi

"$DIR/install.sh" "$@"

# Last, so it is not buried under install.sh's output. oh-my-zsh has no formula,
# so bootstrapping cannot install it, and omz.zsh no-ops when it is absent -
# quiet enough to be worth saying out loud.
if [ ! -f "$HOME/.oh-my-zsh/oh-my-zsh.sh" ]; then
    printf '\nnote: oh-my-zsh is not installed; see the install steps in README.md\n' >&2
fi
