# bootstrap

Setup and dotfiles for my three machines, one command each:

| Machine      | What it is                                                | Run it                            |
| ------------ | --------------------------------------------------------- | --------------------------------- |
| `mac-mini`   | The Mac mini, macOS on Apple Silicon                      | as yourself, in a terminal there  |
| `omarchy-vm` | Omarchy (Arch Linux) in Try Omarchy, a VM on the Mac mini | as yourself, in Omarchy's terminal |
| `ubuntu-vps` | `kurtis-ubuntu-vps`, a headless Ubuntu 26.04 dev box      | as root, then as dev ([below](#the-vps-in-two-runs)) |

```sh
curl -fsSL https://raw.githubusercontent.com/seven7thirty3five5/bootstrap/main/install.sh | sh -s -- <machine>
```

[`install.sh`](install.sh) does what has to happen before mise can run, clones
this repository to `~/.config/mise`, where it is mise's global config, and runs
`mise bootstrap`. That applies [`conf.d/shared.toml`](conf.d/shared.toml) and
the machine's `config.<machine>.toml`. Last come the sign-ins: GitHub, Claude
Code, Codex, Antigravity and Pi. Ctrl-C skips one, and the next run asks again.

The machine name is needed only the first time: `miserc.local.toml` keeps it,
and `~/.config/mise/install.sh` runs again without it. Every step checks first,
so a second run changes nothing. Whatever is in the way of the dotfiles, such as
an older `~/.config/fish`, moves to `~/.local/state/bootstrap/backup-<time>/`.

## What each machine gets

Every machine gets fish as its login shell (Catppuccin Mocha, with starship,
fzf, atuin and zoxide), yazi with the Catppuccin Mocha flavor, and the same
tools from mise: Node LTS, Python, uv and pnpm, gh (with gh-dash and gh-stack),
bat, btop, duf, dust, eza, fd, jq, lazydocker, lazygit, ripgrep, yq, the
[fresh](https://github.com/sinelaw/fresh) editor as `EDITOR`, and the coding
agents Claude Code, Codex, Antigravity (`agy`) and Pi. mise updates the agents
with the other tools, so their own updaters are off. git uses gh's sign-in for
GitHub over HTTPS, and commits with your GitHub name and noreply address.

Each machine keeps its system package manager for what doesn't fit mise:

- **`mac-mini`:** Homebrew, installed if it's missing, holds git, fish, btop
  (which publishes no macOS builds for mise) and the apps: BetterDisplay,
  CodexBar, Ghostty, Herdr, Logi Options+, Paradev, Paseo, Rectangle, Stats,
  T3 Code, Tailscale and Vorssaint. Homebrew upgrades the apps mise installs.
  mise also installs mole (`mo`). sudo keeps asking for your password.
- **`omarchy-vm`:** pacman installs fish, git and Tailscale. install.sh turns on
  Omarchy's own permanent passwordless sudo (its top bar shows a red icon while
  it's on), switches Omarchy to its Catppuccin theme, and signs in to
  Tailscale, with Tailscale SSH, as `tag:vm`. Omarchy's configs and its
  firewall stay as they are; mise adds one rule that lets tailnet traffic in.
- **`ubuntu-vps`:** apt installs fish 4 (from the fish project's PPA), git,
  build-essential, unzip, ufw and unattended security updates. dev gets
  passwordless sudo and a password for the provider's web console. Tailscale
  joins as `tag:hub`, with Tailscale SSH and its own auto-update. OpenSSH is
  masked, ufw lets in only `tailscale0` and Tailscale's UDP port 41641, and
  root's SSH key is deleted. Higher file-watcher limits too.

## The VPS in two runs

The VPS changes how you reach it, from OpenSSH to Tailscale SSH, so install.sh
runs there twice, with the same command:

1. **As root, over the provider's SSH or web console:** the hostname, the dev
   account and its password, and Tailscale. It ends by telling you to connect
   as dev.
2. **As dev, over Tailscale SSH** (`ssh dev@kurtis-ubuntu-vps`): mise, the
   bootstrap, the sign-ins, and last, root's SSH key. This run turns OpenSSH
   off, so while OpenSSH is on it goes ahead only in a Tailscale SSH session.
   Getting in proves Tailscale SSH works before OpenSSH goes. If ssh doesn't
   get in, fix the tailnet policy and try again; nothing has been closed yet.

## Before the first run: the tailnet policy

The policy lives on the **Access controls** page of the Tailscale admin console,
not in this repository. It needs:

- `tag:hub` and `tag:vm` in `tagOwners`. Until then Tailscale refuses the tag,
  and install.sh stops at its Tailscale step.
- Rules that let your devices reach `tag:hub` and `tag:vm`, and Tailscale SSH
  into them as `dev`. Make the SSH rules `accept`, not `check`, so SSH never
  stops to ask for a browser re-approval.

Tagged machines' keys don't expire.

## Layout

```text
.
├── install.sh               # the one command: install.sh <machine>
├── conf.d/shared.toml       # every machine: tools, environment, shared dotfiles
├── config.mac-mini.toml     # Homebrew packages and apps, the login shell
├── config.omarchy-vm.toml   # pacman packages, Tailscale, a firewall rule
├── config.ubuntu-vps.toml   # apt, sysctl, OpenSSH off, the firewall
├── dotfiles/
│   ├── shared/              # linked into ~ on every machine, file by file
│   └── <machine>/           # linked into ~ on that machine only
├── AGENTS.md                # for coding agents working here (CLAUDE.md points to it)
└── .github/workflows/ci.yml # one lint job
```

Each machine also has files Git ignores: `config.toml`, which `mise use -g`
writes, `miserc.local.toml`, which names the machine, and any
`config.local.toml` you add.

## Day to day

- **`update`** upgrades the system packages (Homebrew, `omarchy-update` or
  apt), mise and its tools, and the gh extensions, then pulls this repository
  and runs `mise bootstrap`.
- **`doctor`** shows what `mise bootstrap` would still change, runs
  `mise doctor`, checks the sign-ins, then this machine's own things: on the
  Mac, `brew doctor` and Homebrew packages that duplicate mise's or aren't in
  the config; on the Linux machines, Tailscale.
- **Edit a dotfile:** the files in `~/.config/fish` and `~/.config/yazi` are
  links into `dotfiles/`, so an edit is already a change here. Commit and push;
  `update` brings it to the other machines.
- **Add a dotfile:** put it in `dotfiles/shared/` (or `dotfiles/<machine>/`) at
  its path under `~`, commit it, and run `mise bootstrap`. Only committed files
  are linked. A machine's directory can add files but not replace shared ones:
  a setting for one machine goes in a file of its own, such as
  `dotfiles/<machine>/.config/fish/conf.d/<machine>.fish`.
- **Add a tool:** in `conf.d/shared.toml` for every machine, or in
  `config.<machine>.toml` for one. `mise use -g` adds it to this machine only.
- **Sign in again** without the rest: run install.sh again, or `gh auth login
  --web`, `claude auth login`, `codex login` (`--device-auth` over SSH), `agy`
  (it asks when signed out) or `/login` in `pi`.

## Recovery on the VPS

- **Tailscale SSH doesn't let you in:** open the provider's web console and log
  in as `dev` with your password. `tailscale status` shows what's wrong, and
  this signs the machine in again:

  ```sh
  sudo tailscale up --ssh --hostname=kurtis-ubuntu-vps --advertise-tags=tag:hub --force-reauth
  ```

- **Run it again:** as dev, `~/.config/mise/install.sh`. The root part, from
  dev:

  ```sh
  sudo sh -c "$(curl -fsSL https://raw.githubusercontent.com/seven7thirty3five5/bootstrap/main/install.sh)" install.sh ubuntu-vps
  ```

  Not `curl … | sudo sh`: when sudo's input is a pipe, Ubuntu's sudo-rs stops
  programs that change terminal settings, so a password prompt would hang.

## Notes

- **Orca** isn't in the Mac's config: its tap publishes no metadata, so mise
  would need a Ruby to read it, and Homebrew's own `orca` is another app.
  Install it with `brew install --cask stablyai/orca/orca`.
- If an older machine in your tailnet already has the name, Tailscale calls
  the VPS `kurtis-ubuntu-vps-1`. install.sh warns you: remove the old machine
  in the admin console and rename this one.
- Docker publishes container ports past ufw. On Omarchy, its ufw-docker rules
  block them from outside.
- fish's Catppuccin Mocha theme colors the text only. For the background, set
  your terminal's own Catppuccin Mocha color scheme.
- Codex's device code sign-in, used on the VPS, is off until you turn it on in
  ChatGPT's security settings.
- The Antigravity CLI keeps its Google sign-in in a desktop keyring. If it
  doesn't stay signed in over SSH, its docs offer a Gemini API key or a Google
  Cloud project instead.

## TODO

- Version the tailnet policy with
  [Tailscale GitOps](https://tailscale.com/docs/gitops). For now it lives only
  in the admin console.
- Run OpenClaw or Hermes on the VPS.
- Configure the coding agents' skills.
