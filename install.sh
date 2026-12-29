#!/usr/bin/env bash
#
# Link the tracked configs into $HOME: everything under home/, plus the home/ of
# each agent under agents/ that this machine opted into.
#
# Only leaf *files* are symlinked; every directory along the way is created as a
# real directory. That matters because the tools configured here keep runtime
# state next to their config (~/.claude-pro/sessions, ~/.claude-pro/history.jsonl,
# ~/.config/herdr/herdr-server.log and its sockets). Symlinking a whole
# directory would make all of that state land inside this git repo. This is the
# same behaviour as `stow --no-folding`, without the dependency.
#
# Adding a new config needs no edit here: drop the file at the path it should
# have relative to $HOME, under home/ or an agent's home/, and re-run.
#
# Usage:
#   ./install.sh                    apply
#   ./install.sh --dry-run          print what would happen, change nothing
#   ./install.sh --with claude      opt this machine into an agent, and remember it
#   ./install.sh --without claude   opt out again, and remove that agent's links
#
set -euo pipefail

DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null && pwd -P)"
SRC_ROOT="$DIR/home"

# shellcheck source=agents/selection.sh
. "$DIR/agents/selection.sh"
parse_args "$@"

if [ ! -d "$SRC_ROOT" ]; then
    printf 'error: %s does not exist\n' "$SRC_ROOT" >&2
    exit 1
fi

roots=("$SRC_ROOT")
unselected_roots=()
for agent in $agents_available; do
    [ -d "$DIR/agents/$agent/home" ] || continue
    if in_list "$agents_selected" "$agent"; then
        roots+=("$DIR/agents/$agent/home")
    else
        unselected_roots+=("$DIR/agents/$agent/home")
    fi
done

stamp="$(date +%Y%m%d-%H%M%S)"
n_link=0 n_ok=0 n_backup=0 n_unlink=0 n_skip=0
last_parent=''
dest_dirs=''

# Echo the command in dry-run mode, run it otherwise.
run() {
    if $dry_run; then
        printf '           would: %s\n' "$*"
    else
        "$@"
    fi
}

# Every file under a home/ tree, NUL-separated, in a stable order.
tracked() {
    find "$1" \( -type f -o -type l \) ! -name .DS_Store -print0 | LC_ALL=C sort -z
}

# Destinations print as ~/<path>: bare, they read like paths inside the repo.

link_tree() {
    local root="$1" src rel dest parent
    while IFS= read -r -d '' src; do
        rel="${src#"$root"/}"
        dest="$HOME/$rel"

        # Parent must be a real directory. Never create it as a link into the repo.
        parent="$(dirname -- "$dest")"
        if [ ! -d "$parent" ] && [ "$parent" != "$last_parent" ]; then
            printf 'mkdir      ~/%s/\n' "${parent#"$HOME"/}"
            run mkdir -p -- "$parent"
        fi
        last_parent="$parent"
        dest_dirs="$dest_dirs$parent"$'\n'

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
    done < <(tracked "$root")
}

# The links of an agent this machine opted out of. Only the link goes: the
# directory around it holds the agent's own state, and a real file is not ours.
unlink_tree() {
    local root="$1" src dest
    while IFS= read -r -d '' src; do
        dest="$HOME/${src#"$root"/}"
        dest_dirs="$dest_dirs$(dirname -- "$dest")"$'\n'
        if [ -L "$dest" ] && [ "$(readlink -- "$dest")" = "$src" ]; then
            printf 'unlink     ~/%s\n' "${dest#"$HOME"/}"
            run rm -- "$dest"
            n_unlink=$((n_unlink + 1))
        fi
    done < <(tracked "$root")
}

is_tracked() {
    local root
    for root in "${roots[@]}"; do
        if [ -e "$root/$1" ] || [ -L "$root/$1" ]; then
            return 0
        fi
    done
    return 1
}

for root in "${roots[@]}"; do
    link_tree "$root"
done
# Guarded: bash 3.2, the one macOS ships, calls expanding an empty array unbound.
if [ "${#unselected_roots[@]}" -gt 0 ]; then
    for root in "${unselected_roots[@]}"; do
        unlink_tree "$root"
    done
fi

# A tracked file that was renamed, deleted or moved between trees leaves its old
# link behind, pointing at nothing. Limited to links into this repo, in the
# directories this script links into.
while IFS= read -r dir; do
    [ -d "$dir" ] || continue
    for dest in "$dir"/* "$dir"/.[!.]*; do
        if [ ! -L "$dest" ] || [ -e "$dest" ]; then
            continue
        fi
        case "$(readlink -- "$dest")" in
            "$DIR"/*) ;;
            *) continue ;;
        esac
        # Still there only because this is a dry run: link_tree replaces it.
        if is_tracked "${dest#"$HOME"/}"; then
            continue
        fi
        printf 'unlink     ~/%s (its file is gone from the repo)\n' "${dest#"$HOME"/}"
        run rm -- "$dest"
        n_unlink=$((n_unlink + 1))
    done
done < <(printf '%s' "$dest_dirs" | LC_ALL=C sort -u)

if [ "$((n_link + n_ok + n_skip))" -eq 0 ]; then
    printf 'nothing to link: no files under %s\n' "$SRC_ROOT" >&2
    exit 1
fi

printf '\n%s: %d linked, %d already correct, %d backed up, %d unlinked, %d skipped\n' \
    "$($dry_run && echo 'dry run' || echo 'done')" \
    "$n_link" "$n_ok" "$n_backup" "$n_unlink" "$n_skip"

if ! $agents_chosen && [ -n "$agents_available" ]; then
    printf '\nnote: no agent is set up on this machine (available: %s); pass --with NAME, or --without NAME to decline\n' \
        "$agents_available" >&2
fi

# Advisory only. Linking is this script's job; installing packages is not, which
# is what keeps it offline-safe and its --dry-run honest. ./bootstrap.sh does
# both.
if command -v brew >/dev/null; then
    set_brewfiles
    for brewfile in "${brewfiles[@]}"; do
        if [ -f "$brewfile" ] && ! brew bundle check --file "$brewfile" >/dev/null 2>&1; then
            printf '\nnote: %s dependencies are not satisfied; run ./bootstrap.sh\n' "${brewfile#"$DIR"/}" >&2
            break
        fi
    done
fi

# A skip leaves the install incomplete, so don't report success.
[ "$n_skip" -eq 0 ]
