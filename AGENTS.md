# AGENTS.md

This repository is the global mise config of three machines: `mac-mini`,
`omarchy-vm` and `ubuntu-vps`. On each one it is a live Git checkout at
`~/.config/mise`, which `mise bootstrap --adopt` made, and the dotfiles in `~`
are symlinks into `dotfiles/shared/`, so an edit here is an edit on the
machine. README.md is the runbook: what each machine gets, and the steps mise
can't take.

## Where a change goes

- Every machine: `conf.d/shared.toml` and `dotfiles/shared/`.
- One machine: `config.<machine>.toml`. Dotfiles are the same on every
  machine; a file that only one machine needs is a `[dotfiles]` entry in its
  config.
- Packages are mise syntax: `brew:`, `brew-cask:`, `apt:` and `pacman:` entries
  in `[bootstrap.packages]`, and tools in `[tools]`, with `os = [...]` for a
  tool that only some platforms can install. A system package manager holds
  only what mise can't, and gh: git runs gh from the path in its config, which
  has to survive upgrades, and mise's shim fails in any repository with an
  untrusted `mise.toml`.
- `config.toml` and `*.local.toml` belong to one machine and stay out of Git.

## Rules

- **Declarative first.** What mise can declare goes in the configs. What it
  can't, such as the sign-ins, git's name and email, and the VPS's steps as
  root, goes in README.md as steps to follow, not in a script.
- **Everything runs again.** Hooks run on every `mise bootstrap`, and the
  update tasks on every `mise run update`, so each one is safe to repeat.
- **Only committed files deploy** (`manifest = "git"`): `git add` a new dotfile
  before `mise bootstrap` links it.
- **On `omarchy-vm`, the whole system upgrades together** through
  `omarchy-update`. `mise bootstrap --update`, `mise bootstrap --upgrade` and
  `mise bootstrap packages upgrade` refresh pacman's database and upgrade a few
  packages: a partial upgrade, which Arch doesn't support. Its update task
  never uses them.
- **On `ubuntu-vps`, OpenSSH goes only from a Tailscale SSH session.** The
  `pre-packages` hook in `config.ubuntu-vps.toml` is the lockout guard: while
  OpenSSH is on, it stops the run unless `SSH_CONNECTION`'s server address is
  one of `tailscale ip`'s. Keep it, and keep it ahead of everything the run
  changes.
- **Nothing private.** No secrets, tokens, email addresses, IP addresses or
  tailnet names; nothing personal beyond the machine names and the GitHub URL.
  Paths use `$HOME` or `~`.

## Check a change

- `fish --no-execute` on each fish file.
- Dry-run a machine's config with throwaway mise directories and home, so
  nothing on the real machine changes:

  ```sh
  t=$(mktemp -d) && mkdir -p "$t/home" &&
    env HOME="$t/home" MISE_CONFIG_DIR="$PWD" MISE_STATE_DIR="$t/state" \
      MISE_DATA_DIR="$t/data" MISE_CACHE_DIR="$t/cache" \
      mise -C "$t" bootstrap -E mac-mini --dry-run
  ```

  Stage new files first: the dry run sees only files in Git's index. It prints
  the hooks instead of running them. On macOS the Linux configs skip their
  Linux-only parts, so this checks their syntax and dotfiles, not their
  packages.
- Never run `mise bootstrap` for real to try a change: the VPS's config masks
  OpenSSH and closes the firewall to everything but Tailscale.
- CI runs one lint job: fish's syntax check, actionlint, gitleaks, and the
  configs against mise's latest schema.
