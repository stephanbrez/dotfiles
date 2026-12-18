# ███████╗██████╗ ██████╗  ██████╗ ███████╗██╗██╗     ███████╗
# ╚══███╔╝██╔══██╗██╔══██╗██╔═══██╗██╔════╝██║██║     ██╔════╝
#   ███╔╝ ██████╔╝██████╔╝██║   ██║█████╗  ██║██║     █████╗  
#  ███╔╝  ██╔═══╝ ██╔══██╗██║   ██║██╔══╝  ██║██║     ██╔══╝  
# ███████╗██║     ██║  ██║╚██████╔╝██║     ██║███████╗███████╗
# ╚══════╝╚═╝     ╚═╝  ╚═╝ ╚═════╝ ╚═╝     ╚═╝╚══════╝╚══════╝
#
# Base environment for all machines
# Sourced by .zprofile-dispatch
#
# ╔════════════════════════════════════════════════╗
# ║  ░█▄█░█▀▀░▀█▀░█░█░█▀█░█▀▄░█▀█░█░░░█▀█░█▀▀░█░█  ║
# ║  ░█░█░█▀▀░░█░░█▀█░█░█░█░█░█░█░█░░░█░█░█░█░░█░  ║
# ║  ░▀░▀░▀▀▀░░▀░░▀░▀░▀▀▀░▀▀░░▀▀▀░▀▀▀░▀▀▀░▀▀▀░░▀░  ║
# ╚════════════════════════════════════════════════╝
#
# Force XDG specification compliance: 
# https://specifications.freedesktop.org/basedir-spec/basedir-spec-latest
# https://wiki.archlinux.org/title/XDG_Base_Directory
# Then set system defaults, tools, plugins, and finally build the path last
# in case paths require env variables.
# 
# ======== ======== #

# You may need to manually set your language environment
export LANG=en_US.UTF-8

# follow XDG base dir specification
export XDG_CONFIG_HOME="$HOME/.config"
export XDG_DATA_HOME="$HOME/.local/share"
export XDG_STATE_HOME="$HOME/.local/state"
export XDG_CACHE_HOME="$HOME/.cache"

# ZDOTDIR is set in ~/.zprofile (the entry point)
# This file is sourced after ZDOTDIR is already set

# ======== secrets ======== #
# source private environment variables (if file exists)
[[ -f "$ZDOTDIR/.zsh-secrets" ]] && source "$ZDOTDIR/.zsh-secrets"

