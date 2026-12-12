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
from the Mac. Each guide covers setting its machine up, keeping it up to date,
changing it and rebuilding it.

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

## TODO

- Version the tailnet policy with
  [Tailscale GitOps](https://tailscale.com/docs/gitops).
- Run OpenClaw or Hermes on the VPS.
