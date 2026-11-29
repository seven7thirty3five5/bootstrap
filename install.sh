#!/bin/sh
# Sets up this machine from github.com/seven7thirty3five5/bootstrap. Run it on
# the machine, and name the machine:
#
#   curl -fsSL https://raw.githubusercontent.com/seven7thirty3five5/bootstrap/main/install.sh | sh -s -- <machine>
#
#   mac-mini     the Mac mini. Run it as yourself, in a terminal on the Mac.
#   omarchy-vm   Omarchy in Try Omarchy. Run it as yourself, in Omarchy's own
#                terminal.
#   ubuntu-vps   the VPS, in two runs of the same command. First as root over
#                the provider's SSH: the dev account and Tailscale. Then as dev
#                over Tailscale SSH: everything else, OpenSSH's end included.
#
# The name is needed on the first run only: ~/.config/mise/miserc.local.toml
# keeps it, and ~/.config/mise/install.sh runs again without it.
#
# The script does what has to happen before mise can run, clones this
# repository to ~/.config/mise as mise's global config, and runs
# `mise bootstrap`, which applies conf.d/shared.toml and the machine's
# config.<machine>.toml. The sign-ins come last, so mise bootstrap never waits
# for you, except for sudo's password on the Mac. Every step checks first and
# skips what is done: a second run changes nothing.
#
# Plain POSIX sh, so it runs under dash, Ubuntu's /bin/sh. All of it is inside
# the function setup, which the last line calls: a download cut off part way
# defines nothing and runs nothing.

