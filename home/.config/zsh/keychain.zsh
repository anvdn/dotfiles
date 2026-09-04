secret() {
  local value
  if ! value=$(security find-generic-password -s "$1" -w 2>/dev/null); then
    print -u2 "secret: no keychain item '$1'"
    return 1
  fi
  print -r -- "$value"
}
