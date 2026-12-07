# AGENTS.md

This repository is the global mise config of three machines: `mac-mini`,
`omarchy-vm` and `ubuntu-vps`. On each it is a live Git checkout at
`~/.config/mise`, and the dotfiles in `~` link into `dotfiles/shared/`, so an
edit here is an edit on the machine. README.md is the overview, and
`docs/<machine>.md` is each machine's guide.

## Where a change goes

- Every machine: `conf.d/shared.toml` and `dotfiles/shared/`. One machine:
  `config.<machine>.toml`.
- Dotfiles are the same on every machine, all declared in
  `conf.d/shared.toml`. What only one machine needs goes in the file behind a
  check, as the fish config's Homebrew and Omarchy lines are. A fish function
  needs none, since fish loads it only when it runs.
- Tools go in `[tools]`, with `os = [...]` for one that only some platforms
  can install. The system package manager's lines (`brew:`, `brew-cask:`,
  `apt:` and `pacman:` in `[bootstrap.packages]`) hold only what doesn't suit
  mise.
- An app the system's repositories lack or keep old comes from its maker's
  install script, which the machine's `pre-packages` hook runs only when
  `command -v` doesn't find the app. Don't write a vendor's repository, key or
  fingerprint into a config.
- Software that updates itself, such as herdr-core, installs once from its
  script, and the update task runs its updater. Call commands by name, never
  by path, and herdr-core as `herdr-core`, not `hc`.
- Skills are `[skills]` entries. One of your own goes in `skills/<name>/`,
  with `source = "path:~/.config/mise/skills/<name>"`. A tool's own skills,
  such as worktrunk's, come with it and need no entry. mise links them into
  `~/.agents/skills`, which `~/.claude/skills` links to: leave
  `skills.global_dirs` unset.
- The agents' global instructions are one file, `~/.agents/AGENTS.md`. Each
  agent's own global file is a `[dotfiles]` link to it, with
  `depends = ["shared"]`. A new agent gets a link too, never a copy.
- git signs in through gh, with the helper `conf.d/shared.toml` sets:
  `mise -C ~ exec -- gh auth git-credential`, where `-C ~` keeps mise out of
  the repository git is in. Don't let `gh auth login` or `gh auth setup-git`
  write it: they name one gh version's path.
- gh's extensions and Pi's packages are lines in the `bootstrap` task, since
  it has mise's tools on `PATH` and a hook doesn't.
- A hook runs where its work needs, and its comment says why: install scripts
  in `pre-packages`, the VPS's Tailscale sign-in in `post-packages`, and its
  swap and sysctl limits in `pre-tools`.
- `config.toml` and `*.local.toml` belong to one machine and stay out of Git.
- Keep each machine's guide, and README.md for every machine, in step with
  the configs. A guide numbers its steps in order, with each quirk at its
  step.
- Keep comments and guides short: what the user needs to know, not every
  detail.

## Rules

- **Less configuration.** Lean on each app's own installer and defaults.
  Change a default only when it would do harm, as Docker publishing ports past
  the VPS's firewall would.
- **Declarative first.** What mise can declare goes in the configs, unless an
  app's own installer does it. What it can't, such as the sign-ins, git's name
  and email, and the VPS's dev account, is a step in the guide, not a script.
- **Everything runs again.** Hooks, the `bootstrap` task and the update tasks
  run every time, so each is safe to repeat.
- **Only committed files deploy** (`manifest = "git"`): `git add` a new dotfile
  before `mise bootstrap` links it.
- **`main` takes pull requests only.** Commit on a branch and open one.
- **On `omarchy-vm`, the whole system upgrades together** through
  `omarchy-update`. Never use `mise bootstrap --update`, `--upgrade` or
  `packages upgrade` there: they upgrade only some packages, which Arch
  doesn't support.
- **On `ubuntu-vps`, OpenSSH closes only after Tailscale is signed in.** Keep
  the `post-packages` sign-in hook, ahead of the files, services and firewall.
  `--only`, a part's own `apply`, `--no-hooks`, `MISE_NO_HOOKS=1` and safe
  mode skip it.
- **A blank line above every comment.** Comments go on lines of their own,
  never after code, with an empty line above each, except on a file's first
  line.
- **Nothing private.** No secrets, tokens, email addresses, IP addresses or
  tailnet names; nothing personal beyond the machine names and the GitHub URL.
  Paths use `$HOME` or `~`.

## Check a change

- `fish --no-execute` on each fish file.
- Dry-run a machine's config with throwaway mise directories and home:

  ```sh
  t=$(mktemp -d) && mkdir -p "$t/home" &&
    env HOME="$t/home" MISE_CONFIG_DIR="$PWD" MISE_STATE_DIR="$t/state" \
      MISE_DATA_DIR="$t/data" MISE_CACHE_DIR="$t/cache" \
      mise -C "$t" bootstrap -E mac-mini --dry-run
  ```

  Stage new files first: the dry run sees only Git's index. On macOS, the
  Linux configs skip their Linux-only parts.
- Never run `mise bootstrap` for real to try a change: the VPS's config masks
  OpenSSH and closes the firewall.
- CI runs one lint job: fish's syntax check, actionlint, gitleaks, and the
  configs against mise's latest schema.
