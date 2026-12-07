# Sourced by every fish, interactive or not, before config.fish.

# Homebrew's git, fish and btop on the Mac; skipped where Homebrew isn't installed.
test -x /opt/homebrew/bin/brew; and /opt/homebrew/bin/brew shellenv fish | source

# Omarchy's commands, such as omarchy-update in `mise run update`. Omarchy's desktop session has them on PATH, but an SSH login doesn't; skipped where Omarchy isn't installed.
test -d ~/.local/share/omarchy/bin; and fish_add_path -g ~/.local/share/omarchy/bin

# Before mise's activation below, because mise's standalone installer (mise.run) puts mise in ~/.local/bin, and herdr-core's installer puts herdr-core there.
# -g (global) keeps PATH out of universal variables, so this file stays the source of truth.
fish_add_path -g ~/.local/bin
set -gx EDITOR fresh
set -gx VISUAL $EDITOR

# Omarchy's mise package also activates mise in fish (its vendor_conf.d file), unless this is 0.
# The lines below already do, and twice would be once too many.
set -gx MISE_FISH_AUTO_ACTIVATE 0

# Keep last: PATH entries added after activation would outrank mise's tools.
# Full activation for interactive shells, shims for scripts and IDEs.
if command -q mise
    if status is-interactive
        mise activate fish | source
    else
        mise activate fish --shims | source
    end
end
