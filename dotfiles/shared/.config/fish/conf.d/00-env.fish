# Sourced by every fish, before config.fish.

# The XDG base directories, spelled out even where they're the default, so
# tools on the Mac keep their files where Linux does instead of in ~/Library:
# lazygit and pnpm then read their dotfiles from ~/.config.
set -gx XDG_CONFIG_HOME $HOME/.config
set -gx XDG_DATA_HOME $HOME/.local/share
set -gx XDG_STATE_HOME $HOME/.local/state
set -gx XDG_CACHE_HOME $HOME/.cache

# eza's own setting, since on the Mac it looks for its theme in ~/Library even
# with those set.
set -gx EZA_CONFIG_DIR $XDG_CONFIG_HOME/eza

# Homebrew, on the Mac.
test -x /opt/homebrew/bin/brew; and /opt/homebrew/bin/brew shellenv fish | source

# Omarchy's commands, which an SSH login doesn't otherwise get.
test -d ~/.local/share/omarchy/bin; and fish_add_path -g ~/.local/share/omarchy/bin

# Where mise's and herdr-core's installers put them.
fish_add_path -g ~/.local/bin

set -gx EDITOR fresh
set -gx VISUAL $EDITOR

# Catppuccin Mocha for the Markdown gh renders, such as a pull request's
# description, from https://github.com/catppuccin/glamour
set -gx GLAMOUR_STYLE $XDG_CONFIG_HOME/glamour/catppuccin-mocha.json

# Omarchy's mise package would activate mise a second time.
set -gx MISE_FISH_AUTO_ACTIVATE 0

# Last, so mise's tools come first on PATH. Shims for scripts and IDEs.
if command -q mise
    if status is-interactive
        mise activate fish | source
    else
        mise activate fish --shims | source
    end
end
