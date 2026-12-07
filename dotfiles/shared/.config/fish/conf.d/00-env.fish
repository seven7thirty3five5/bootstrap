# Sourced by every fish, before config.fish.

# Homebrew, on the Mac.
test -x /opt/homebrew/bin/brew; and /opt/homebrew/bin/brew shellenv fish | source

# Omarchy's commands, which an SSH login doesn't otherwise get.
test -d ~/.local/share/omarchy/bin; and fish_add_path -g ~/.local/share/omarchy/bin

# Where mise's and herdr-core's installers put them.
fish_add_path -g ~/.local/bin

set -gx EDITOR fresh
set -gx VISUAL $EDITOR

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
