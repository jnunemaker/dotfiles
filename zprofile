
# Added by OrbStack: command-line tools and integration
# This won't be added again if you remove it.
source ~/.orbstack/shell/init.zsh 2>/dev/null || :

# Added by Obsidian
export PATH="$PATH:/Applications/Obsidian.app/Contents/MacOS"

# Login shells that aren't interactive (apps running `zsh -l -c`) skip zshrc,
# so put the official installers' user-local bin on PATH here too.
export PATH="$HOME/.local/bin:$PATH"
