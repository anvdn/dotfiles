# Hand-kept cheatsheet in ~/.config/shortcuts/shortcuts.txt.
#   keys          print it
#   keys <word>   only the lines matching <word>, case-insensitive
#   keys add      edit it; the file is a link into the dotfiles repo
keys() {
  local file=~/.config/shortcuts/shortcuts.txt
  case $1 in
    '')  grep -v '^#' $file ;;
    add) ${EDITOR:-vi} $file ;;
    *)   grep -v '^#' $file | grep -i -- "$*" ;;
  esac
}
