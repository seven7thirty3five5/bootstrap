if status is-interactive
    set -g fish_greeting

    # From mise, which conf.d/00-env.fish puts on PATH.
    command -q starship; and starship init fish | source
    command -q fzf; and fzf --fish | source

    # After fzf, so atuin takes ctrl-r, and ctrl-t for agents' threads.
    command -q atuin; and atuin init fish | source
    command -q zoxide; and zoxide init fish | source

    # eza in place of ls: ls lists folders first, ll is the long view with a
    # git column, la is ll with dotfiles, and lt is a two-level tree. Icons
    # show only in a terminal.
    set -gx EZA_ICONS_AUTO 1
    abbr --add ls eza --group-directories-first
    abbr --add ll eza --long --git --group-directories-first
    abbr --add la eza --long --all --git --group-directories-first
    abbr --add lt eza --tree --level=2 --group-directories-first

    # e opens your editor (EDITOR), which conf.d/00-env.fish sets.
    abbr --add e $EDITOR

    # Use zoxide's exact-path form to avoid fuzzy matches.
    abbr --add mz 'if test -n "$MISE_CONFIG_DIR"; z -- "$MISE_CONFIG_DIR"; else; z -- "$HOME/.config/mise"; end'

    # Run from ~ so a project's tasks can't take their place. Report missing
    # tools instead of installing them before the checks.
    abbr --add doctor 'mise -C ~ run --skip-tools doctor'
    abbr --add update 'mise -C ~ run update'
end
