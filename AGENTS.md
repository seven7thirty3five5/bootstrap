# AGENTS.md

This repository is the global mise config of three machines: `mac-mini`,
`omarchy-vm` and `ubuntu-vps`. On each one it is a live Git checkout at
`~/.config/mise`, and the dotfiles in `~` are symlinks into `dotfiles/`, so an
edit here is an edit on the machine. README.md covers what each machine gets.

## Where a change goes

- Every machine: `conf.d/shared.toml` and `dotfiles/shared/`.
- One machine: `config.<machine>.toml` and `dotfiles/<machine>/`. A machine's
  dotfiles only add files: mise refuses two groups that write the same target.
  For a per-machine fish setting, add a file only that machine has, such as
  `conf.d/<machine>.fish`.
- Packages are mise syntax: `brew:`, `brew-cask:`, `apt:` and `pacman:` entries
  in `[bootstrap.packages]`, and tools in `[tools]`, with `os = [...]` for a
  tool that only some platforms can install. A system package manager holds
  only what mise can't.
- `config.toml` and `*.local.toml` belong to one machine and stay out of Git.

## Rules

- **Idempotent everywhere.** Each install.sh step checks first and reports
  `already` when there is nothing to do. Hooks run on every `mise bootstrap`,
  including each `update`, so each guards itself.
- **Prompts live in install.sh.** Sign-ins and anything else that waits for
  input go there, so `mise bootstrap --yes` runs unattended.
- **install.sh is POSIX sh** that dash runs, all inside `setup`, which the last
  line calls, so a cut-off download runs nothing. Under `curl | sh` stdin is the
  script, so interactive commands read `/dev/tty`.
- **Only committed files deploy** (`manifest = "git"`): `git add` a new dotfile
  before `mise bootstrap` links it.
- **On `omarchy-vm`, the whole system upgrades together** through
  `omarchy-update`. `mise bootstrap --update` and `mise bootstrap packages
  upgrade` refresh pacman's database and upgrade a few packages: a partial
  upgrade, which Arch doesn't support.
- **On `ubuntu-vps`, OpenSSH goes only from a Tailscale SSH session.** The
  second install.sh run checks `SSH_CONNECTION` against `tailscale ip` while
  OpenSSH is up; that check is the lockout guard, so keep it in front of the
  bootstrap.
- **Nothing private.** No secrets, tokens, email addresses, IP addresses or
  tailnet names; nothing personal beyond the machine names and the GitHub URL.
  Paths use `$HOME`, and git's identity comes from the GitHub account at run
  time.

## Check a change

- `shellcheck -s dash install.sh`, and `fish --no-execute` on each fish file.
- Dry-run a machine's config with throwaway mise directories and home, so
  nothing on the real machine changes:

  ```sh
  t=$(mktemp -d) && mkdir -p "$t/home" &&
    env HOME="$t/home" MISE_CONFIG_DIR="$PWD" MISE_STATE_DIR="$t/state" \
      MISE_DATA_DIR="$t/data" MISE_CACHE_DIR="$t/cache" \
      mise -C "$t" bootstrap -E mac-mini --dry-run
  ```

  Stage new files first: the dry run sees only files in Git's index. On macOS
  the Linux configs skip their Linux-only parts, so this checks their syntax
  and dotfiles, not their packages.
- CI runs one lint job: shellcheck, fish's syntax check, actionlint, gitleaks,
  and the configs against mise's latest schema.
