# bootstrap

Setup and dotfiles for my three machines. This repository is their global mise
config: on each machine it is a Git checkout at `~/.config/mise`, and
`mise bootstrap` applies it.

Each machine has its own guide, from the first setup to keeping it running:

| Machine      | What it is                                                | Its guide                                    |
| ------------ | --------------------------------------------------------- | -------------------------------------------- |
| `mac-mini`   | The Mac mini, macOS on Apple Silicon                      | [docs/mac-mini.md](docs/mac-mini.md)         |
| `omarchy-vm` | Omarchy (Arch Linux) in Try Omarchy, a VM on the Mac mini | [docs/omarchy-vm.md](docs/omarchy-vm.md)     |
| `ubuntu-vps` | `kurtis-ubuntu-vps`, a headless Ubuntu 26.04 dev box      | [docs/ubuntu-vps.md](docs/ubuntu-vps.md)     |

Each guide covers:

- **What it gets:** its packages, tools, services and firewall.
- **Set it up** and **Sign in:** the steps before and after the one mise
  command, for what mise can't declare, such as the sign-ins.
- **Keep it up to date:** what `mise run update` does there, and what updates
  outside it.
- **Change it:** adding and removing tools, packages and dotfiles, and keeping
  this repository in step with GitHub.
- **Check on it**, and **rebuild or retire it**. The VPS's guide also covers
  connecting to it and recovering it.

## How it works

On each machine, the setup is one command:

```sh
mise bootstrap --adopt seven7thirty3five5/bootstrap -E <machine> --save-env
```

It clones this repository to `~/.config/mise`, where it is mise's global
config, and applies [`conf.d/shared.toml`](conf.d/shared.toml), which every
machine shares, and the machine's `config.<machine>.toml`. `--save-env` writes
the machine's name to `miserc.local.toml`, so from then on `mise bootstrap`
alone applies the config again, changing only what differs from it.

The checkout stays live. The dotfiles in `~` are links into
[`dotfiles/shared/`](dotfiles/shared), so an edit to one is an edit to this
repository. A change you commit and push reaches the other machines at their
next `mise run update`, which pulls this repository and applies it, along with
the machine's own updates.

## What every machine gets

Every machine gets fish as its login shell (Catppuccin Mocha, with starship,
fzf, atuin and zoxide), and the same tools from mise: Node LTS, Python, uv and
pnpm, bat, btop, duf, dust, eza, fd, jq, lazydocker, lazygit, ripgrep, yazi,
yq, the [fresh](https://github.com/sinelaw/fresh) editor as `EDITOR`, the
coding agents Claude Code, Codex, Antigravity (`agy`) and Pi, and two tools
for working with them: [worktrunk](https://worktrunk.dev) (`wt`), a Git
worktree per task, and [hunk](https://hunk.dev), a diff viewer for reviewing
their changes. mise updates the agents with the other tools, so their own
updaters are off.

Each machine keeps its system package manager, Homebrew, pacman or apt, for
what doesn't fit mise, such as fish, git, gh, Tailscale, Rex, Docker (Docker
Desktop on the Mac) and the Mac's apps. The machine's guide lists them.

Every machine also gets gh, with the gh-dash and gh-stack extensions, and git
signs in to GitHub through it, with no SSH key: `gh auth login` sets that up,
as each guide's Sign in shows. gh comes from the package manager, not mise,
because git runs it by the path `gh auth login` gives it: a package
manager's gh keeps its path when it upgrades, and a mise tool's changes with
every version. On the VPS, gh comes from GitHub's own apt repository, since
Ubuntu's is from 2024.

Try Omarchy and Rex aren't Homebrew casks yet, so mise can't install them on
the Mac. Install them by hand, as [its guide](docs/mac-mini.md#set-it-up)
shows. Once they're casks, they go in `config.mac-mini.toml`.

## Where updates come from

Each piece updates from where it came from. `mise run update` runs each update
below but three on the Mac: the Tailscale and Docker Desktop apps update
themselves, and Rex comes from its site until it's a cask.

|                            | `mac-mini`                | `omarchy-vm`                            | `ubuntu-vps`                     |
| -------------------------- | ------------------------- | --------------------------------------- | -------------------------------- |
| mise and its tools         | mise                      | `omarchy-update`, then mise             | mise                             |
| System packages            | Homebrew                  | `omarchy-update`                        | apt, and security updates daily  |
| gh                         | Homebrew                  | `omarchy-update`                        | apt, from GitHub's repository    |
| Tailscale                  | the app itself            | `omarchy-update`                        | apt, from Tailscale's repository |
| Docker                     | the app itself            | `omarchy-update`                        | apt, from Docker's repository    |
| Rex                        | from its site, for now    | `omarchy-update`, from Rex's repository | apt, from Rex's repository       |
| herdr-core                 | `hc update`               | `herdr-core update`                     | `herdr-core update`              |
| This repository, dotfiles  | `mise bootstrap`          | `git pull`, then `mise bootstrap`       | `mise bootstrap`                 |

## The tailnet policy

The VM and the VPS sign in to Tailscale with tags, which the tailnet policy
has to allow first. The policy lives on the **Access controls** page of the
Tailscale admin console, not in this repository. It needs:

- `tag:hub` and `tag:vm` in `tagOwners`. Until then Tailscale refuses the tag,
  and `tailscale up` fails.
- Rules that let your devices reach `tag:hub` and `tag:vm`, and Tailscale SSH
  into them as any user but root, `autogroup:nonroot`: that's `dev` on the
  VPS, and your own account on the VM. Make the SSH rules `accept`, not
  `check`, so SSH never stops to ask for a browser re-approval.

Tagged machines' keys don't expire.

## Layout

```text
.
├── conf.d/shared.toml       # every machine: tools, environment, dotfiles, login shell, gh's extensions
├── config.mac-mini.toml     # Homebrew packages and apps, the update task
├── config.omarchy-vm.toml   # pacman packages, Rex, herdr-core, Tailscale, a firewall rule, the update task
├── config.ubuntu-vps.toml   # apt packages and repositories (fish, gh), install scripts (Tailscale, Rex, Docker), Tailscale's sign-in, OpenSSH off, the firewall, herdr-core, the update task
├── dotfiles/shared/         # linked into ~ on every machine, file by file
├── docs/                    # a guide for each machine
├── AGENTS.md                # for coding agents working here
└── .github/workflows/ci.yml # one lint job
```

Each machine also has files Git ignores: `config.toml`, which `mise use -g`
writes, `miserc.local.toml`, which names the machine, and any
`config.local.toml` you add.

## TODO

- Version the tailnet policy with
  [Tailscale GitOps](https://tailscale.com/docs/gitops). For now it lives only
  in the admin console.
- Run OpenClaw or Hermes on the VPS.
- Configure the coding agents' skills.
