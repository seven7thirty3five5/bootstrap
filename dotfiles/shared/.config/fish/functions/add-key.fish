# add-key '<public key>': lets your phone SSH in to this Mac with its key.
function add-key --description 'Let your phone log in over SSH with its key'
    set -l key (string join ' ' -- $argv | string trim | string match -v '')
    if not printf '%s\n' $key | ssh-keygen -l -f - >/dev/null 2>&1
        echo "add-key: not a public key. Usage: add-key '<public key>'" >&2
        return 1
    end

    mkdir -p ~/.ssh
    chmod 700 ~/.ssh
    printf '%s\n' $key >>~/.ssh/authorized_keys
    chmod 600 ~/.ssh/authorized_keys
    printf '%s\n' $key | ssh-keygen -l -f -
end
