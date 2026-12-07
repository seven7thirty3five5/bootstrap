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

## Set up the machines, in this order

1. **`mac-mini`**, with [its guide](docs/mac-mini.md#set-it-up). The VM runs
   on it, and you log in to the VPS from it.
2. **[The tailnet policy](#the-tailnet-policy)**, once the Mac has signed in
   to Tailscale: the VM and the VPS sign in with tags it has to allow first.
3. **`omarchy-vm`**, with [its guide](docs/omarchy-vm.md#set-it-up).
4. **`ubuntu-vps`**, with [its guide](docs/ubuntu-vps.md#set-it-up).

Each guide numbers its steps, in the order to follow them, and says at the
step what it needs from another machine. Each one covers:

- **What it gets:** its packages, tools, services and firewall.
- **Set it up:** from a fresh machine to signed in, around the one mise
  command.
- **Keep it up to date:** the weekly `mise run update`, and what updates
  outside it.
- **Change it:** a change from a branch to merged, and what to edit for
  tools, packages and dotfiles.
- **Check on it**, and **Rebuild or retire it**. The VPS's guide also covers
  connecting to it and recovering it.

## How it works

On each machine, mise's part of the setup is one command:

```sh
mise bootstrap --adopt seven7thirty3five5/bootstrap -E <machine> --save-env
```

It clones this repository to `~/.config/mise`, where it is mise's global
config, and applies [`conf.d/shared.toml`](conf.d/shared.toml), which every
machine shares, and the machine's `config.<machine>.toml`. `--save-env` writes
the machine's name to `miserc.local.toml`, so from then on `mise bootstrap`
alone applies the config again, changing only what differs from it.

The checkout stays live. The dotfiles in `~` are links into
[`dotfiles/shared/`](dotfiles/shared), the same ones on every machine, so an
edit to one is an edit to this repository. `main` on GitHub takes changes
only through pull requests, as each guide's Change it shows. Once a change is
merged, it reaches the other machines at their next `mise run update`, which
pulls this repository and applies it, along with the machine's own updates.

## What every machine gets

Every machine gets fish as its login shell (Catppuccin Mocha, with starship,
fzf, atuin and zoxide), and the same tools from mise: Node LTS, Python, uv and
pnpm, bat, btop, duf, dust, eza, fd, jq, lazydocker, lazygit, ripgrep, yazi,
yq, the [fresh](https://github.com/sinelaw/fresh) editor as `EDITOR`, the
coding agents Claude Code, Codex, Antigravity (`agy`) and Pi, and two tools
for working with them: [worktrunk](https://worktrunk.dev) (`wt`), a Git
worktree per task, and [hunk](https://hunk.dev), a diff viewer for reviewing
their changes. mise updates the agents with the other tools, so their own
updaters are off. Pi also gets the
[pi-web-access](https://github.com/nicobailon/pi-web-access) package, which
lets it search and read the web with no API key.

The agents' skills are the same on every machine too: herdr-core's, from its
maker, which `[skills]` in [`conf.d/shared.toml`](conf.d/shared.toml)
declares, and worktrunk's two, which come with worktrunk. mise links each one
into a single folder, `~/.agents/skills`, which Codex, Antigravity and Pi
read, and `~/.claude/skills` is a link to that folder, so Claude Code reads
the same skills. `mise bootstrap` links new ones and unlinks removed ones,
and `mise run update` moves each to its newest commit.

So are their instructions: `~/.agents/AGENTS.md`, a dotfile from
[`dotfiles/shared/.agents/AGENTS.md`](dotfiles/shared/.agents/AGENTS.md), is
the one global AGENTS.md, which every agent follows in every project. No
agent reads it there, so the global file each one does read is a link to it:
Claude Code's `~/.claude/CLAUDE.md`, Codex's `~/.codex/AGENTS.md`,
Antigravity's `~/.gemini/AGENTS.md` and Pi's `~/.pi/agent/AGENTS.md`.

Each machine keeps its system package manager, Homebrew, pacman or apt, for
what doesn't fit mise, such as fish, git and the Mac's apps. An app whose
maker has an install script comes from that script, which adds the app's own
repository where it has one: Rex and herdr-core on Linux, and Tailscale and
Docker on the VPS. The machine's guide lists them.

Every machine also gets gh from mise, with the gh-dash and gh-stack
extensions, and git signs in to GitHub through it, with no SSH key.
[`conf.d/shared.toml`](conf.d/shared.toml) has git run gh through mise, which
runs whichever gh it has, so git keeps signing in after every upgrade. The
sign-in is by hand, with `gh auth login`, as each guide's Sign in shows:
answer no when it offers to set up git, since gh would point git at its own
version's path, which mise removes after it upgrades gh.

Try Omarchy and Rex aren't Homebrew casks yet, so mise can't install them on
the Mac. Install them by hand before mise runs, as
[its guide](docs/mac-mini.md#set-it-up) shows: mise makes Try Omarchy a login
item, which needs it there. Once they're casks, they go in
`config.mac-mini.toml`.

## Where updates come from

Each piece updates from where it came from. `mise run update`, or `update` in
fish, runs each update below but three on the Mac: the Tailscale and Docker
Desktop apps update themselves, and Rex comes from its site until it's a cask.

|                            | `mac-mini`                | `omarchy-vm`                            | `ubuntu-vps`                     |
| -------------------------- | ------------------------- | --------------------------------------- | -------------------------------- |
| mise, its tools and skills | mise                      | `omarchy-update`, then mise             | mise                             |
| System packages            | Homebrew                  | `omarchy-update`                        | apt, and security updates daily  |
| gh's extensions            | `gh extension upgrade`    | `gh extension upgrade`                  | `gh extension upgrade`           |
| Pi's packages              | `pi update --extensions`  | `pi update --extensions`                | `pi update --extensions`         |
| Tailscale                  | the app itself            | `omarchy-update`                        | apt, from Tailscale's repository |
| Docker                     | the app itself            | `omarchy-update`                        | apt, from Docker's repository    |
| Rex                        | from its site, for now    | `omarchy-update`, from Rex's repository | apt, from Rex's repository       |
| herdr-core                 | `herdr-core update`       | `herdr-core update`                     | `herdr-core update`              |
| This repository, dotfiles  | `mise bootstrap`          | `git pull`, then `mise bootstrap`       | `mise bootstrap`                 |

## The tailnet policy

The VM and the VPS sign in to Tailscale with tags, `tag:vm` and `tag:hub`,
which the tailnet policy has to allow first: until then, `tailscale up`
refuses the tag. The policy lives in the Tailscale admin console, not in this
repository. Change it once the Mac has signed in to Tailscale, and before you
set up the VM or the VPS:

1. Open the **Access controls** page of the Tailscale admin console.

2. Add the two tags to `tagOwners`, adding the section if the policy doesn't
   have one. The tailnet's owner and admins can give a machine any tag that
   `tagOwners` lists.

   ```json
   "tagOwners": {
     "tag:hub": ["autogroup:admin"],
     "tag:vm": ["autogroup:admin"]
   },
   ```

3. Add this rule to the `ssh` list, and keep the rule that's there. It lets
   you log in to the tagged machines over Tailscale SSH as any user but root:
   that's `dev` on the VPS, and your own account on the VM. The rule that's
   there covers only your own devices (`autogroup:self`), and a tagged
   machine belongs to its tag, not to you. The Mac isn't tagged and doesn't
   run Tailscale SSH: you log in to it with plain SSH and keys, as
   [its guide](docs/mac-mini.md#let-your-other-devices-in) shows.

   ```json
   {
     "action": "accept",
     "src": ["autogroup:member"],
     "dst": ["tag:hub", "tag:vm"],
     "users": ["autogroup:nonroot"]
   },
   ```

   `accept`, unlike `check`, never stops SSH to ask you to sign in again in a
   browser.

4. Save the policy.

A new tailnet's policy also lets every device reach every other, which covers
the tagged machines. If you've narrowed it, add a rule that lets your devices
reach `tag:hub` and `tag:vm`. Tagged machines' keys don't expire, so the VM
and the VPS never need to sign in to Tailscale again.

## Layout

```text
.
├── conf.d/shared.toml       # every machine: tools (gh among them), environment, skills, dotfiles, login shell, git's sign-in through gh, gh's extensions, Pi's packages
├── config.mac-mini.toml     # Homebrew packages and apps, power settings, login items, the update task
├── config.omarchy-vm.toml   # install scripts (Rex, herdr-core), pacman packages, Tailscale, a firewall rule, the update task
├── config.ubuntu-vps.toml   # install scripts (Tailscale, Rex, Docker, herdr-core), apt packages and fish's PPA, Tailscale's sign-in, OpenSSH off, the firewall, swap, the update task
├── dotfiles/shared/         # linked into ~ on every machine, file by file: fish's config, the agents' global AGENTS.md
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
