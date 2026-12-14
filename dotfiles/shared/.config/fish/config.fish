if status is-interactive
    set -g fish_greeting

    # Catppuccin Mocha (fish 4.4+), even on a light terminal background.
    fish_config theme choose catppuccin-mocha --color-theme=dark

    # From mise, which conf.d/00-env.fish puts on PATH.
    command -q starship; and starship init fish | source
    command -q fzf; and fzf --fish | source

    # After fzf, so atuin takes ctrl-r, and ctrl-t for agents' threads.
    command -q atuin; and atuin init fish | source
    command -q zoxide; and zoxide init fish | source

    # Lets `wt switch` change this shell's directory.
    command -q wt; and wt config shell init fish | source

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

    # Runs the machine's update task from ~, so a project's own `update` task
    # can't take its place.
    abbr --add update 'mise -C ~ run update'

    # Sends this repository's edits, such as to a dotfile, to GitHub's main:
    # save "Name the machine in the prompt". From ~, as update is.
    abbr --add save 'mise -C ~ run save'

    # Finishes a save that stopped after opening its pull request, and puts
    # this repository back on main. From ~, as update is.
    abbr --add land 'mise -C ~ run land'
end
