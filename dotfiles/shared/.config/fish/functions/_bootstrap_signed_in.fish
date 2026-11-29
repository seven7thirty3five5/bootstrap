# Runs the check quietly and prints one line for it. Fails when the check does,
# so doctor can count it.
function _bootstrap_signed_in --argument-names name --description 'Report whether doctor finds a sign-in'
    if $argv[2..-1] >/dev/null 2>&1
        printf '   ✓ %s\n' $name
    else
        printf '   ✗ %s: not signed in. Run install.sh again to sign in.\n' $name
        return 1
    end
end
