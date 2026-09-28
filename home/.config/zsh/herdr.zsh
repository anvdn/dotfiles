# Live per-command tab naming for the herdr-automatic-rename plugin.
#
# The plugin's own herdr events already cover tab switches, new tabs and agent
# rows. herdr has no "foreground command changed" event though, so renaming a
# tab after the command it is actually running takes a zsh preexec/precmd pair,
# which is what this hook installs.
#
# `herdr plugin install` unpacks the plugin under a directory whose name carries
# a hash of the source, so the path changes on every reinstall and update: match
# it by glob rather than pinning it. (N) expands to nothing instead of erroring
# when the plugin is absent, the state of a machine where `./bootstrap.sh` has
# not run yet.
for _f in ${HOME}/.config/herdr/plugins/github/herdr-automatic-rename-*/shell/hook.zsh(N); do
  source $_f
  break
done
unset _f
