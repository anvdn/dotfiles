# Packages every laptop needs. Apply with `brew bundle` from this directory.

# An app installed some other way (its own download, device management) makes
# its cask fail with "already an App at ...", and that failure stops
# bootstrap.sh. The config only needs the app to be there, not to be brew's, so
# an app already in /Applications is left alone.
def app(token, name)
  cask token unless File.exist?("/Applications/#{name}.app")
end

brew "zsh-autosuggestions"
brew "zsh-syntax-highlighting"
brew "herdr"
brew "jq" # Required by the herdr-automatic-rename and open-in-vscode plugins, and herdr-next-tab.
brew "atuin"
app "rectangle", "Rectangle" # Window snapping; settings are written by bootstrap.sh, not linked.
app "karabiner-elements", "Karabiner-Elements" # Caps Lock as Hyper, Hyper+letter app keys; config in karabiner/, linked by bootstrap.sh.
app "maccy", "Maccy" # Clipboard history on cmd+shift+c; its settings are left at their defaults.
app "ghostty", "Ghostty" # Terminal; Hyper+T opens it. Config in home/.config/ghostty/
app "visual-studio-code", "Visual Studio Code" # Hyper+I, the open-in-vscode herdr plugin; keybindings linked from home/Library/
cask "claude-code@latest" # Routed per account by home/.config/zsh/claude.zsh; configs in home/.claude-*/
