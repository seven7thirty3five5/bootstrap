function p --description 'Pick a project and open Pi there'
    set -l root ~/Projects
    set -l projects "$root"/*/
    if not set -q projects[1]
        printf 'p: No project folders in %s\n' "$root" >&2
        return 1
    end

    set -l project (path basename -Z -- $projects |
        fzf +m --read0 --print0 --prompt='Project> ' | string split0)
    or return

    cd -- "$root/$project"; and command pi
end
