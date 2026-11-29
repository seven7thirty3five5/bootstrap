# doctor's checks on the Mac mini: Homebrew's own, then what Homebrew holds
# that the bootstrap config doesn't. Nothing here removes anything.
function _bootstrap_doctor_system --description 'Check Homebrew, for doctor'
    set -l failed 0
    set -l prefix (brew --prefix)

    _bootstrap_section Homebrew cyan
    _bootstrap_subsection 'brew doctor' cyan
    # brew doctor fails on mere warnings too.
    brew doctor; or set failed 1

    # mise's copy comes first on PATH, so Homebrew's only takes up space.
    # Found by the commands both install, which also catches different names,
    # such as Homebrew's fresh-editor for mise's fresh.
    _bootstrap_subsection 'Installed by both Homebrew and mise' cyan
    set -l both
    for dir in (mise -C ~ bin-paths 2>/dev/null)
        for exe in $dir/*
            set -l brew_exe $prefix/bin/(path basename $exe)
            test -e $brew_exe; or continue
            set -a both (string match --regex --groups-only '/(?:Cellar|Caskroom)/([^/]+)/' (path resolve $brew_exe))
        end
    end
    if set -q both[1]
        set both (printf '%s\n' $both | sort -u)
        printf '   %s\n' $both
        echo "   Remove Homebrew's copies: brew uninstall $both"
    else
        echo '   None'
    end

    # Installed with brew directly. Declare the ones to keep in
    # config.mac-mini.toml, and uninstall the rest.
    _bootstrap_subsection 'Installed by Homebrew, not in the bootstrap config' cyan
    set -l declared (mise -C ~ bootstrap packages status --json 2>/dev/null | jq -r '(.brew.packages // [])[].package, (."brew-cask".packages // [])[].package')
    set -l extra
    for pkg in (brew leaves --installed-on-request) (brew list --cask)
        contains -- $pkg $declared $both; or set -a extra $pkg
    end
    if set -q extra[1]
        printf '   %s\n' $extra
    else
        echo '   None'
    end

    return $failed
end
