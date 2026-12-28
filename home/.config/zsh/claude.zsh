# Routes Claude Code to the right account by launch location: ~/pro uses the
# work config dir, ~/perso the personal one. CLAUDE_CONFIG_DIR relocates the
# whole config dir, so each tree gets its own login, settings and history.

# Settings every session shares, whichever config dir it runs from, kept in
# ~/.claude-shared/settings.json. A settings.json cannot include another file,
# so they go in on the command line - and only when the file is there, since
# claude exits on a missing --settings file. Sets $reply.
_claude_shared_settings() {
  local file=$HOME/.claude-shared/settings.json
  reply=()
  [[ -f $file ]] && reply=(--settings "$file")
}

# Optional hooks, set from ~/.zshrc as arrays:
#   claude_pro_precmd, claude_perso_precmd   a command to run before claude, e.g.
#       claude_pro_precmd=(some-command --flag). It runs inside the subshell, so
#       anything it exports stays out of the calling shell.
#   claude_pro_wrap                          a command to run claude through.
#
# claude_bare=1 skips them, keeping only the account routing: e.g.
# `claude_bare=1 cc` to tell a wrapper problem from a Claude Code one.
claude-pro() {
  (
    if [[ -n $claude_bare ]]; then
      _claude_shared_settings
      CLAUDE_CONFIG_DIR="$HOME/.claude-pro" command claude "${reply[@]}" "$@"
      exit
    fi
    (( $#claude_pro_precmd )) && "${claude_pro_precmd[@]}"
    _claude_shared_settings
    if (( $#claude_pro_wrap )); then
      CLAUDE_CONFIG_DIR="$HOME/.claude-pro" "${claude_pro_wrap[@]}" claude "${reply[@]}" "$@"
    else
      CLAUDE_CONFIG_DIR="$HOME/.claude-pro" command claude "${reply[@]}" "$@"
    fi
  )
}

claude-perso() {
  (
    [[ -z $claude_bare ]] && (( $#claude_perso_precmd )) && "${claude_perso_precmd[@]}"
    _claude_shared_settings
    CLAUDE_CONFIG_DIR="$HOME/.claude-perso" command claude "${reply[@]}" "$@"
  )
}

# Linked worktrees live outside the repo they check out, so routing on $PWD alone
# would call every worktree ambiguous. --git-common-dir points at the main repo's
# .git from any worktree, so its parent identifies the tree the cwd belongs to.
_claude_account_dir() {
  local common
  if common=$(git rev-parse --git-common-dir 2>/dev/null); then
    print -r -- "${${common:A}:h}"
  else
    print -r -- "${PWD:A}"
  fi
}

claude() {
  # Already inside a Claude session: respect the parent's account.
  local reply
  if [[ -n "$CLAUDE_CONFIG_DIR" || -n "$CLAUDECODE" ]]; then
    _claude_shared_settings
    command claude "${reply[@]}" "$@"
    return
  fi
  local origin=$(_claude_account_dir)
  case "$origin" in
    "$HOME"/pro|"$HOME"/pro/*)     claude-pro "$@" ;;
    "$HOME"/perso|"$HOME"/perso/*) claude-perso "$@" ;;
    *)
      # Neither tree exists: a machine that does not split accounts, so there
      # is nothing to pick between. Plain Claude Code, with its own ~/.claude.
      if [[ ! -d $HOME/pro && ! -d $HOME/perso ]]; then
        _claude_shared_settings
        command claude "${reply[@]}" "$@"
        return
      fi
      local where="${PWD:A}"
      [[ $origin == "${PWD:A}" ]] || where+=" -> $origin"
      print -u2 "claude: ambiguous location ($where) - no account picked."
      print -u2 "  cd into ~/pro or ~/perso, or run 'claude-pro' / 'claude-perso' explicitly."
      return 1
      ;;
  esac
}

alias cc=claude
alias ccd="cc --dangerously-skip-permissions"
