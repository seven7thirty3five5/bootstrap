# doctor's checks on Omarchy: what install.sh sets up outside mise.
function _bootstrap_doctor_system --description 'Check Tailscale and passwordless sudo, for doctor'
    set -l failed 0

    _bootstrap_section Omarchy cyan
    _bootstrap_subsection Tailscale cyan
    tailscale status --peers=false; or set failed 1

    _bootstrap_subsection 'Passwordless sudo' cyan
    if omarchy-sudo-passwordless --active
        echo '   ✓ On, from omarchy-sudo-passwordless'
    else
        echo '   ✗ Off. Run install.sh again to turn it on.'
        set failed 1
    end

    return $failed
end
