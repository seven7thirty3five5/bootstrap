# bootstrap

Setup and dotfiles for my three machines. This repository is their global mise
config: on each machine it is a Git checkout at `~/.config/mise`, and one
command in the machine's guide applies it:

```sh
mise bootstrap --adopt seven7thirty3five5/bootstrap -E <machine> --save-env --force-dotfiles --yes
```

| Machine      | What it is                                                | Its guide                                    |
| ------------ | --------------------------------------------------------- | -------------------------------------------- |
| `mac-mini`   | The Mac mini, macOS on Apple Silicon                      | [docs/mac-mini.md](docs/mac-mini.md)         |
| `omarchy-vm` | Omarchy (Arch Linux) in Try Omarchy, a VM on the Mac mini | [docs/omarchy-vm.md](docs/omarchy-vm.md)     |
| `ubuntu-vps` | `kurtis-ubuntu-vps`, a headless Ubuntu 26.04 dev box      | [docs/ubuntu-vps.md](docs/ubuntu-vps.md)     |

Set them up in that order: the VM runs on the Mac, and you log in to the VPS
from the Mac. Each guide covers setting its machine up, what differs there
when you update it, and rebuilding it. Updating and changing the setup work
the same on every machine, as below.

## Doctor

In fish, run `doctor` to check mise, the bootstrap config, Git's name and
email, GitHub, Tailscale, Docker, agent sign-ins and the Rex and Herdr servers.
The Rex check won't start a stopped server. `doctor` also checks Homebrew on
the Mac and Tailscale SSH and the reboot flag on Linux. It shows results and
hints, not the commands' output.

The repository check expects a clean checkout on `main` tracking `origin/main`.
It fails on purpose while you test a pull request.

The [checks](config.doctor.toml) cover all accounts known to gh and expect
Pi to have both OpenAI Codex and Anthropic credentials. gh and Pi can refresh
credentials as they check them. The checks don't send prompts or test your
quota.

Outside fish, run `mise -C ~ run --skip-tools doctor`. `--skip-tools` keeps
mise from installing missing tools before it checks them. `mise doctor` on
its own checks only mise.

## Update

About once a week, in fish, run:

```sh
update
```

It updates the system's packages, mise, this repository, every tool and skill,
gh's extensions, Pi's packages, and herdr-core. If a step fails, fix it and
run `update` again. Each guide's **Keep it up to date** has what differs
on its machine.

`update` brings in GitHub's `main` only while `~/.config/mise` is on `main`
with no edits waiting, so [save](#change-the-setup) an edit first.

If a file is already where a dotfile's link goes, `update` stops and names it
rather than replace it. Keep what you want from the file, delete it, and run
`update` again.

### Where updates come from

`update` runs each of these but the Mac's apps that update themselves.

|                            | `mac-mini`                        | `omarchy-vm`                            | `ubuntu-vps`                      |
| -------------------------- | --------------------------------- | --------------------------------------- | --------------------------------- |
| mise, its tools and skills | mise                              | `omarchy-update`, then mise             | mise                              |
| System packages            | Homebrew                          | `omarchy-update`                        | apt, and security updates daily   |
| gh                         | Homebrew                          | `omarchy-update`                        | apt, from GitHub's repository     |
| gh's extensions            | `gh extension upgrade --all`      | `gh extension upgrade --all`            | `gh extension upgrade --all`      |
| Pi's packages              | `pi update --extensions`          | `pi update --extensions`                | `pi update --extensions`          |
| Tailscale                  | the app itself                    | `omarchy-update`                        | apt, from Tailscale's repository  |
| Docker                     | the app itself                    | `omarchy-update`                        | apt, from Docker's repository     |
| Rex                        | the app itself                    | `omarchy-update`, from Rex's repository | apt, from Rex's repository        |
| herdr-core                 | the Herdr app                     | `herdr-core update`                     | `herdr-core update`               |
| This repository, dotfiles  | `git pull`, then `mise bootstrap` | `git pull`, then `mise bootstrap`       | `git pull`, then `mise bootstrap` |

## Change the setup

In fish, type `mz` to jump to `~/.config/mise` with zoxide. If
`MISE_CONFIG_DIR` is set and nonempty, `mz` uses that path instead.

Use the [bootstrap skill](skills/bootstrap/SKILL.md): in Pi, the one agent
with your skills, run `/skill:bootstrap` with what you want.

- **To change the setup**, say what you want, such as
  `/skill:bootstrap add ripgrep`. It proposes the change, and once you confirm
  it, makes it on a branch and opens a pull request that says how to try it,
  merge it, and finish it on each machine. Once CI passes, the skill switches
  a clean checkout back to `main` unless you asked to keep it on the branch
  for testing. If you merge while still on the PR branch, tell the skill and
  it will switch back for you.
- **To save an edit you made**, such as to a dotfile, run
  `/skill:bootstrap save my edits`. A linked dotfile in `~` points into
  `~/.config/mise`, so an edit to one is an edit to this repository, and
  the skill opens a pull request with it. `/skill:bootstrap land it` merges
  the save once CI passes. The other machines get it at their next `update`.
- **Claude Code's, Codex's, Antigravity's and fresh's settings files** aren't
  links, so edit theirs in `~/.config/mise/dotfiles/shared/`.

### Merged Pi settings

mise merges these four Pi settings files instead of linking them:

- `~/.pi/agent/settings.json`
- `~/.pi/agent/.extmgr-cache/preferences.json`
- `~/.pi/agent/pi-blackhole/pi-blackhole-config.json`
- `~/.pi/agent/prompt-suggester/config.json`

Edits to these files in `~/.pi/agent` do not reach the repository. For a change
on all machines, edit the matching file in
[`dotfiles/shared/.pi/agent/`](dotfiles/shared/.pi/agent/). During `update`, the
shared keys take precedence and other local keys stay in place.

## The tailnet policy

The tailnet policy is managed in the Tailscale admin console, not in this
repository.

## TODO

- Version the tailnet policy with
  [Tailscale GitOps](https://tailscale.com/docs/gitops).
- Run OpenClaw or Hermes on the VPS.
