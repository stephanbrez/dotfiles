# macOS-specific environment

# base-env exports BROWSER=librewolf for Linux hosts. macOS doesn't install
# librewolf, and the export overrides the system default-browser setting.
# Unset it here so the macOS default browser wins.
unset BROWSER

# Docker Desktop CLI — macOS installs it outside the Homebrew tree
# (~/.docker/bin), so it needs an explicit PATH entry. Linux boxes get
# docker from the distro, so this stays in the macOS tier.
export PATH="$PATH:$HOME/.docker/bin"

# macOS ncurses (used by /usr/bin/less, which bat pagers through) does not
# read XDG_DATA_HOME. Point TERMINFO at the XDG dir so user-compiled terminfo
# (e.g. wezterm) is found without ~/.terminfo or system installs.
export TERMINFO="$XDG_DATA_HOME/terminfo"

# Homebrew — PATH & env vars now sourced in 00-base-env.zsh (before the
# PATH builder), so the builder's $HOME/.local/bin ordering is preserved.
