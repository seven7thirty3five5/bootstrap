# update's system step on the Mac mini: Homebrew, this machine's system
# package manager.
function _bootstrap_update_system --description 'Update Homebrew and its packages, for update'
    if not command -q brew
        echo 'update: brew is not installed' >&2
        return 1
    end

    _bootstrap_section Homebrew cyan
    _bootstrap_subsection 'Refresh package lists' cyan
    brew update; or return
    # brew upgrade skips casks marked as updating themselves, and they do.
    # If you turn one's updater off, have Homebrew upgrade it anyway with
    # `set -lx HOMEBREW_UPGRADE_GREEDY_CASKS <cask>...` here. Not --greedy for
    # all: Logi Options+ would run its installer with sudo, asking for a password.
    _bootstrap_subsection 'Upgrade packages' cyan
    brew upgrade --no-ask; or return
end
