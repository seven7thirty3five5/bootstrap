# AGENTS.md

This repository is the global mise config of three machines: `mac-mini`,
`omarchy-vm` and `ubuntu-vps`. On each one it is a live Git checkout at
`~/.config/mise`, which `mise bootstrap --adopt` made, and the dotfiles in `~`
are symlinks into `dotfiles/shared/`, so an edit here is an edit on the
machine. README.md is the overview, and `docs/<machine>.md` is each machine's
guide: what it gets, the steps mise can't take, and how to keep it up to date
and change it.

## Where a change goes

- Every machine: `conf.d/shared.toml` and `dotfiles/shared/`.
- One machine: `config.<machine>.toml`. Dotfiles are the exception: every
  machine gets the same ones, all declared in `conf.d/shared.toml`, and a
  machine's config never adds or leaves out one. What only one machine needs
  goes in the file behind a check, as the fish config's lines for Homebrew
  and Omarchy are. A fish function only one machine uses, such as the Mac's
  add-key, needs no check: fish loads a function only when you run it.
- Packages are mise syntax: `brew:`, `brew-cask:`, `apt:` and `pacman:` entries
  in `[bootstrap.packages]`, and tools in `[tools]`, with `os = [...]` for a
  tool that only some platforms can install. A system package manager holds
  only what doesn't suit mise, such as fish, git and the Mac's apps.
- The coding agents' skills are `[skills]` entries, like tools: in
  `conf.d/shared.toml` for every machine, or a machine's config for one. One
  from GitHub names its repository. One of your own goes in `skills/<name>/`,
  beside its `SKILL.md`, with `source = "path:~/.config/mise/skills/<name>"`.
  mise links them into one folder, `~/.agents/skills`, its default, and
  `~/.claude/skills` is a `[dotfiles]` link to it, so every agent reads the
  same skills: leave `skills.global_dirs` unset. A skill a tool ships, as
  worktrunk's two, comes with the tool: it needs no entry, and mise has no
  setting that leaves it out. One its maker installs only with its own
  command is a step in each guide.
- The coding agents' global instructions are one file, `~/.agents/AGENTS.md`,
  a dotfile in `dotfiles/shared/.agents/`. No agent reads that path, so the
  global file each one does read, such as Claude Code's `~/.claude/CLAUDE.md`,
  is a `[dotfiles]` link to it in `conf.d/shared.toml`, with
  `depends = ["shared"]` so that mise links the dotfiles first. An agent added
  later gets a link too, never a copy.
- An app that the system's repositories lack, or hold back at an old
  version, such as Rex and herdr-core on Linux, and Tailscale and Docker on
  the VPS, comes from its vendor's install script, which sets up the app's
  own repository where it has one. Where the system's repositories keep an
  app current, as Arch's do Tailscale, it's a package line instead. The
  machine's `pre-packages` hook, the run's first, runs each script only when
  `command -v` doesn't find the app's command, so every later step can count
  on the app. Don't write such a vendor's repository, key or fingerprint
  into a config.
- gh is a `[tools]` entry, and git signs in to GitHub through it: the
  credential helper that `conf.d/shared.toml` sets runs gh through mise
  (`mise -C ~ exec -- gh auth git-credential`), so every upgrade keeps it
  working. `-C ~` keeps mise from reading the mise.toml of the repository
  git is in, which it refuses until you trust it. Don't let `gh auth login`
  or `gh auth setup-git` write the helper: they name the path of gh's
  current version.
- gh's extensions and Pi's packages are lines in the `bootstrap` task in
  `conf.d/shared.toml`, which mise runs at the end of every `mise bootstrap`,
  and which adds the ones that are missing. Each update task updates them
  all, with `gh extension upgrade --all` and `pi update --extensions`. A hook
  can't add them: it gets only the `PATH` mise started with, which on a first
  run has none of gh, Pi and the npm Pi installs them with.
- Software that replaces itself in place, such as herdr-core, installs once
  from its install script, and the machine's update task runs its own
  updater, `herdr-core update`. Call a command by its name, never its path,
  and herdr-core by `herdr-core`: its installer adds `hc` only where no
  other hc is.
- A hook runs at the point in the run that its work needs, and its comment
  says why: the install scripts in `pre-packages`, so that every later step
  can count on the apps; the VPS's Tailscale sign-in in `post-packages`,
  after Tailscale's install and before OpenSSH closes; its swap and sysctl
  limits in `pre-tools`, after the files step writes their files and before
  the tools, the run's biggest installs. Work that needs mise's tools on
  `PATH` is the `bootstrap` task, not a hook.
- `config.toml` and `*.local.toml` belong to one machine and stay out of Git.
- Keep the guides in step with the configs. A change someone has to know
  about, such as a new step, package or update step, also goes in the guide
  of each machine it touches, and in README.md when it touches every machine.
  A guide numbers its steps in the order to follow them, and a quirk goes in
  the step it affects.

## Rules

- **Less configuration.** Lean on each app's own installer and defaults, and
  keep the configs to what a machine needs. Change a default only when it
  would do harm, as Docker publishing ports past the VPS's firewall would.
- **Declarative first.** What mise can declare goes in the configs, unless an
  app's own installer does it. What it can't, such as the sign-ins, git's
  name and email, and creating the VPS's dev account, goes in the machine's
  guide as steps to follow, not in a script.
- **Everything runs again.** Hooks and the `bootstrap` task run on every
  `mise bootstrap`, and the update tasks on every `mise run update`, so each
  one is safe to repeat.
- **Only committed files deploy** (`manifest = "git"`): `git add` a new dotfile
  before `mise bootstrap` links it.
- **`main` takes pull requests only.** Its ruleset refuses direct pushes, so
  commit on a branch and open a pull request, as each guide's Change it
  shows. On a machine, the branch is the live checkout: its config and
  dotfiles apply as you change them.
- **On `omarchy-vm`, the whole system upgrades together** through
  `omarchy-update`. `mise bootstrap --update`, `mise bootstrap --upgrade` and
  `mise bootstrap packages upgrade` refresh pacman's database and upgrade a few
  packages: a partial upgrade, which Arch doesn't support. Its update task
  never uses them.
- **On `ubuntu-vps`, OpenSSH closes only after Tailscale is signed in.** The
  `post-packages` hook in `config.ubuntu-vps.toml` signs in to Tailscale, with
  Tailscale SSH on, before the files, services and firewall apply, and a
  failed sign-in stops the run before anything closes. Keep it, and keep it
  ahead of them. It runs only in a whole run with hooks on: `--only`, a
  part's own `apply`, `--no-hooks`, `MISE_NO_HOOKS=1` and safe mode skip it.
- **A blank line above every comment.** Comments go on lines of their own,
  never after code, and each comment, or block of comment lines, has an empty
  line above it, except on a file's first line.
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
  the hooks and the `bootstrap` task instead of running them. On macOS the
  Linux configs skip their Linux-only parts, so this checks their syntax and
  dotfiles, not their packages.
- Never run `mise bootstrap` for real to try a change: the VPS's config masks
  OpenSSH and closes the firewall to everything but Tailscale.
- CI runs one lint job: fish's syntax check, actionlint, gitleaks, and the
  configs against mise's latest schema.
