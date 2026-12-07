# Recipes

How each kind of change is written here, with the mise docs to check and what
else to update. The configs are the examples: copy their shape.

- [Tools](#tools)
- [System packages](#system-packages)
- [Apps from their install scripts](#apps-from-their-install-scripts)
- [Mac login items and settings](#mac-login-items-and-settings)
- [Skills](#skills)
- [Dotfiles](#dotfiles)
- [fish](#fish)
- [The agents' global instructions](#the-agents-global-instructions)
- [gh's extensions and Pi's packages](#ghs-extensions-and-pis-packages)
- [Environment variables](#environment-variables)
- [Files, services, users and groups](#files-services-users-and-groups)
- [The firewall](#the-firewall)
- [git's settings](#gits-settings)
- [Hooks](#hooks)
- [Update tasks](#update-tasks)
- [min_version](#min_version)

## Tools

```toml
[tools]
ripgrep = "latest"

# btop has no macOS builds, so the Mac gets it from Homebrew.
btop = { version = "latest", os = ["linux"] }

# The editor (EDITOR), from its GitHub releases.
"github:sinelaw/fresh" = "latest"
```

- Every machine's go in `conf.d/shared.toml`, in the block they belong to:
  runtimes, command-line tools, coding agents, or the agents' helpers. One
  machine's go in its own config, as the Mac's mole does.
- Use the registry's name if it has one (`mise registry <name>`), or else a
  backend, such as `github:<owner>/<repo>`. Always `"latest"`.
- `os = [...]` limits a tool to the platforms that can install it, with a
  comment saying where the others get it.
- A tool that the fish config sets up also needs its
  `command -q <tool>; and ...` line in `config.fish`.
- After removing one, `mise prune` deletes it.
- Update README.md's What every machine gets, or the machine's What it gets.
- Docs: https://mise.jdx.dev/dev-tools/,
  https://mise.jdx.dev/dev-tools/backends/ and
  https://mise.jdx.dev/registry.html

## System packages

```toml
[bootstrap.packages]
"brew:fish" = "latest"
"brew-cask:ghostty" = "latest"
```

- Only what doesn't suit mise: the login shell, git, desktop apps, services
  and build tools. Each config has one `[bootstrap.packages]` table, with its
  system's prefix: `brew:` and `brew-cask:` on the Mac, `pacman:` on the VM,
  and `apt:` on the VPS. Always `"latest"`.
- On the VM, mise doesn't refresh pacman's package lists, so trying a new
  package on the branch takes `omarchy-update` before `mise bootstrap`.
  `update` runs both.
- On the VPS, a PPA is declared by name, as fish's is, in
  `[bootstrap.apt.sources.<name>]`, never with a key written out.
- After removing one, the user uninstalls it: `brew uninstall`,
  `sudo pacman -Rns` or `sudo apt remove`.
- Update the machine's What it gets.
- Docs: https://mise.jdx.dev/bootstrap/packages/, which links each package
  manager's page, such as https://mise.jdx.dev/bootstrap/packages/apt.html

## Apps from their install scripts

For an app that the system's repositories lack or keep old, when its maker
publishes an install script. The script adds the maker's repository, so the
system's updates keep the app current afterwards.

```toml
# Apps Ubuntu lacks or keeps old, from their install scripts, which add their
# apt repositories. They run first, each only if its command is missing.
[bootstrap.hooks.pre-packages]
description = "Install Tailscale, Rex, Docker and herdr-core from their install scripts"
run = '''
if ! command -v rex >/dev/null; then
  installer=$(curl -fsSL https://pkgs.superlogical.com/rex/install.sh)
  sh -c "$installer"
fi
'''
```

- Add a block to the machine's `pre-packages` hook, in the same shape, and
  name the app in its `description`. `command -v` finds the app, so its script
  runs once.
- The script is downloaded whole, then run: the hook runs with errexit but
  not pipefail, so `curl | sh` would run an empty script after a failed
  download, and succeed. A guide, run by hand, uses `curl -fsSL <url> | sh`.
- Don't write the maker's repository, key or fingerprint into a config: the
  script does that.
- An app that updates itself, such as herdr-core, installs once this way, and
  the update task runs its updater, `herdr-core update`.
- On the Mac, an app comes from its cask. With none, it's a guide step until
  there is one, as Rex and Try Omarchy are.
- Update the machine's What it gets, and README.md's Where updates come from.
- Docs: https://mise.jdx.dev/bootstrap.html#how-it-runs

## Mac login items and settings

```toml
[bootstrap.settings.macos.login_items]
apps = [
  "/Applications/Stats.app",
]

[bootstrap.settings.macos.power]
sleep = 0
autorestart = true
```

- A login item's app has to be installed before the run, or the run stops:
  from its cask, or by a guide step before the bootstrap, as Try Omarchy is.
  Leave out apps that start themselves at login, as Logi Options+ does.
- The run asks before changing power settings and login items, and the
  guide's bootstrap step says to answer yes.
- Docs: https://mise.jdx.dev/bootstrap/macos-defaults.html, for login items,
  and https://mise.jdx.dev/bootstrap/macos-host.html, for power

## Skills

```toml
[skills.herdr-core]
source = "github:herdrdev/herdr-core"

[skills.dev-setup]
source = "path:~/.config/mise/skills/dev-setup"
```

- Only in `conf.d/shared.toml`, since every machine gets the same skills, and
  only those the user asks for.
- From a repository: `source = "github:<owner>/<repo>"`. The user's own goes
  in `skills/<name>/`, with `source = "path:~/.config/mise/skills/<name>"`,
  and mise links that folder where it is. The table's key is the skill's name,
  and the folder needs a SKILL.md whose `name` matches it, in lowercase
  letters, digits and hyphens.
- A skill only the user should start, as this one is, gets
  `disable-model-invocation: true` in its frontmatter, for Claude Code and Pi,
  and an `agents/openai.yaml` that sets `allow_implicit_invocation: false`
  under `policy`, for Codex.
- A tool's own skills, such as worktrunk's, come with it and need no entry.
- mise links skills into `~/.agents/skills`, which `~/.claude/skills` links
  to: leave `skills.global_dirs` unset. `skills.prune` drops a removed
  skill's link.
- Update README.md's What every machine gets.
- Docs: https://mise.jdx.dev/dev-tools/packslip-resources.html#declared-skills

## Dotfiles

- A file in `dotfiles/shared/`, at its path under `~`:
  `dotfiles/shared/.config/foo/config.toml` becomes `~/.config/foo/config.toml`.
  `manifest = "git"` links only what Git tracks, so `git add` it before
  trying it with `mise bootstrap`.
- Every machine gets the same dotfiles. What only one machine needs goes in
  the file behind a check, as fish's Homebrew and Omarchy lines are.
- mise won't write over a real file at a link's path: the run stops until the
  user moves the file aside. If the app may have written one already, say so
  in Applying it.
- A link to something outside `dotfiles/shared/` is a `[dotfiles]` entry, such
  as `"~/.claude/skills" = "~/.agents/skills"`.
- After removing one, apply with `mise bootstrap --prune-dotfiles`, as
  `update` does.
- Update README.md's layout if it adds a new kind of file.
- Docs: https://mise.jdx.dev/dotfiles.html and
  https://mise.jdx.dev/dotfiles/reference.html

## fish

- `conf.d/00-env.fish` runs in every fish: PATH and environment variables.
  `config.fish` runs in interactive ones: prompts, key bindings and
  abbreviations.
- A command the user runs by hand goes in `functions/<name>.fish`, which fish
  loads only when it runs, so it needs no check. That's where an imperative
  chore the user repeats goes, as `add-key` does.
- `fish --no-execute <file>` checks a file's syntax, as CI does.

## The agents' global instructions

`~/.agents/AGENTS.md`, from `dotfiles/shared/.agents/AGENTS.md`, is the one
file. Each agent's own global file is a `[dotfiles]` link to it, never a copy:

```toml
"~/.pi/agent/AGENTS.md" = { source = "~/.agents/AGENTS.md", depends = ["shared"] }
```

`depends` has mise link the `shared` group first. A new agent gets a link too,
and its path joins the loop that moves old configs aside, in the Mac's and the
VM's first step.

## gh's extensions and Pi's packages

```toml
[tasks.bootstrap]
run = [
  "[ -d ~/.local/share/gh/extensions/gh-dash ] || gh extension install dlvhdr/gh-dash",
  "[ -d ~/.pi/agent/npm/node_modules/pi-web-access ] || pi install npm:pi-web-access",
]
```

- A line each in `conf.d/shared.toml`'s `bootstrap` task, which a run starts
  near its end with mise's tools on PATH, unlike a hook. The check skips
  what's installed, so the line is safe to repeat.
- The update tasks' `gh extension upgrade --all` and `pi update --extensions`
  already update them.
- Update README.md's What every machine gets.
- Docs: https://mise.jdx.dev/tasks/task-configuration.html

## Environment variables

```toml
# mise updates the agents, so their own updaters are off.
[env]
DISABLE_AUTOUPDATER = "1"
```

- `conf.d/shared.toml`'s `[env]`, which mise sets in every shell it
  activates, or one machine's config. Never a secret: see
  [secrets.md](secrets.md).
- Docs: https://mise.jdx.dev/environments/, and for the agents' updaters,
  https://mise.jdx.dev/dev-tools/self-updating-tools.html

## Files, services, users and groups

The Linux machines' system files and services, as the VPS's config has them:

```toml
# A whole file, and the service it restarts when it changes.
[bootstrap.files."/etc/docker/daemon.json"]
content = """
{
  "ip": "127.0.0.1"
}
"""
notify = ["docker"]

[bootstrap.services.docker]
state = "running"
on_change = "restart"

# A block of a file: mise keeps the block with this id, and leaves the rest.
[bootstrap.files."/etc/fstab"]
id = "swap"
block = "/swapfile none swap sw 0 0\n"

# A file that mustn't exist.
[bootstrap.files."/root/.ssh/authorized_keys"]
state = "absent"
```

- A run writes files and starts services after the packages, and on the VPS
  after the Tailscale sign-in. Work that has to follow a file, before the
  tools install, such as loading sysctl limits, goes in the `pre-tools` hook.
- Users and groups are `[bootstrap.users.<name>]` and
  `[bootstrap.groups.<name>]`, as the VPS's docker group is.
- Keep the VPS's OpenSSH units masked.
- Docs: https://mise.jdx.dev/bootstrap/files.html,
  https://mise.jdx.dev/bootstrap/services.html and
  https://mise.jdx.dev/bootstrap/accounts.html

## The firewall

```toml
[[bootstrap.linux.firewall.rules]]
name = "https"
port = 443
protocol = "tcp"
```

- ufw, on both Linux machines. The tailnet already gets in, through the rule
  for `tailscale0`.
- On the VPS, `exclusive = true`: the config's rules replace all others, so a
  `ufw allow` by hand doesn't last. Open a port to the internet only when the
  user asks, and say in the pull request that it's public.
- On the VM, the config adds to Omarchy's own rules.
- Docs: https://mise.jdx.dev/bootstrap/firewall.html

## git's settings

```toml
[bootstrap.settings.git.credential."https://github.com"]
helper = ["", "!mise -C ~ exec -- gh auth git-credential"]
```

- git's global settings go in `[bootstrap.settings.git]`.
- git signs in through gh with the helper above. Running gh through mise keeps
  it working after gh upgrades, and `-C ~` keeps mise out of the repository
  git is in. Don't let `gh auth login` or `gh auth setup-git` write it: they
  name one gh version's path.
- git's name and email are a guide step, from the user's GitHub account,
  since they're personal.
- Docs: https://mise.jdx.dev/bootstrap/git-config.html

## Hooks

The last resort: work that has to happen at a set point in a run, and that
nothing in the config declares. Hooks run at three points today:

- **`pre-packages`:** apps from their install scripts, ahead of the packages,
  services and groups that need them.
- **`post-packages`**, on the VPS: the Tailscale sign-in, after the packages
  and before the files, services and firewall shut OpenSSH out.
- **`pre-tools`**, on the VPS: turning on swap and loading the inotify
  limits, after the files step writes them and before the tools install.

A new one, or a new block in one, keeps to the same rules:

- A few lines of plain sh, each guarded so that running it again does no harm,
  under a `description` that says what it does.
- A comment above it saying why it runs at that point.
- Add to the machine's hook for that point, if it has one, rather than adding
  another.
- A hook doesn't have mise's tools on PATH: work that needs them goes in the
  `bootstrap` task.
- If it's long, it isn't a hook. A one-time step goes in the guide, and a
  chore the user repeats becomes a fish function.

Docs: https://mise.jdx.dev/bootstrap.html#how-it-runs

## Update tasks

Each machine's `[tasks.update]`, which `update` runs in fish. A step that
fails stops it, and every step runs again next time, so each must be safe to
repeat.

```toml
[tasks.update]
description = "Update Homebrew, mise, this repository and everything they install"
run = [

  # Not --greedy: apps that update themselves are left to it.
  "brew update",
  "brew upgrade --no-ask",

  # mise, this repository, then everything it declares.
  "mise bootstrap --self-update --update --upgrade --prune-dotfiles --yes",

  "gh extension upgrade --all",
]
```

- Order: the system's packages, then mise and this repository, then what mise
  installed, such as gh's extensions and Pi's packages, then apps' own
  updaters, such as `herdr-core update`.
- A blank line between different programs' commands, and none between one
  program's. A comment goes above a step only when it needs one.
- The VM runs `omarchy-update` first, then pulls this repository with git and
  runs `mise upgrade` and `mise bootstrap`, never with `--update` or
  `--upgrade`.
- Update the guide's Keep it up to date, and README.md's Where updates come
  from.
- Docs: https://mise.jdx.dev/tasks/ and https://mise.jdx.dev/cli/bootstrap.html

## min_version

```toml
min_version = { hard = "2026.11.16", soft = "2026.12.4" }
```

A mise older than `hard` stops, and one older than `soft` warns and skips what
it doesn't know. If a change needs a newer mise, find the release that added
what it uses, at https://github.com/jdx/mise/releases, and raise `soft` to it.
Raise `hard` only when an older mise would do harm, and check the VM's mise
first: Omarchy's lags behind.
