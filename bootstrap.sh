#!/usr/bin/env bash
#
# One-command setup for a new machine: install the Homebrew packages the config
# depends on, write the settings that cannot be linked, point ~/.zshrc at this
# repo's shell config, then link the configs.
#
# install.sh deliberately does no package management and touches nothing that is
# not tracked under home/, which is what keeps it working offline and its
# --dry-run honest. Machine setup that falls outside that lives here instead.
#
# Homebrew and oh-my-zsh are prerequisites; see README.md.
#
# Usage:
#   ./bootstrap.sh                    apply
#   ./bootstrap.sh --dry-run          print what would happen, change nothing
#   ./bootstrap.sh --with claude      also set up an agent from agents/, and remember it
#   ./bootstrap.sh --without claude   stop setting it up, and remove its links
set -euo pipefail

DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null && pwd -P)"

# shellcheck source=agents/selection.sh
. "$DIR/agents/selection.sh"
parse_args "$@"

# A machine with no recorded choice gets asked once. Only a person is asked: a
# dry run or a piped run goes ahead with no agent, and install.sh says so.
if ! $agents_chosen && ! $dry_run && [ -t 0 ] && [ -n "$agents_available" ]; then
    for agent in $agents_available; do
        printf 'Set up %s on this machine? [y/N] ' "$agent"
        read -r answer || answer=''
        case "$answer" in
            [yY]*) agents_selected="${agents_selected:+$agents_selected }$agent" ;;
        esac
    done
    save_selection
fi

# Right after Homebrew's installer, brew is not on PATH yet: it leaves adding it
# to the user. home/.config/zsh/brew.zsh does that for every later shell.
if ! command -v brew >/dev/null && [ -x /opt/homebrew/bin/brew ]; then
    eval "$(/opt/homebrew/bin/brew shellenv bash)"
fi
if ! command -v brew >/dev/null; then
    printf 'error: Homebrew is required, see https://brew.sh\n' >&2
    exit 1
fi

set_brewfiles
for brewfile in "${brewfiles[@]}"; do
    printf 'brew       bundle %s\n' "${brewfile#"$DIR"/}"
    if $dry_run; then
        printf '           would: brew bundle --file %s\n' "$brewfile"
    else
        brew bundle --file "$brewfile"
    fi
done

# Rectangle keeps its settings in the macOS defaults database rather than in a
# file install.sh could link. Its shortcuts stay at Rectangle's own defaults
# (ctrl+option+arrows for halves, and so on), so only the settings that differ
# from a fresh install are written. Each entry is split into words on purpose.
rectangle_settings=(
    "alternateDefaultShortcuts -bool true" # Rectangle's shortcut set rather than Spectacle's; skips the first-launch prompt
    "subsequentExecutionMode -int 1"
    "allowAnyShortcut -bool true"
)
printf 'defaults   com.knollsoft.Rectangle\n'
for setting in "${rectangle_settings[@]}"; do
    if $dry_run; then
        printf '           would: defaults write com.knollsoft.Rectangle %s\n' "$setting"
    else
        # shellcheck disable=SC2086
        defaults write com.knollsoft.Rectangle $setting
    fi
done

# Karabiner-Elements watches the ~/.config/karabiner directory and stops noticing
# edits when karabiner.json itself is a symlink, so unlike everything under home/
# the directory is linked whole, to karabiner/ here. The runtime state Karabiner
# writes beside its config is ignored by karabiner/.gitignore.
karabiner_link="$HOME/.config/karabiner"
if [ "$(readlink "$karabiner_link" 2>/dev/null)" = "$DIR/karabiner" ]; then
    printf 'ok         ~/.config/karabiner\n'
else
    printf 'link       ~/.config/karabiner\n'
    if [ -e "$karabiner_link" ] || [ -L "$karabiner_link" ]; then
        backup="$karabiner_link.bak-$(date +%Y%m%d-%H%M%S)"
        if $dry_run; then
            printf '           would: move the existing one to %s\n' "${backup/#$HOME/~}"
        else
            printf 'backup     ~/.config/karabiner -> %s\n' "${backup/#$HOME/~}"
            mv -- "$karabiner_link" "$backup"
        fi
    fi
    if $dry_run; then
        printf '           would: ln -s %s/karabiner %s\n' "$DIR" "$karabiner_link"
    else
        mkdir -p "$HOME/.config"
        ln -s "$DIR/karabiner" "$karabiner_link"
        # A running Karabiner keeps watching the directory it found at launch.
        launchctl kickstart -k "gui/$(id -u)/org.pqrs.service.agent.Karabiner-Console-User-Server" 2>/dev/null || true
    fi
fi

# herdr plugins. Not formulae, so brew cannot carry them: a GitHub one is a repo
# that `herdr plugin install` unpacks under ~/.config/herdr/plugins/, the runtime
# state install.sh keeps out of this checkout; a ./path one lives in this repo and
# is linked where it stands. Adding one is a line in Herdrfile and no edit here.
# Reinstalling or relinking in place is a no-op bar the fetch, so there is nothing
# to check first.
if [ -f "$DIR/Herdrfile" ]; then
    while read -r plugin; do
        printf 'herdr      %s\n' "$plugin"
        if [[ $plugin == ./* ]]; then
            cmd=(herdr plugin link "$DIR/${plugin#./}")
        else
            cmd=(herdr plugin install "$plugin" --yes)
        fi
        if $dry_run; then
            printf '           would: %s\n' "${cmd[*]}"
        # herdr narrates the whole plugin manifest on stderr and reports the
        # result on stdout, so neither stream alone can be silenced. Hold both
        # and print them only when something actually went wrong.
        elif ! out="$("${cmd[@]}" 2>&1)"; then
            printf '%s\n' "$out" >&2
            exit 1
        fi
    done < <(grep -vE '^[[:space:]]*(#|$)' "$DIR/Herdrfile")
fi

# Without a ~/.gitconfig, `git config --global` writes to ~/.config/git/config,
# which install.sh links into this repo: a name, email or credential helper set
# that way would land in a tracked file.
if [ -e "$HOME/.gitconfig" ]; then
    printf 'ok         ~/.gitconfig\n'
else
    printf 'create     ~/.gitconfig\n'
    if $dry_run; then
        printf '           would: create it empty\n'
    else
        touch "$HOME/.gitconfig"
    fi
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

# oh-my-zsh's installer ignores --keep-zshrc when there is no ~/.zshrc yet, the
# state of a new Mac, and writes its template, which loads oh-my-zsh itself. On
# top of omz.zsh that loads it twice, the second time after plugins.zsh.
if [ -f "$zshrc" ] && grep -qE '^[[:space:]]*(source|\.)[[:space:]].*oh-my-zsh\.sh' "$zshrc"; then
    printf '           note: ~/.zshrc loads oh-my-zsh itself, which omz.zsh already does; remove that line\n'
fi

"$DIR/install.sh" "$@"

# Last, so it is not buried under install.sh's output. oh-my-zsh has no formula,
# so bootstrapping cannot install it, and omz.zsh no-ops when it is absent -
# quiet enough to be worth saying out loud.
if [ ! -f "$HOME/.oh-my-zsh/oh-my-zsh.sh" ]; then
    printf '\nnote: oh-my-zsh is not installed; see the install steps in README.md\n' >&2
fi
