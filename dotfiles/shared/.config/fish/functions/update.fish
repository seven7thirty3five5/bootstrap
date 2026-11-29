# Each step's comments explain it; the first step that fails stops the update.
# The system step differs per machine: _bootstrap_update_system comes from
# dotfiles/<machine>/.
function update --description 'Update the system, mise and its tools, then apply the bootstrap repository'
    argparse --name=update --max-args=0 h/help -- $argv
    or return

    if set -q _flag_help
        echo 'Usage: update'
        echo 'Updates the system packages, mise and its tools, gh extensions and'
        echo 'herdr-core, then pulls the bootstrap repository (~/.config/mise) and'
        echo 'applies it with mise bootstrap, accepting every confirmation.'
        echo 'Stops at the first step that fails.'
        return 0
    end

    for tool in mise git
        if not command -q $tool
            echo "update: $tool is not installed" >&2
            return 1
        end
    end

    # Never stop to ask: accept mise's questions and turn off gh's prompts.
    set -lx MISE_YES 1
    set -lx GH_PROMPT_DISABLED 1

    # Homebrew, Omarchy or apt first, so mise's packages build on a current system.
    _bootstrap_update_system; or return

    _bootstrap_section mise magenta
    # Where mise's own installer (mise.run) put it. Omarchy's mise is a pacman
    # package instead, which the system step already updated.
    if test -x ~/.local/bin/mise
        _bootstrap_subsection 'Upgrade mise' magenta
        mise self-update --yes; or return
    end
    _bootstrap_subsection 'Upgrade tools' magenta
    # --global selects the machine's tools even inside a project that pins
    # different versions, without reading or changing its config or lockfile.
    mise upgrade --global --yes; or return

    # gh's extensions, such as gh-dash, are installed by gh, not mise.
    if command -q gh
        _bootstrap_section 'gh extensions' blue
        _bootstrap_subsection 'Upgrade extensions' blue
        gh extension upgrade --all; or return
    end

    # herdr-core updates itself, and its terminals keep running. Herdr, the
    # Mac app, installs it, so it is missing on the other machines.
    if command -q hc
        _bootstrap_section herdr-core green
        _bootstrap_subsection 'Upgrade herdr-core' green
        hc update; or return
    end

    set -l repo ~/.config/mise
    set -q MISE_CONFIG_DIR; and set repo $MISE_CONFIG_DIR
    _bootstrap_section Bootstrap yellow
    # A fast-forward only: when your commits and the remote's have diverged,
    # this stops for you to sort them out.
    _bootstrap_subsection 'Pull the bootstrap repository' yellow
    git -C $repo pull --ff-only; or return
    # From home, so the current directory's project config stays out of it.
    # --prune-dotfiles removes links to files the repository no longer has.
    _bootstrap_subsection 'Apply it' yellow
    mise -C ~ bootstrap --prune-dotfiles --yes; or return
end
