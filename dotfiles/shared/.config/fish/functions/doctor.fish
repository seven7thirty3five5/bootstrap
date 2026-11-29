# Every check runs even after one fails. This machine's own checks come from
# dotfiles/<machine>/, as _bootstrap_doctor_system.
function doctor --description 'Check this machine against its bootstrap config, and the sign-ins'
    argparse --name=doctor --max-args=0 h/help -- $argv
    or return

    if set -q _flag_help
        echo 'Usage: doctor'
        echo 'Shows what mise bootstrap would still change and runs mise doctor,'
        echo 'checks the sign-ins for GitHub, Claude Code, Codex, Antigravity and'
        echo "Pi, then runs this machine's own checks. Continues after failures."
        return 0
    end

    set -l failed 0

    _bootstrap_section 'mise bootstrap' magenta
    # A dry run lists only what a real run would change, then the hooks it
    # would run, since those run every time.
    _bootstrap_subsection 'What a run would still change' magenta
    mise -C ~ bootstrap --dry-run; or set failed 1
    _bootstrap_subsection 'mise doctor' magenta
    mise doctor; or set failed 1

    _bootstrap_section Sign-ins blue
    set -lx GH_PROMPT_DISABLED 1
    _bootstrap_signed_in GitHub gh auth status --hostname github.com; or set failed 1
    _bootstrap_signed_in 'Claude Code' claude auth status; or set failed 1
    _bootstrap_signed_in Codex codex login status; or set failed 1
    _bootstrap_signed_in Antigravity agy models; or set failed 1
    _bootstrap_signed_in Pi jq -e 'length > 0' ~/.pi/agent/auth.json; or set failed 1

    _bootstrap_doctor_system; or set failed 1

    return $failed
end
