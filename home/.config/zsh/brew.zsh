# Homebrew's installer only prints the shellenv line and asks for it to be added
# to ~/.zprofile by hand, so a new machine has no brew on PATH until someone
# does. Skipped when brew is already found, wherever that machine set it up.
# First in the load order: shellenv extends fpath, which has to happen before
# oh-my-zsh runs compinit, and atuin.zsh needs atuin on PATH.
(( $+commands[brew] )) || { [ -x /opt/homebrew/bin/brew ] && eval "$(/opt/homebrew/bin/brew shellenv zsh)"; }
