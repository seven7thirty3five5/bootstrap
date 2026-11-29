# update's system step on Omarchy: omarchy-update upgrades the whole system at
# once, as Arch requires (Omarchy, pacman and AUR packages, its migrations),
# and takes a snapshot first, so you can roll back from the boot menu.
function _bootstrap_update_system --description 'Update Omarchy and its packages, for update'
    _bootstrap_section Omarchy cyan
    _bootstrap_subsection 'Update Omarchy and its packages' cyan
    # -y skips its confirmation.
    omarchy-update -y; or return
end
