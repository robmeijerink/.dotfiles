#!/usr/bin/env zsh
# =========================================================
# Exports - Rob Meijerink
# Bulletproof PATH Reconstruction for macOS & Linux
# =========================================================

# --- 1. Identity & Security ---
if [[ -x /usr/bin/tty ]]; then
    export GPG_TTY=$(/usr/bin/tty)
else
    export GPG_TTY=$TTY
fi

# --- 2. Homebrew / Linuxbrew Initialization ---
if [[ -d "/home/linuxbrew/.linuxbrew" ]]; then
    eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
elif [[ -x "/opt/homebrew/bin/brew" ]]; then
    # macOS Apple Silicon
    eval "$(/opt/homebrew/bin/brew shellenv)"
elif [[ -x "/usr/local/bin/brew" ]]; then
    # macOS Intel
    eval "$(/usr/local/bin/brew shellenv)"
fi

# --- 3. Bulletproof Path Reconstruction ---
# We force the path array to a specific order to override any plugin interference
typeset -U path

path=(
    "$HOME/.local/bin"
    "$HOME/.local/scripts"
    "$HOME/.cargo/bin"
    "$HOME/.pun/bin"
    "$HOME/go/bin"
    "/usr/local/go/bin"
    "/usr/local/bin"
    "/usr/local/sbin"
    "/usr/bin"
    "/bin"
    "/usr/sbin"
    "/sbin"
)

# OS Specific Path Additions
SYSTEM_TYPE=$(/usr/bin/uname -s)
case "$SYSTEM_TYPE" in
    Darwin)
        path=("$HOME/.composer/vendor/bin" $path)
        # Homebrew (Apple Silicon lives outside /usr/local) and the keg-only
        # database clients (psql, mysql), which Homebrew does not link.
        if [[ -n "$HOMEBREW_PREFIX" ]]; then
            path=(
                "$HOME/.composer/vendor/bin" "$HOME/.local/bin" "$HOME/.local/scripts" "$HOME/.cargo/bin" "$HOME/.pun/bin" "$HOME/go/bin"
                "$HOMEBREW_PREFIX/bin" "$HOMEBREW_PREFIX/sbin"
                "$HOMEBREW_PREFIX/opt/libpq/bin" "$HOMEBREW_PREFIX/opt/mysql-client/bin"
                $path
            )
        fi
        ;;
    Linux)
        path=("$HOME/.config/composer/vendor/bin" $path)
        ;;
esac

# Explicitly export to the global environment
export PATH

# --- 4. History Configuration ---
export HISTFILE="$HOME/.zsh_history"
export HISTSIZE=1000000
export SAVEHIST=1000000
setopt appendhistory
setopt sharehistory
setopt histignorealldups

# --- 5. Default Applications ---
export EDITOR="nvim"
export VISUAL="nvim"
export TERMINAL="alacritty"
export BROWSER="brave"

# --- 6. Tool Initializations ---
# Zoxide: Fast directory jumping
if command -v zoxide &> /dev/null; then
    eval "$(zoxide init zsh)"
fi

# mise: replaces nvm, fnm etc.
if command -v mise &> /dev/null; then
    eval "$(mise activate zsh)"
fi

# --- 7. Pager & Documentation ---
export MANPAGER='nvim +Man!'
export MANWIDTH=999

# =========================================================
# OS-Specific Variables
# =========================================================

if [[ "$OSTYPE" == "linux-gnu"* ]]; then
    # ---------------------------------------------------------
    # Fedora (Sway/Wayland)
    # ---------------------------------------------------------

    # Force Qt apps to Wayland
    export QT_QPA_PLATFORM="wayland;xcb"

elif [[ "$OSTYPE" == "darwin"* ]]; then
    # (Optional) Add macOS specific paths
    # export PATH="/usr/local/bin:$PATH"
fi
