# Sourced by install.sh and bootstrap.sh, which set DIR first.
#
# agents/<name>/ is the setup for one coding agent: a home/ tree, linked like
# the top-level one, and an optional Brewfile. None of it is installed unless
# this machine opted in. That choice is a fact about the machine, so it stays
# out of git, in agents/.selected, one name per line: --with and --without edit
# it, and a run with neither reuses it.

selection_file="$DIR/agents/.selected"

dry_run=false
agents_available='' # every agents/<name>/, space-separated
agents_selected=''  # the ones this machine opted into
agents_chosen=false # a choice was recorded at some point, even "none"

usage() {
    printf 'usage: %s [-n|--dry-run] [--with AGENT]... [--without AGENT]...\n' "$0" >&2
    printf 'agents: %s\n' "${agents_available:-none}" >&2
    exit 2
}

# in_list "<space-separated list>" <word>
in_list() {
    [ -n "$2" ] || return 1
    case " $1 " in
        *" $2 "*) return 0 ;;
    esac
    return 1
}

deselect() {
    local kept='' agent
    for agent in $agents_selected; do
        if [ "$agent" != "$1" ]; then
            kept="${kept:+$kept }$agent"
        fi
    done
    agents_selected="$kept"
}

save_selection() {
    local agent
    agents_chosen=true
    if $dry_run; then
        return 0
    fi
    : >"$selection_file"
    for agent in $agents_selected; do
        printf '%s\n' "$agent" >>"$selection_file"
    done
}

parse_args() {
    local dir name edited=false

    for dir in "$DIR"/agents/*/; do
        [ -d "$dir" ] || continue
        name="$(basename -- "$dir")"
        # The lists are split on spaces, so a name has to survive that.
        case "$name" in
            *[!A-Za-z0-9_-]*) continue ;;
        esac
        agents_available="${agents_available:+$agents_available }$name"
    done

    if [ -f "$selection_file" ]; then
        agents_chosen=true
        # A name whose directory is gone is dropped rather than reported.
        while IFS= read -r name; do
            if in_list "$agents_available" "$name" && ! in_list "$agents_selected" "$name"; then
                agents_selected="${agents_selected:+$agents_selected }$name"
            fi
        done <"$selection_file"
    fi

    while [ $# -gt 0 ]; do
        case "$1" in
            -n | --dry-run) dry_run=true ;;
            --with | --without)
                [ $# -ge 2 ] || usage
                if ! in_list "$agents_available" "$2"; then
                    printf 'error: no agent named "%s"\n' "$2" >&2
                    usage
                fi
                deselect "$2"
                if [ "$1" = --with ]; then
                    agents_selected="${agents_selected:+$agents_selected }$2"
                fi
                edited=true
                shift
                ;;
            *) usage ;;
        esac
        shift
    done

    if $edited; then
        save_selection
    fi
}

# Fills $brewfiles: the base Brewfile, then one per selected agent that has one.
set_brewfiles() {
    local agent
    brewfiles=("$DIR/Brewfile")
    for agent in $agents_selected; do
        if [ -f "$DIR/agents/$agent/Brewfile" ]; then
            brewfiles+=("$DIR/agents/$agent/Brewfile")
        fi
    done
}
