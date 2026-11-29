# update's system step on the VPS: apt. Security updates also install
# themselves every day (unattended-upgrades); this takes everything else.
function _bootstrap_update_system --description "Update apt's packages, for update"
    _bootstrap_section apt cyan
    _bootstrap_subsection 'Refresh package lists' cyan
    sudo apt-get update; or return
    # full-upgrade also takes updates that need new packages, such as a new
    # kernel. confdef and confold keep config files you changed, without asking.
    _bootstrap_subsection 'Upgrade packages' cyan
    sudo env DEBIAN_FRONTEND=noninteractive apt-get full-upgrade -y \
        -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold
    or return
    if test -e /var/run/reboot-required
        echo '   A reboot finishes this upgrade: sudo reboot'
    end
end
