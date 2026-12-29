# order may matter
source ~/.config/zsh/brew.zsh
source ~/.config/zsh/omz.zsh
source ~/.config/zsh/keychain.zsh
# One file per agent this machine opted into (see agents/ in the repo); none is
# a normal state, hence (N).
for _f in ~/.config/zsh/agents/*.zsh(N); do
  source $_f
done
unset _f
source ~/.config/zsh/herdr.zsh
source ~/.config/zsh/atuin.zsh
source ~/.config/zsh/shortcuts.zsh
# last: zsh-syntax-highlighting has to wrap every widget defined before it
source ~/.config/zsh/plugins.zsh
