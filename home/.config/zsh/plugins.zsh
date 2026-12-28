# Installed by `brew bundle`, not by oh-my-zsh: they are not under
# $ZSH/custom/plugins, so listing them in `plugins=(...)` only warns.
for _f in ${HOMEBREW_PREFIX:-/opt/homebrew}/share/{zsh-autosuggestions/zsh-autosuggestions,zsh-syntax-highlighting/zsh-syntax-highlighting}.zsh; do
  [ -f $_f ] && source $_f
done
unset _f