setup() {
  set -eu

  REPO=seven7thirty3five5/bootstrap
  REPO_URL=https://github.com/$REPO.git
  ONE_LINER="curl -fsSL https://raw.githubusercontent.com/$REPO/main/install.sh | sh -s --"
  MISE_MIN=2026.11.14 # the mise this repository was tested with
  VPS_NAME=kurtis-ubuntu-vps
  CONFIG_DIR=${MISE_CONFIG_DIR:-$HOME/.config/mise}
  MISE_DATA=${MISE_DATA_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/mise}
  GH_SHIM=$MISE_DATA/shims/gh
  BACKUP='' # this run's backup folder, made when something first moves
  STEP=0
  STEPS=0
  SKIPPED='' # sign-ins skipped this run

  # Output --------------------------------------------------------------------

  # Colors only on a terminal, and never with NO_COLOR set (https://no-color.org).
  if [ -t 1 ] && [ -z "${NO_COLOR:-}" ] && [ "${TERM:-dumb}" != dumb ]; then
    ESC=$(printf '\033')
    BOLD="${ESC}[1m" DIM="${ESC}[2m" RED="${ESC}[31m" GREEN="${ESC}[32m"
    YELLOW="${ESC}[33m" BLUE="${ESC}[34m" RESET="${ESC}[0m"
  else
    BOLD='' DIM='' RED='' GREEN='' YELLOW='' BLUE='' RESET=''
  fi

  # Headings are 72 columns wide. The script doesn't ask the terminal for its
  # width: run through `curl ... | sudo sh`, sudo-rs stops stty.
  WIDTH=72

  # A line of $1 box-drawing characters.
  hr() {
    hr_line=''
    hr_left=$1
    while [ "$hr_left" -gt 0 ]; do
      hr_line="$hr_line─"
      hr_left=$((hr_left - 1))
    done
    printf '%s' "$hr_line"
  }

  # A full-width heading in color $1: "── TEXT ─────".
  heading() { printf '\n%s%s── %s %s%s\n' "$BOLD" "$1" "$2" "$(hr $((WIDTH - 4 - ${#2})))" "$RESET"; }

  step() {
    STEP=$((STEP + 1))
    STEP_TITLE=$1
    heading "$BLUE" "$STEP/$STEPS  $1"
  }

  ok() { printf '   %s✓%s %s\n' "$GREEN" "$RESET" "$*"; }                        # done just now
  already() { printf '   %s✓ %s%s\n' "$DIM" "$*" "$RESET"; }                     # was done before
  doing() { printf '   %s→%s %s\n' "$BLUE" "$RESET" "$*"; }                      # starting something slow
  ask() { printf '   %s?%s %s%s%s\n' "$YELLOW" "$RESET" "$BOLD" "$*" "$RESET"; } # your turn
  warn() { printf '   %s! %s%s\n' "$YELLOW" "$*" "$RESET" >&2; }
  die() {
    printf '   %s✗ %s%s\n' "$RED" "$*" "$RESET" >&2
    exit 1
  }

  # A path under home, written with ~ for messages.
  tilde() {
    case $1 in
    "$HOME"/*)
      # shellcheck disable=SC2088 # a literal ~, for display
      printf '~/%s' "${1#"$HOME"/}"
      ;;
    *) printf '%s' "$1" ;;
    esac
  }

  # Run a command with its output indented and dimmed under the step. The
  # output goes through sed, so the command's exit status comes back on fd 4.
  indented() {
    exec 3>&1
    indented_status=$({ {
      indented_rc=0
      "$@" </dev/null 2>&1 3>&- 4>&- || indented_rc=$?
      echo "$indented_rc" >&4
    } | sed "s/^/     $DIM/; s/\$/$RESET/" >&3; } 4>&1)
    exec 3>&-
    return "$indented_status"
  }

  # Run a command on the terminal with a copy of its stderr in file $1. stderr
  # goes through tee, so the command's exit status comes back on fd 4.
  keep_stderr() {
    keep_file=$1
    shift
    exec 3>&1
    keep_status=$({ {
      keep_rc=0
      "$@" </dev/tty 2>&1 >&3 3>&- 4>&- || keep_rc=$?
      echo "$keep_rc" >&4
    } | tee "$keep_file" >&2; } 4>&1)
    exec 3>&-
    return "$keep_status"
  }

  # On failure or Ctrl-C after the checks, say which step stopped.
  on_exit() {
    exit_status=$?
    [ "$exit_status" -ne 0 ] && [ "$STEP" -gt 1 ] || return 0
    case $exit_status in
    130 | 143) next="Run the same command again to carry on" ;;
    *) next="Fix the cause above and run the same command again" ;;
    esac
    printf '\n%s%sStopped at step %s/%s, %s. %s: it skips what is already done.%s\n\n' \
      "$BOLD" "$RED" "$STEP" "$STEPS" "$STEP_TITLE" "$next" "$RESET" >&2
  }

  usage() {
    cat <<EOF
Usage: install.sh <machine>

  mac-mini     the Mac mini
  omarchy-vm   Omarchy in Try Omarchy
  ubuntu-vps   the VPS: as root first, then as dev over Tailscale SSH

The machine is needed on the first run only. See the top of install.sh.
EOF
  }

  # The machine ------------------------------------------------------------

  # What an earlier run saved with --save-env: env = ["<machine>"].
  saved_machine() {
    sed -n 's/^ *env *= *\[ *"\([a-z0-9-]*\)".*/\1/p' "$CONFIG_DIR/miserc.local.toml" 2>/dev/null | head -n 1
  }

  pick_machine() {
    [ $# -le 1 ] || {
      usage >&2
      exit 2
    }
    saved=$(saved_machine)
    case ${1:-} in
    -h | --help)
      usage
      exit 0
      ;;
    '')
      [ -n "$saved" ] || {
        usage >&2
        exit 2
      }
      MACHINE=$saved
      ;;
    mac-mini | omarchy-vm | ubuntu-vps)
      MACHINE=$1
      [ -z "$saved" ] || [ "$saved" = "$MACHINE" ] ||
        die "An earlier run set this machine up as $saved. To start over as $MACHINE, delete $(tilde "$CONFIG_DIR/miserc.local.toml") first."
      ;;
    *)
      printf "install.sh: unknown machine '%s'\n\n" "$1" >&2
      usage >&2
      exit 2
      ;;
    esac
  }

  need_terminal() {
    (exec </dev/tty) 2>/dev/null || die "This needs a terminal for its prompts. Connect with 'ssh -t', or run it in a terminal on the machine."
  }

  not_root() {
    [ "$(id -u)" -ne 0 ] || die "Run this as your own user, not root. It uses sudo where it has to."
  }

  # Ubuntu 26.04 or newer, else stop.
  check_ubuntu() {
    # os-release sets NAME, VERSION and more, so read it in a subshell.
    # shellcheck source=/dev/null
    RELEASE=$(. /etc/os-release && [ "$ID" = ubuntu ] && dpkg --compare-versions "$VERSION_ID" ge 26.04 && printf '%s' "$PRETTY_NAME") ||
      die "ubuntu-vps needs Ubuntu 26.04 or newer."
  }

  # Helpers for the steps -----------------------------------------------------

  # Run a command as root: directly when this is root, else through sudo.
  as_root() {
    if [ "$(id -u)" -eq 0 ]; then
      "$@"
    else
      sudo "$@"
    fi
  }

  # Run one of mise's tools, from home so no project config joins in. stdin is
  # the script itself under `curl | sh`, so anything interactive reads the
  # terminal instead.
  tool() { (cd "$HOME" && exec </dev/tty && "$MISE" exec -- "$@"); }

  # $1 >= $2, for versions like 2026.11.14.
  version_ge() {
    [ "$(printf '%s\n%s\n' "$1" "$2" | sort -t. -k1,1n -k2,2n -k3,3n | head -n 1)" = "$2" ]
  }

  # Move a file or directory under home into this run's backup folder, at the
  # same path, and say so.
  back_up() {
    [ -n "$BACKUP" ] || BACKUP=$HOME/.local/state/bootstrap/backup-$(date +%Y%m%d-%H%M%S)
    back_up_rel=${1#"$HOME"/}
    mkdir -p "$BACKUP/$(dirname "$back_up_rel")"
    mv "$1" "$BACKUP/$back_up_rel"
    ok "Moved $(tilde "$1") to $(tilde "$BACKUP")/"
  }

  # The repository's URL in any of the forms git accepts.
  is_our_origin() {
    case $1 in
    "https://github.com/$REPO" | "https://github.com/$REPO.git" | "git@github.com:$REPO" | \
      "git@github.com:$REPO.git" | "ssh://git@github.com/$REPO" | "ssh://git@github.com/$REPO.git") return 0 ;;
    *) return 1 ;;
    esac
  }

  # Whether directory $1 holds a link into this repository's dotfiles, as a
  # directory mise has deployed into does.
  holds_our_link() {
    find "$1" -type l 2>/dev/null | {
      while IFS= read -r holds_link; do
        case $(readlink "$holds_link") in "$CONFIG_DIR"/dotfiles/*) exit 0 ;; esac
      done
      exit 1
    }
  }

  # sign_in NAME CHECK HOW COMMAND...: unless the CHECK function says you are
  # signed in to NAME, explain HOW and run COMMAND, then check again. Ctrl-C
  # skips one sign-in instead of stopping the script. Skipped sign-ins are
  # listed at the end, and the next run asks again.
  sign_in() {
    sign_in_name=$1 sign_in_check=$2 sign_in_how=$3
    shift 3
    if "$sign_in_check"; then
      already "Signed in to $sign_in_name"
      return 0
    fi
    ask "$sign_in_how Ctrl-C skips it."
    trap : INT
    tool "$@" || true
    trap 'exit 130' INT
    if "$sign_in_check"; then
      ok "Signed in to $sign_in_name"
    else
      printf '\n' # a skipped sign-in can leave the cursor after its prompt
      warn "Not signed in to $sign_in_name. The next run asks again."
      SKIPPED="${SKIPPED:+$SKIPPED, }$sign_in_name"
      return 1
    fi
  }

  signed_in_github() { tool gh auth status --hostname github.com >/dev/null 2>&1; }
  signed_in_claude() { tool claude auth status >/dev/null 2>&1; }
  signed_in_codex() { tool codex login status >/dev/null 2>&1; }
  signed_in_antigravity() { tool agy models >/dev/null 2>&1; }
  signed_in_pi() { tool jq -e 'length > 0' "$HOME/.pi/agent/auth.json" >/dev/null 2>&1; }

  # Signed in to Tailscale, and carrying tag $1.
  tailscale_tagged() {
    tailscale status >/dev/null 2>&1 &&
      tailscale status --json --peers=false 2>/dev/null | grep -q "\"$1\""
  }

  # Steps used by every machine ------------------------------------------------

  # mise from its own installer, in ~/.local/bin, on the Mac and the VPS.
  install_mise() {
    step "mise"
    MISE=$HOME/.local/bin/mise
    if [ -x "$MISE" ]; then
      already "mise is installed in ~/.local/bin"
    else
      doing "Installing the latest mise with its installer (mise.run)"
      # No activation hint: the fish config activates mise.
      indented sh -c "curl -fsSL https://mise.run | MISE_INSTALL_HELP=0 sh"
      [ -x "$MISE" ] || die "The mise installer failed."
      ok "Installed mise in ~/.local/bin"
    fi
    if ! version_ge "$("$MISE" --version | awk '{print $1}')" "$MISE_MIN"; then
      doing "Updating mise, which is older than $MISE_MIN"
      indented "$MISE" self-update --yes
      ok "Updated mise"
    fi
    use_mise
  }

  # Put mise on PATH for the rest of this run: its hooks call `mise exec`.
  use_mise() {
    mise_dir=$(dirname "$MISE")
    PATH=$mise_dir:$PATH
    export PATH
  }

  clone_config() {
    step "This repository, as mise's global config"
    command -v git >/dev/null || die "git is missing. Install it, then run this again."
    if [ -d "$CONFIG_DIR/.git" ] && is_our_origin "$(git -C "$CONFIG_DIR" remote get-url origin 2>/dev/null || true)"; then
      already "$(tilde "$CONFIG_DIR") is a checkout of $REPO"
      return 0
    fi
    # mise reads ~/.config/mise as its global config, so an older one moves aside.
    if [ -e "$CONFIG_DIR" ] && [ -n "$(ls -A "$CONFIG_DIR" 2>/dev/null)" ]; then
      back_up "$CONFIG_DIR"
      [ ! -f "$BACKUP/${CONFIG_DIR#"$HOME"/}/config.toml" ] ||
        warn "Its config.toml, with any tools 'mise use -g' added, is in the backup. Add back the ones you still want with 'mise use -g'."
    fi
    rmdir "$CONFIG_DIR" 2>/dev/null || true
    mkdir -p "$(dirname "$CONFIG_DIR")"
    doing "Cloning $REPO into $(tilde "$CONFIG_DIR")"
    indented git clone --quiet "$REPO_URL" "$CONFIG_DIR"
    ok "Cloned $REPO into $(tilde "$CONFIG_DIR")"
  }

  # mise links each dotfile, but never over a real file, so whatever is in the
  # way moves to the backup folder first.
  make_room_for_dotfiles() {
    step "Make room for the dotfiles"
    room_list=$(mktemp)
    room_moved=no
    git -C "$CONFIG_DIR" ls-files -- dotfiles/shared "dotfiles/$MACHINE" >"$room_list"

    # The directories whose whole contents come from this repository. One that
    # holds none of its links yet, such as one chezmoi managed, moves as a
    # whole, so its leftovers (conf.d files, functions) don't load next to the
    # new files. Only these: other directories, such as ~/.config/gh with its
    # token, can hold files this repository doesn't, so they never move whole.
    for room_dir in .config/fish .config/yazi; do
      room_target=$HOME/$room_dir
      if [ -L "$room_target" ] || { [ -e "$room_target" ] && ! holds_our_link "$room_target"; }; then
        back_up "$room_target"
        room_moved=yes
      fi
    done

    # Then single files that are in the way.
    while IFS= read -r room_src; do
      room_target=$HOME/${room_src#dotfiles/*/}
      [ "$(readlink "$room_target" 2>/dev/null || true)" != "$CONFIG_DIR/$room_src" ] || continue
      if [ -e "$room_target" ] || [ -L "$room_target" ]; then
        back_up "$room_target"
        room_moved=yes
      fi
    done <"$room_list"
    rm -f "$room_list"
    [ "$room_moved" = yes ] || already "Nothing is in the way"
  }

  run_bootstrap() {
    step "mise bootstrap"
    doing "Applying conf.d/shared.toml and config.$MACHINE.toml. This takes a while."
    # From home, so no project config joins in. --save-env writes
    # miserc.local.toml, so later runs pick this machine's file without -E.
    # stdin is the terminal, for sudo's password where it asks.
    "$MISE" -C "$HOME" bootstrap -E "$MACHINE" --save-env --yes </dev/tty
    ok "Applied the $MACHINE config"
  }

  sign_in_github() {
    step "GitHub"
    # git pushes and pulls over HTTPS with gh's sign-in, so no machine needs an
    # SSH key for GitHub. These are the lines `gh auth setup-git` writes, but
    # through mise's shim, which keeps working when mise updates gh. Set before
    # the sign-in, they also keep `gh auth login` from asking about them.
    helper="!$GH_SHIM auth git-credential"
    if [ "$(git config --global --get-all credential.https://github.com.helper || true)" = "$(printf '\n%s' "$helper")" ] &&
      [ "$(git config --global --get-all credential.https://gist.github.com.helper || true)" = "$(printf '\n%s' "$helper")" ]; then
      already "git uses gh's sign-in for GitHub"
    else
      for host in github.com gist.github.com; do
        git config --global --replace-all "credential.https://$host.helper" ''
        git config --global --add "credential.https://$host.helper" "$helper"
      done
      ok "git uses gh's sign-in for GitHub"
    fi

    # GH_PATH lets gh recognize the helper above as its own.
    if [ "$MACHINE" = ubuntu-vps ]; then
      # No browser and no desktop keyring over SSH, so gh shows a code to
      # enter on any device and keeps its token in ~/.config/gh/hosts.yml.
      sign_in GitHub signed_in_github \
        "Sign in to GitHub: press Enter, then open the link on any device and enter the code." \
        env GH_PATH="$GH_SHIM" GH_BROWSER=true gh auth login --hostname github.com \
        --git-protocol https --web --scopes workflow --insecure-storage || true
    else
      sign_in GitHub signed_in_github \
        "Sign in to GitHub: press Enter, sign in in the browser that opens, and enter the code shown here." \
        env GH_PATH="$GH_SHIM" gh auth login --hostname github.com \
        --git-protocol https --web --scopes workflow || true
    fi

    # Commits need a name and an email. Take them from the GitHub account,
    # with its private noreply address, unless git already has them.
    name=$(git config --global user.name || true)
    email=$(git config --global user.email || true)
    if [ -n "$name" ] && [ -n "$email" ]; then
      already "git commits as $name <$email>"
    elif signed_in_github; then
      account=$(tool gh api user --jq '.id, .login, .name // ""')
      gh_id=$(printf '%s\n' "$account" | sed -n 1p)
      gh_login=$(printf '%s\n' "$account" | sed -n 2p)
      gh_name=$(printf '%s\n' "$account" | sed -n 3p)
      [ -n "$name" ] || git config --global user.name "${gh_name:-$gh_login}"
      [ -n "$email" ] || git config --global user.email "$gh_id+$gh_login@users.noreply.github.com"
      ok "git commits as $(git config --global user.name) <$(git config --global user.email)>"
    else
      warn "git has no name or email for commits yet. The next run takes them from GitHub."
    fi
  }

  sign_in_agents() {
    step "Coding agents"
    sign_in "Claude Code" signed_in_claude \
      "Sign in to Claude Code: open the URL below, sign in, and paste the code back here if it asks." \
      claude auth login || true
    if [ "$MACHINE" = ubuntu-vps ]; then
      sign_in Codex signed_in_codex \
        "Sign in to Codex: open the link below and enter the code. Device code sign-in has to be on in ChatGPT's security settings." \
        codex login --device-auth || true
    else
      sign_in Codex signed_in_codex \
        "Sign in to Codex in the browser that opens." \
        codex login || true
    fi
    sign_in Antigravity signed_in_antigravity \
      "Sign in to Antigravity: choose Google OAuth, open the URL, paste the code back, then type /exit." \
      agy || true
    sign_in Pi signed_in_pi \
      "Sign in to Pi: type /login, pick a provider and sign in, then press Ctrl-D to quit." \
      pi || true
  }

  # join_tailnet TAG [FLAG...]: sign in to Tailscale with Tailscale SSH and
  # TAG. The flags go to `tailscale up`.
  join_tailnet() {
    join_tag=$1
    shift
    if tailscale_tagged "$join_tag"; then
      already "Signed in to Tailscale as $join_tag"
      join_line=already
    else
      ask "Sign in to Tailscale: open the URL below, then approve this machine. It joins your tailnet as $join_tag."
      # Signing in again also tags a machine that was signed in without the tag.
      join_log=$(mktemp)
      join_rc=0
      keep_stderr "$join_log" as_root tailscale up --ssh --advertise-tags="$join_tag" "$@" || join_rc=$?
      # Tailscale refuses the tag until the tailnet policy defines it.
      join_refused=no
      if [ "$join_rc" -ne 0 ]; then
        grep -q -i 'tag' "$join_log" && join_refused=yes
      elif ! tailscale_tagged "$join_tag"; then
        join_refused=yes
      fi
      rm -f "$join_log"
      [ "$join_refused" = no ] || die "Tailscale refused $join_tag, so the tailnet policy doesn't define it yet. Add $join_tag to tagOwners on the Access controls page of the Tailscale admin console, then run this again.$STILL_ON"
      [ "$join_rc" -eq 0 ] || die "Tailscale didn't sign in. Check the message above, then run this again.$STILL_ON"
      ok "Signed in to Tailscale as $join_tag"
      join_line=ok
    fi
    # Also keeps Tailscale SSH on when the machine was already signed in.
    as_root tailscale set --ssh
    tailscale status >/dev/null 2>&1 || die "Tailscale is not connected. Check 'tailscale status', then run this again."
    "$join_line" "Tailscale SSH is on"
    TAILSCALE_NAME=$(tailscale status --json --peers=false | sed -n 's/^ *"DNSName": "\([^."]*\).*/\1/p' | head -n 1)
  }

  finish() {
    secs=$(($(date +%s) - START))
    heading "$GREEN" "Done in $((secs / 60))m $((secs % 60))s"
    printf '\n'
    cat
    if [ -n "$BACKUP" ]; then
      printf '\n   What was in the way is in %s.\n' "$(tilde "$BACKUP")"
    fi
    if [ -n "$SKIPPED" ]; then
      printf '\n'
      warn "Not signed in yet: $SKIPPED. Run the same command again to sign in."
    fi
    printf '\n'
  }

  # mac-mini ------------------------------------------------------------------

  mac_mini() {
    STEPS=8
    step "Check this machine"
    [ "$(uname -s)/$(uname -m)" = Darwin/arm64 ] || die "mac-mini is macOS on Apple Silicon, and this is $(uname -sm)."
    not_root
    need_terminal
    ok "macOS $(sw_vers -productVersion) on Apple Silicon, with a terminal for the prompts"

    step "Homebrew"
    if [ -x /opt/homebrew/bin/brew ]; then
      already "Homebrew is installed"
    else
      ask "Installing Homebrew with its official installer. It asks for your password, then for Return."
      brew_installer=$(mktemp)
      curl -fsSL -o "$brew_installer" https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh ||
        die "Couldn't download Homebrew's installer."
      /bin/bash "$brew_installer" </dev/tty
      rm -f "$brew_installer"
      [ -x /opt/homebrew/bin/brew ] || die "Homebrew's installer didn't install brew."
      ok "Installed Homebrew"
    fi
    # Homebrew's git and fish for the rest of this run.
    PATH=/opt/homebrew/bin:/opt/homebrew/sbin:$PATH
    export PATH

    install_mise
    clone_config
    make_room_for_dotfiles
    run_bootstrap
    sign_in_github
    sign_in_agents

    finish <<EOF
   Open a new terminal window, and fish is your shell. Sign in to Tailscale
   from its icon in the menu bar if you haven't.
EOF
  }

  # omarchy-vm ----------------------------------------------------------------

  omarchy_vm() {
    STEPS=10
    STILL_ON=''
    step "Check this machine"
    if [ "$(uname -s)" != Linux ] || [ ! -d /usr/share/omarchy ] || ! command -v omarchy-update >/dev/null; then
      die "omarchy-vm is Omarchy, and this doesn't look like it."
    fi
    not_root
    need_terminal
    ok "Omarchy, with a terminal for the prompts"

    step "Passwordless sudo"
    if omarchy-sudo-passwordless --active; then
      already "sudo needs no password"
    else
      ask "Turning on passwordless sudo with Omarchy's own command: confirm, then enter your password. Omarchy's top bar shows a red icon while it's on, and clicking it turns it off."
      omarchy-sudo-passwordless permanent </dev/tty || true
      if omarchy-sudo-passwordless --active; then
        ok "sudo needs no password"
      else
        warn "Passwordless sudo is still off, so sudo asks for your password during this run. The next run offers it again."
      fi
    fi

    step "mise"
    # Omarchy ships mise as a pacman package, and omarchy-update keeps it current.
    MISE=$(command -v mise || true)
    [ -n "$MISE" ] || die "mise is missing. Install it with 'sudo pacman -S mise', then run this again."
    mise_version=$("$MISE" --version | awk '{print $1}')
    version_ge "$mise_version" "$MISE_MIN" ||
      die "Omarchy's mise is $mise_version, older than $MISE_MIN. Update with 'omarchy-update', then run this again."
    already "mise $mise_version is installed"
    use_mise

    clone_config
    make_room_for_dotfiles
    run_bootstrap

    step "Omarchy's theme"
    if [ "$(cat "$HOME/.local/state/omarchy/current/theme.name" 2>/dev/null || true)" = catppuccin ]; then
      already "The theme is Catppuccin"
    else
      doing "Switching to Omarchy's Catppuccin theme, which uses Mocha's colors"
      if indented omarchy-theme-set catppuccin; then
        ok "The theme is Catppuccin"
      else
        warn "Couldn't switch the theme. Run 'omarchy-theme-set catppuccin' in Omarchy's terminal."
      fi
    fi

    step "Tailscale"
    join_tailnet tag:vm

    sign_in_github
    sign_in_agents

    finish <<EOF
   Open a new terminal, and fish is your shell. From the Mac, connect over
   Tailscale SSH: ${BOLD}ssh $(id -un)@${TAILSCALE_NAME:-$(hostname)}$RESET
EOF
  }

  # ubuntu-vps, as root: before the switch to Tailscale SSH ---------------------

  vps_root() {
    STEPS=4
    STILL_ON=' Nothing else has changed: OpenSSH is still on.'
    step "Check this machine"
    check_ubuntu
    need_terminal
    ok "Root on $RELEASE, with a terminal for the prompts"

    step "Hostname"
    if [ "$(hostnamectl --static hostname)" = "$VPS_NAME" ]; then
      already "The hostname is $VPS_NAME"
    else
      hostnamectl set-hostname "$VPS_NAME"
      ok "Set the hostname to $VPS_NAME"
    fi
    # Otherwise cloud-init sets the provider's hostname again at the next boot.
    cfg=/etc/cloud/cloud.cfg.d/99-preserve-hostname.cfg
    if [ ! -d /etc/cloud/cloud.cfg.d ]; then
      :
    elif [ -e "$cfg" ]; then
      already "cloud-init keeps the hostname"
    else
      printf '%s\n' "# Written by install.sh: keep the hostname $VPS_NAME." "preserve_hostname: true" >"$cfg"
      ok "Told cloud-init to keep the hostname"
    fi

    step "The dev account"
    if id dev >/dev/null 2>&1; then
      already "dev exists"
    else
      useradd --create-home --shell /bin/bash dev
      ok "Created dev"
    fi
    # On Ubuntu 26.04 the sudo command comes from the sudo-rs package, not the
    # sudo package, so check for the command.
    if ! command -v sudo >/dev/null; then
      doing "Installing sudo-rs"
      indented apt-get update -q
      indented env DEBIAN_FRONTEND=noninteractive apt-get install -y -q sudo-rs
      ok "Installed sudo-rs"
    fi
    sudo_rule="dev ALL=(ALL:ALL) NOPASSWD: ALL"
    if [ "$(cat /etc/sudoers.d/dev 2>/dev/null)" = "$sudo_rule" ]; then
      already "dev has passwordless sudo"
    else
      sudo_tmp=$(mktemp)
      printf '%s\n' "$sudo_rule" >"$sudo_tmp"
      visudo -c -f "$sudo_tmp" >/dev/null || die "visudo rejected the sudoers rule for dev."
      install -m 0440 "$sudo_tmp" /etc/sudoers.d/dev
      rm -f "$sudo_tmp"
      ok "Gave dev passwordless sudo"
    fi
    if [ "$(passwd -S dev | awk '{print $2}')" = P ]; then
      already "dev has a password"
    else
      ask "Choose a password for dev. It logs you in on the provider's web console if Tailscale ever locks you out."
      until passwd dev </dev/tty; do warn "That didn't work. Try again."; done
      ok "Set dev's password"
    fi

    step "Tailscale"
    if command -v tailscale >/dev/null; then
      already "Tailscale is installed"
    else
      doing "Installing Tailscale with its official installer"
      ts_installer=$(mktemp)
      curl -fsSL -o "$ts_installer" https://tailscale.com/install.sh || die "Couldn't download Tailscale's installer."
      indented sh "$ts_installer"
      rm -f "$ts_installer"
      command -v tailscale >/dev/null || die "Tailscale's installer didn't install tailscale."
      ok "Installed Tailscale"
    fi
    # --qr, for signing in from a phone.
    join_tailnet tag:hub --hostname="$VPS_NAME" --qr
    tailscale set --auto-update
    "$join_line" "Tailscale updates itself"
    # Tailscale adds a suffix when an older machine in the tailnet has the name.
    if [ -n "$TAILSCALE_NAME" ] && [ "$TAILSCALE_NAME" != "$VPS_NAME" ]; then
      warn "Tailscale named this machine '$TAILSCALE_NAME' because another machine in your tailnet is already called '$VPS_NAME'. Remove that one in the Tailscale admin console and rename this one to '$VPS_NAME'. Until then, connect to '$TAILSCALE_NAME'."
    fi

    finish <<EOF
   Next, connect as dev over Tailscale SSH and run the same command there:

     ${BOLD}ssh dev@${TAILSCALE_NAME:-$VPS_NAME}$RESET
     ${BOLD}$ONE_LINER ubuntu-vps$RESET

   That run turns OpenSSH off, so it only goes ahead over Tailscale SSH:
   getting in proves that Tailscale SSH works. If ssh doesn't get in, check
   that the tailnet policy lets you Tailscale SSH into tag:hub as dev, then
   try again. Until then, OpenSSH and this session stay as they are.
EOF
  }

  # ubuntu-vps, as dev: after the switch ----------------------------------------

  # OpenSSH still accepts connections.
  openssh_on() {
    systemctl is-active --quiet ssh.socket 2>/dev/null || systemctl is-active --quiet ssh.service 2>/dev/null
  }

  # This session is Tailscale SSH: it sets SSH_CONNECTION as OpenSSH does,
  # with this machine's Tailscale address as the third field.
  in_tailscale_ssh() {
    server=$(printf '%s\n' "${SSH_CONNECTION:-}" | awk '{print $3}')
    [ -n "$server" ] && tailscale ip 2>/dev/null | grep -qxF "$server"
  }

  vps_dev() {
    STEPS=8
    step "Check this machine"
    check_ubuntu
    [ "$(id -un)" = dev ] || die "Run this as dev, which the first run, as root, creates."
    need_terminal
    if openssh_on && ! in_tailscale_ssh; then
      die "Connect with 'ssh dev@$VPS_NAME', over Tailscale SSH, and run this again. This run turns OpenSSH off, so it goes ahead only in a session that proves Tailscale SSH lets you in."
    fi
    ok "dev on $RELEASE, over Tailscale SSH, with a terminal for the prompts"

    install_mise
    clone_config
    make_room_for_dotfiles
    run_bootstrap # turns OpenSSH off
    sign_in_github
    sign_in_agents

    step "Root's SSH key"
    if sudo test -e /root/.ssh/authorized_keys; then
      sudo rm -f /root/.ssh/authorized_keys
      ok "Deleted /root/.ssh/authorized_keys"
    else
      already "Root has no SSH key"
    fi

    finish <<EOF
   This machine is $BOLD$VPS_NAME$RESET. Connect over Tailscale SSH:

     ${BOLD}ssh dev@$VPS_NAME$RESET

   OpenSSH is off and root's SSH key is gone. Your login shell is fish from
   the next login. If Tailscale ever locks you out, log in as dev on the
   provider's web console.
EOF
  }

  # Run -----------------------------------------------------------------------

  pick_machine "$@"
  trap on_exit EXIT
  trap 'exit 130' INT
  trap 'exit 143' TERM
  START=$(date +%s)
  printf '\n%s%s%s %s· github.com/%s%s\n' "$BOLD" "$MACHINE" "$RESET" "$DIM" "$REPO" "$RESET"

  case $MACHINE in
  mac-mini) mac_mini ;;
  omarchy-vm) omarchy_vm ;;
  ubuntu-vps)
    if [ "$(id -u)" -eq 0 ]; then
      vps_root
    else
      vps_dev
    fi
    ;;
  esac
}

setup "$@"
