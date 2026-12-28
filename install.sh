#!/usr/bin/env bash
#
# Link the tracked configs under home/ into $HOME.
#
# Only leaf *files* are symlinked; every directory along the way is created as a
# real directory. That matters because the tools configured here keep runtime
# state next to their config (~/.claude-pro/sessions, ~/.claude-pro/history.jsonl,
# ~/.config/herdr/herdr-server.log and its sockets). Symlinking a whole
# directory would make all of that state land inside this git repo. This is the
# same behaviour as `stow --no-folding`, without the dependency.
#
# Adding a new config needs no edit here: drop the file at the path it should
# have relative to $HOME, under home/, and re-run.
#
# Usage:
#   ./install.sh              apply
#   ./install.sh --dry-run    print what would happen, change nothing
#
set -euo pipefail

DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null && pwd -P)"
SRC_ROOT="$DIR/home"

dry_run=false
case "${1:-}" in
    -n | --dry-run) dry_run=true ;;
    "") ;;
    *)
        printf 'usage: %s [-n|--dry-run]\n' "$0" >&2
        exit 2
        ;;
esac

if [ ! -d "$SRC_ROOT" ]; then
    printf 'error: %s does not exist\n' "$SRC_ROOT" >&2
    exit 1
fi

stamp="$(date +%Y%m%d-%H%M%S)"
n_link=0 n_ok=0 n_backup=0 n_skip=0
last_parent=''

# Echo the command in dry-run mode, run it otherwise.
run() {
    if $dry_run; then
        printf '           would: %s\n' "$*"
    else
        "$@"
    fi
}

# Destinations print as ~/<path>: bare, they read like paths inside the repo.

while IFS= read -r -d '' src; do
    rel="${src#"$SRC_ROOT"/}"
    dest="$HOME/$rel"

    # Parent must be a real directory. Never create it as a link into the repo.
    parent="$(dirname -- "$dest")"
    if [ ! -d "$parent" ] && [ "$parent" != "$last_parent" ]; then
        printf 'mkdir      ~/%s/\n' "${parent#"$HOME"/}"
        run mkdir -p -- "$parent"
    fi
    last_parent="$parent"

    if [ -L "$dest" ]; then
        # A symlink already: replace it whatever it points at. No content to lose.
        if [ "$(readlink -- "$dest")" = "$src" ]; then
            printf 'ok         ~/%s\n' "$rel"
            n_ok=$((n_ok + 1))
            continue
        fi
    elif [ -d "$dest" ]; then
        # A real directory where a file belongs. Refuse rather than guess.
        printf 'SKIP       ~/%s (destination is a directory, expected a file)\n' "$rel" >&2
        n_skip=$((n_skip + 1))
        continue
    elif [ -e "$dest" ]; then
        # A real file that may have drifted from the tracked copy. Keep a copy.
        printf 'backup     ~/%s -> ~/%s.bak-%s\n' "$rel" "$rel" "$stamp"
        run mv -- "$dest" "$dest.bak-$stamp"
        n_backup=$((n_backup + 1))
    fi

    printf 'link       ~/%s\n' "$rel"
    run ln -sfn -- "$src" "$dest"
    n_link=$((n_link + 1))
done < <(find "$SRC_ROOT" \( -type f -o -type l \) ! -name .DS_Store -print0 | LC_ALL=C sort -z)

if [ "$((n_link + n_ok + n_skip))" -eq 0 ]; then
    printf 'nothing to link: no files under %s\n' "$SRC_ROOT" >&2
    exit 1
fi

printf '\n%s: %d linked, %d already correct, %d backed up, %d skipped\n' \
    "$($dry_run && echo 'dry run' || echo 'done')" \
    "$n_link" "$n_ok" "$n_backup" "$n_skip"

# Advisory only. Linking is this script's job; installing packages is not, which
# is what keeps it offline-safe and its --dry-run honest. ./bootstrap.sh does
# both.
if [ -f "$DIR/Brewfile" ] && command -v brew >/dev/null &&
    ! brew bundle check --file "$DIR/Brewfile" >/dev/null 2>&1; then
    printf '\nnote: Brewfile dependencies are not satisfied; run ./bootstrap.sh\n' >&2
fi

# A skip leaves the install incomplete, so don't report success.
[ "$n_skip" -eq 0 ]
