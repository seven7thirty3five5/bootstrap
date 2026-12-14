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
when you update it, and rebuilding it. Updating, saving an edit and changing
the setup work the same on every machine, as below.

## Update

About once a week, in fish, run:

```sh
update
```

It updates the system's packages, mise, this repository, every tool and
skill, gh's extensions, Pi's packages and herdr-core. If a step fails, fix it
and run `update` again. Each guide's **Keep it up to date** has what differs
on its machine.

`update` brings in GitHub's `main` only while `~/.config/mise` is on `main`
with no edits waiting, so [save](#save-an-edit) an edit first.

### Where updates come from

`update` runs each of these but the Mac's apps that update themselves.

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

## Save an edit

A dotfile in `~` is a link into `~/.config/mise`, so an edit to one is an edit
to this repository. To send it to GitHub and the other machines, in fish:

1. Run `save` with what changed, such as
   `save "Name the machine in the prompt"`. It commits the edit on a branch,
   opens a pull request, waits for CI, merges it, and puts `~/.config/mise`
   back on `main`, up to date. It takes about a minute.
2. On each other machine, run `update`.

- **If `save` stops after opening the pull request**, run `land` to finish
  it. `save` stops there when CI fails, or when it hears nothing from CI for
  ten minutes.
- **If CI fails**, fix the edit, commit and push it with `git` in
  `~/.config/mise`, which is still on the save's branch, then run `land`.
- **If `land` reports no checks**, CI hasn't started yet: run it again.
- **If you merge on GitHub's site**, run `land` afterwards all the same.
  Until then `~/.config/mise` stays on the save's branch, where `update`
  can't pull.
- **A new file** needs `git add` first, in `~/.config/mise`.
- **Claude Code's, Codex's and fresh's settings files** aren't links, so edit
  theirs in `~/.config/mise/dotfiles/shared/`.

## Change the setup

For more than an edit, use the [bootstrap skill](skills/bootstrap/SKILL.md):
in a coding agent, run `/bootstrap` with what you want (`$bootstrap` in Codex,
`/skill:bootstrap` in Pi). It proposes the change, and once you confirm it,
makes it on a branch and opens a pull request that says how to try it, merge
it, and finish it on each machine.

## The tailnet policy

The tailnet policy is managed in the Tailscale admin console, not in this
repository.

## TODO

- Version the tailnet policy with
  [Tailscale GitOps](https://tailscale.com/docs/gitops).
- Run OpenClaw or Hermes on the VPS.
