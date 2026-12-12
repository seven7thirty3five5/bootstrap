# bootstrap

Setup and dotfiles for my three machines. This repository is their global mise
config: on each machine it is a Git checkout at `~/.config/mise`, and
`mise bootstrap` applies it.

| Machine      | What it is                                                | Its guide                                    |
| ------------ | --------------------------------------------------------- | -------------------------------------------- |
| `mac-mini`   | The Mac mini, macOS on Apple Silicon                      | [docs/mac-mini.md](docs/mac-mini.md)         |
| `omarchy-vm` | Omarchy (Arch Linux) in Try Omarchy, a VM on the Mac mini | [docs/omarchy-vm.md](docs/omarchy-vm.md)     |
| `ubuntu-vps` | `kurtis-ubuntu-vps`, a headless Ubuntu 26.04 dev box      | [docs/ubuntu-vps.md](docs/ubuntu-vps.md)     |

Set them up in that order: the VM runs on the Mac, and you log in to the VPS
from the Mac. Each guide covers setting its machine up, keeping it up to date,
changing it and rebuilding it.

## How it works

On each machine, mise's part of the setup is one command:

```sh
mise bootstrap --adopt seven7thirty3five5/bootstrap -E <machine> --save-env --force-dotfiles --yes
```

It clones this repository to `~/.config/mise`, and applies
[`conf.d/shared.toml`](conf.d/shared.toml), which every machine shares, and the
machine's `config.<machine>.toml`. `--yes` applies it without asking.
`--save-env` remembers the machine, so from then on
`mise bootstrap --force-dotfiles` applies the config again. This repository
is the dotfiles' source of truth, so every run, `update`'s included, has
`--force-dotfiles`, which replaces any file already where a dotfile goes.

The checkout stays live, and the dotfiles in `~` are links into
[`dotfiles/shared/`](dotfiles/shared), so an edit to one is an edit to this
repository. Claude Code, Codex and fresh also write their own settings files,
so for those mise merges in only the keys of the file at the same path under
[`dotfiles/`](dotfiles), and leaves the rest to the app. `main` takes pull
requests only, and a merged change reaches each machine at its next `update`.

## What every machine gets

- **fish** as the login shell, with Catppuccin Mocha, starship, fzf, atuin and
  zoxide. [`conf.d/shared.toml`](conf.d/shared.toml) notes beside each tool
  the keys and commands that aren't obvious, such as atuin's ctrl-t.
- **A few changed defaults** for fish, starship, atuin, Ghostty, git, eza,
  fresh, lazygit, worktrunk, hunk, yazi, Claude Code and Codex. The other
  tools run as installed.
- **Tools from mise:** Node LTS, Python, uv, pnpm, bat, btop, duf, dust, eza,
  fd, jq, lazydocker, lazygit, ripgrep, yazi, yq and the
  [fresh](https://github.com/sinelaw/fresh) editor.
- **Coding agents:** Claude Code, Codex, Antigravity (`agy`) and Pi, with
  [worktrunk](https://worktrunk.dev) (`wt`), a Git worktree per task, and
  [hunk](https://hunk.dev), to review their changes. mise updates the agents,
  and Antigravity's own updater is off.
- **One AGENTS.md and one skills folder for every agent:**
  [`~/.agents/AGENTS.md`](dotfiles/shared/.agents/AGENTS.md), which each
  agent's own global file links to, and `~/.agents/skills`, with herdr-core's
  and worktrunk's skills and this repository's
  [`bootstrap`](skills/bootstrap/SKILL.md), which has an agent change it for
  you. `rex skill setup` adds Rex's skill there, and a hook that tells Claude
  Code and Codex which Rex session they're in.
- **gh, with its gh-dash and gh-stack extensions**, and Pi's
  [pi-web-access](https://github.com/nicobailon/pi-web-access), which lets it
  search the web.
- **git signed in to GitHub through gh**, over HTTPS, with no SSH key:
  `gh auth login` sets it up.

Each machine's package manager, Homebrew, pacman or apt, holds what doesn't
suit mise, such as fish, git and gh: git runs gh to sign in, by a path that
has to stay put when gh upgrades. Apps it lacks or keeps old come from their
makers' install scripts or apt repositories.

## Where updates come from

`update`, in fish, runs each of these but the Mac's apps that update
themselves.

|                            | `mac-mini`                | `omarchy-vm`                            | `ubuntu-vps`                     |
| -------------------------- | ------------------------- | --------------------------------------- | -------------------------------- |
| mise, its tools and skills | mise                      | `omarchy-update`, then mise             | mise                             |
| System packages            | Homebrew                  | `omarchy-update`                        | apt, and security updates daily  |
| gh                         | Homebrew                  | `omarchy-update`                        | apt, from GitHub's repository    |
| gh's extensions            | `gh extension upgrade`    | `gh extension upgrade`                  | `gh extension upgrade`           |
| Pi's packages              | `pi update --extensions`  | `pi update --extensions`                | `pi update --extensions`         |
| Tailscale                  | the app itself            | `omarchy-update`                        | apt, from Tailscale's repository |
| Docker                     | the app itself            | `omarchy-update`                        | apt, from Docker's repository    |
| Rex                        | the app itself            | `omarchy-update`, from Rex's repository | apt, from Rex's repository       |
| herdr-core                 | `herdr-core update`       | `herdr-core update`                     | `herdr-core update`              |
| This repository, dotfiles  | `mise bootstrap`          | `git pull`, then `mise bootstrap`       | `mise bootstrap`                 |

## The tailnet policy

The tailnet policy is managed in the Tailscale admin console, not in this
repository.

## Layout

```text
.
├── conf.d/shared.toml       # every machine: tools, skills, dotfiles, git's settings, gh's extensions, Pi's packages, Rex's skill
├── config.mac-mini.toml     # Homebrew packages and apps, power settings, login items, updates
├── config.omarchy-vm.toml   # install scripts, pacman packages, Tailscale, a firewall rule, updates
├── config.ubuntu-vps.toml   # install scripts, apt packages, Tailscale's sign-in, the lockdown, swap, updates
├── dotfiles/shared/         # linked into ~ on every machine: the tools' configs, the agents' AGENTS.md
├── dotfiles/.claude/, …     # keys mise merges into settings files Claude Code, Codex and fresh also write
├── docs/                    # a guide for each machine
├── skills/bootstrap/        # /bootstrap: how a coding agent changes this repository
└── .github/workflows/ci.yml # one lint job
```

Git ignores each machine's own files: `miserc.local.toml`, which names the
machine, `config.toml`, which `mise use -g` writes, and any
`config.local.toml`.

## TODO

- Version the tailnet policy with
  [Tailscale GitOps](https://tailscale.com/docs/gitops).
- Run OpenClaw or Hermes on the VPS.
