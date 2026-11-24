# Ctrl-R searches atuin's history database. The up arrow stays plain zsh
# history: atuin's full-screen takeover of it is too eager for stepping back one
# command.
(( $+commands[atuin] )) && eval "$(atuin init zsh --disable-up-arrow)"