# ======== Homebrew (macOS only) ======== #
# PATH contribution must land BEFORE the PATH builder below (PATHS section):
# brew shellenv prepends /opt/homebrew/bin, and the builder then puts
# $HOME/bin and $HOME/.local/bin in front of it. Apple Silicon only
# (/opt/homebrew). Moved here from 10-macos-env.zsh, which sourced after
# this file and clobbered the builder's ordering.
if [[ "$(uname -s)" == Darwin && -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi

###########################
#        DEFAULTS         #
###########################
export EDITOR="nvim"
# --- config ----
# export MANPATH="/usr/local/man:$MANPATH"

# Preferred editor for local and remote sessions
# if [[ -n $SSH_CONNECTION ]]; then
#   export EDITOR='vim'
# else
#   export EDITOR='mvim'
# fi
# export TERM="/usr/bin/open-wezterm-here"
# export TERMINAL="/usr/bin/open-wezterm-here"
# export MUSPLAYER="termusic"
export BROWSER="librewolf"
export BROWSER2="firefox"
# export DISPLAY=:0 # useful for some scripts

# history files
export LESSHISTFILE="$XDG_CACHE_HOME/less_history"
export PYTHON_HISTORY="$XDG_DATA_HOME/python/history"

###########################
#          TOOLS          #
###########################
# moving other files and some other vars
# export XINITRC="$XDG_CONFIG_HOME/x11/xinitrc"
# export XPROFILE="$XDG_CONFIG_HOME/x11/xprofile"
# export XRESOURCES="$XDG_CONFIG_HOME/x11/xresources"
# export GTK2_RC_FILES="$XDG_CONFIG_HOME/gtk-2.0/gtkrc-2.0" # gtk 3 & 4 are XDG compliant
# export WGETRC="$XDG_CONFIG_HOME/wget/wgetrc"
# export PYTHONSTARTUP="$XDG_CONFIG_HOME/python/pythonrc"
# export GNUPGHOME="$XDG_DATA_HOME/gnupg"
export BUN_INSTALL="$XDG_DATA_HOME/bun"         # force bun global installs out of $XDG_CACHE_HOME/.bun
export CARGO_HOME="$XDG_DATA_HOME/cargo"
export RUSTUP_HOME="$XDG_DATA_HOME/rustup"
export JUPYTER_CONFIG_DIR="$XDG_CONFIG_HOME/jupyter"
export CLAUDE_CONFIG_DIR="$XDG_DATA_HOME/claude-code"
export CODEX_HOME="$XDG_DATA_HOME/codex"
export PI_CONFIG_DIR=".config/omp"              # OMP uses a path relative to $HOME. need to run `omp config init-xdg` first
export HEADROOM_ALLOWED_BASE_URLS="192.168.20.10,opencode.ai,openrouter.ai"  # headroom SSRF guard: every host omp puts in x-headroom-base-url; allowlist mode is allow-only, so a proxy started by `headroom wrap *` needs the full list
export CONDA_ROOT="/opt/conda/"
export CONDA_EXE="$CONDA_ROOT/bin/conda"
export MAMBA_EXE="$CONDA_ROOT/bin/mamba"
export MAMBA_ROOT_PREFIX="$XDG_DATA_HOME/conda"
export GOPATH="$XDG_DATA_HOME/go"
export GOBIN="$GOPATH/bin"
# export GOMODCACHE="$XDG_CACHE_HOME/go/mod"
# export NPM_CONFIG_USERCONFIG="$XDG_CONFIG_HOME/npm/npmrc"
# export GRADLE_USER_HOME="$XDG_DATA_HOME/gradle"
# export NUGET_PACKAGES="$XDG_CACHE_HOME/NuGetPackages"
# export _JAVA_OPTIONS=-Djava.util.prefs.userRoot="$XDG_CONFIG_HOME/java"
# export _JAVA_AWT_WM_NONREPARENTING=1
# export PIPX_HOME="$XDG_DATA_HOME/pipx"
# export PIPX_BIN_DIR="$HOME/.local/bin"
# export PARALLEL_HOME="$XDG_CONFIG_HOME/parallel"
# export FFMPEG_DATADIR="$XDG_CONFIG_HOME/ffmpeg"
# export WINEPREFIX="$XDG_DATA_HOME/wineprefixes/default"
# export DATE=$(date "+%A, %B %e  %_I:%M%P")

# colored less + termcap vars
export LESS="-R"
# Start blink → set text to bold red
export LESS_TERMCAP_mb="$(printf '%b' '[1;31m')"
# Start bold → set text to bold cyan
export LESS_TERMCAP_md="$(printf '%b' '[1;36m')"
# End all modes (reset to normal text)
export LESS_TERMCAP_me="$(printf '%b' '[0m')"
# Start standout (reverse video or highlight) → blue background + yellow text
export LESS_TERMCAP_so="$(printf '%b' '[01;44;33m')"
# End standout → reset formatting
export LESS_TERMCAP_se="$(printf '%b' '[0m')"
# Start underline → bold green
export LESS_TERMCAP_us="$(printf '%b' '[1;32m')"
# End underline → reset formatting
export LESS_TERMCAP_ue="$(printf '%b' '[0m')"

###########################
#         PLUGINS         #
###########################

# ======== emoji-fzf ======== #
# Path to the emoji-fzf executable
EMOJI_FZF_BIN_PATH="emoji-fzf"
# Bind to Ctrl-K by default. Unset to disable.
EMOJI_FZF_BINDKEY=
# Fuzzy matching tool to use for the emoji selection
EMOJI_FZF_FUZZY_FINDER=fzf
# Optional arguments to pass to the fuzzy finder tool
EMOJI_FZF_FUZZY_FINDER_ARGS=
# Path to an optional custom alias JSON file
EMOJI_FZF_CUSTOM_ALIASES=
# Set to non-empty value to prepend the emoji before the emoji aliases
EMOJI_FZF_PREPEND_EMOJIS=1
# Set to non-empty value to skip the creation of shell aliases
EMOJI_FZF_NO_ALIAS=
# Set clipboard management tool
EMOJI_FZF_CLIPBOARD="xsel -b"

# ======== fzf ======== #
# https://github.com/junegunn/fzf

# use fd instead of find
export FZF_DEFAULT_COMMAND='fd --type f --hidden --follow --strip-cwd-prefix --exclude .git'
export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"    # use fd for ctrl-t
# Preview file content using bat (https://github.com/sharkdp/bat)
export FZF_CTRL_T_OPTS="
  --preview 'batcat -n --color=always {}'
  --bind 'ctrl-/:change-preview-window(down|hidden|)'"

# use fd for subdirectories
export FZF_ALT_C_COMMAND="fd --type d --hidden --follow --exclude .git"
# Preview directories with eza 
export FZF_ALT_C_OPTS="--preview 'eza --tree --color=always {} | head -200'"

# history widget settings
# export FZF_CTRL_R_OPTS="--style minimal --color 16 --info inline --no-sort --no-preview" # separate opts for history widget
# CTRL-Y to copy the command into clipboard using pbcopy
export FZF_CTRL_R_OPTS="
  --bind 'ctrl-y:execute-silent(echo -n {2..} | pbcopy)+abort'
  --info inline
  --no-sort
  --color header:italic
  --header 'Press CTRL-Y to copy command into clipboard'
  --preview 'echo {}' --preview-window down:3:hidden:wrap --bind '?:toggle-preview'"

# Rose Pine Dawn Theme
export FZF_DEFAULT_OPTS="
	--color=fg:#797593,bg:#faf4ed,hl:#d7827e
	--color=fg+:#575279,bg+:#f2e9e1,hl+:#d7827e
	--color=border:#dfdad9,header:#286983,gutter:#faf4ed
	--color=spinner:#ea9d34,info:#56949f,separator:#dfdad9
	--color=pointer:#907aa9,marker:#b4637a,prompt:#797593"
# export FZF_DEFAULT_OPTS="--style minimal --color 16 --layout=reverse --height 30% --preview='bat -p --color=always {}'"
# export MANPAGER="less -R --use-color -Dd+r -Du+b" # colored man pages
export STARSHIP_CONFIG=$HOME/.config/starship.toml

###########################
#          PATHS          #
###########################

# Build a deduped path
typeset -U path PATH
typeset -a preferred_path

# Enforce preferred ordering
preferred_path=(/usr/local/bin)
[[ -n $CARGO_HOME && -d $CARGO_HOME/bin ]] && preferred_path+=($CARGO_HOME/bin)
# Requires `npm config set prefix "$XDG_DATA_HOME/npm"`.
[[ -d $XDG_DATA_HOME/npm/bin ]] && preferred_path+=($XDG_DATA_HOME/npm/bin)
[[ -d $BUN_INSTALL/bin ]] && preferred_path+=($BUN_INSTALL/bin)
preferred_path+=(/opt/nvim)

path=($preferred_path $path)
unset preferred_path

# Add entries only if they exist
[[ -d $HOME/bin ]]           && path=($HOME/bin $path)
[[ -d $HOME/.local/bin ]]    && path=($HOME/.local/bin $path)

export PATH
