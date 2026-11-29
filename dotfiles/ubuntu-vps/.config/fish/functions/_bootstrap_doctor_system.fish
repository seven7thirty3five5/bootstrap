# doctor's checks on the VPS: Tailscale, its only way in, and a waiting reboot.
function _bootstrap_doctor_system --description 'Check Tailscale and pending reboots, for doctor'
    set -l failed 0

    _bootstrap_section 'This VPS' cyan
    _bootstrap_subsection Tailscale cyan
    tailscale status --peers=false; or set failed 1

    _bootstrap_subsection Reboot cyan
    if test -e /var/run/reboot-required
        echo '   An upgrade is waiting for a reboot: sudo reboot'
    else
        echo '   ✓ Not needed'
    end

    return $failed
end
