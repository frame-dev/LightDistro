# LightDistro ships Oh My Zsh and its plugins in the image.
export ZSH="/usr/local/share/oh-my-zsh"
ZSH_CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/oh-my-zsh"
zstyle ':omz:update' mode disabled
ZSH_THEME="simple"
plugins=(zsh-autosuggestions)
source "$ZSH/oh-my-zsh.sh"

HISTFILE=~/.zsh_history
HISTSIZE=5000
SAVEHIST=5000
setopt append_history
