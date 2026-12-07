if status is-interactive
    set -g fish_greeting

    # Catppuccin Mocha (fish 4.4+), even on a light terminal background.
    fish_config theme choose catppuccin-mocha --color-theme=dark

    # From mise, which conf.d/00-env.fish puts on PATH.
    command -q starship; and starship init fish | source
    command -q fzf; and fzf --fish | source

    # After fzf, so atuin takes ctrl-r.
    command -q atuin; and atuin init fish | source
    command -q zoxide; and zoxide init fish | source

    # Lets `wt switch` change this shell's directory.
    command -q wt; and wt config shell init fish | source

    # Runs the machine's update task from ~, so a project's own `update` task
    # can't take its place.
    abbr --add update 'mise -C ~ run update'
end
