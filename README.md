# bootstrap

Setup and dotfiles for my three machines. This repository is their global mise
config: on each machine it is a Git checkout at `~/.config/mise`, and
`mise bootstrap` applies it.

| Machine      | What it is                                                | Set it up                             |
| ------------ | --------------------------------------------------------- | ------------------------------------- |
| `mac-mini`   | The Mac mini, macOS on Apple Silicon                      | [as yourself](#mac-mini)              |
| `omarchy-vm` | Omarchy (Arch Linux) in Try Omarchy, a VM on the Mac mini | [in Omarchy's terminal](#omarchy-vm)  |
| `ubuntu-vps` | `kurtis-ubuntu-vps`, a headless Ubuntu 26.04 dev box      | [as root, then as dev](#ubuntu-vps)   |

On each one, the setup is one command, with a few steps before and after it
for what mise can't declare, such as the sign-ins:

```sh
mise bootstrap --adopt seven7thirty3five5/bootstrap -E <machine> --save-env
```

It clones this repository to `~/.config/mise`, where it is mise's global
config, and applies [`conf.d/shared.toml`](conf.d/shared.toml) and the
machine's `config.<machine>.toml`. `--save-env` writes the machine's name to
`miserc.local.toml`, so from then on `mise bootstrap` alone applies the config
again, changing only what differs from it.

mise adopts only into a `~/.config/mise` that is missing, empty or already
this checkout, and never links a dotfile over a file that is already there. On
a machine that has them, move an older `~/.config/mise` or `~/.config/fish`
aside first.

## What each machine gets

Every machine gets fish as its login shell (Catppuccin Mocha, with starship,
fzf, atuin and zoxide), and the same tools from mise: Node LTS, Python, uv and
pnpm, bat, btop, duf, dust, eza, fd, jq, lazydocker, lazygit, ripgrep, yazi,
yq, the [fresh](https://github.com/sinelaw/fresh) editor as `EDITOR`, and the
coding agents Claude Code, Codex, Antigravity (`agy`) and Pi. mise updates the
agents with the other tools, so their own updaters are off.

gh comes from each machine's package manager instead, with the gh-dash and
gh-stack extensions. git runs gh for GitHub's sign-in, from the path that
`gh auth setup-git` writes into git's config, and a package manager keeps that
path the same across upgrades. mise's shim for gh, by contrast, fails in any
repository with an untrusted `mise.toml`, so pushes from there would fail.

Each machine keeps its system package manager for what doesn't fit mise:

- **`mac-mini`:** Homebrew holds git, fish, gh, btop (which publishes no macOS
  builds for mise) and the apps: BetterDisplay, CodexBar, Ghostty, Herdr, Logi
  Options+, Paradev, Paseo, Rectangle, Stats, T3 Code, Tailscale and Vorssaint.
  Homebrew upgrades the apps mise installs. mise also installs mole (`mo`).
- **`omarchy-vm`:** pacman installs fish, git, gh and Tailscale. Omarchy's
  configs and its firewall stay as they are; mise adds one rule that lets
  tailnet traffic in.
- **`ubuntu-vps`:** apt installs fish 4 (from the fish project's PPA), git, gh
  (from GitHub's repository), tmux, build-essential, unzip, ufw and unattended
  security updates. OpenSSH is masked, ufw lets in only `tailscale0` and
  Tailscale's UDP port 41641, and root's SSH key is deleted. Higher
  file-watcher limits too.

## Before the first run: the tailnet policy

The policy lives on the **Access controls** page of the Tailscale admin console,
not in this repository. It needs:

- `tag:hub` and `tag:vm` in `tagOwners`. Until then Tailscale refuses the tag,
  and `tailscale up` fails.
- Rules that let your devices reach `tag:hub` and `tag:vm`, and Tailscale SSH
  into them as `dev`. Make the SSH rules `accept`, not `check`, so SSH never
  stops to ask for a browser re-approval.

Tagged machines' keys don't expire.

## `mac-mini`

In a terminal on the Mac, as yourself:

1. Install Homebrew with [its installer](https://brew.sh), and put it on this
   terminal's `PATH`:

   ```sh
   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
   eval "$(/opt/homebrew/bin/brew shellenv)"
   ```

2. Install mise with [its installer](https://mise.jdx.dev/installing-mise.html),
   which puts it in `~/.local/bin`:

   ```sh
   curl -fsSL https://mise.run | sh
   ```

3. Run the bootstrap. sudo and chsh ask for your password.

   ```sh
   ~/.local/bin/mise bootstrap --adopt seven7thirty3five5/bootstrap -E mac-mini --save-env
   ```

4. Install Orca, which the config leaves out (see [Notes](#notes)):

   ```sh
   brew install --cask stablyai/orca/orca
   ```

5. Sign in to Tailscale from its icon in the menu bar. Then open a new
   terminal window, where fish is your shell, and go through
   [the sign-ins](#sign-ins).

## `omarchy-vm`

In Omarchy's terminal, as yourself. Omarchy ships mise as a pacman package.

1. Update Omarchy, its mise included:

   ```sh
   omarchy-update
   ```

2. Run the bootstrap. sudo and chsh ask for your password.

   ```sh
   mise bootstrap --adopt seven7thirty3five5/bootstrap -E omarchy-vm --save-env
   ```

3. Switch Omarchy to its Catppuccin theme, which uses Mocha's colors:

   ```sh
   omarchy-theme-set catppuccin
   ```

4. Sign in to Tailscale, with Tailscale SSH, as `tag:vm`: open the URL it
   prints and approve the machine.

   ```sh
   sudo tailscale up --ssh --advertise-tags=tag:vm
   ```

5. Open a new terminal, where fish is your shell, and go through
   [the sign-ins](#sign-ins). From the Mac, `ssh` to this machine's Tailscale
   name connects over Tailscale SSH.

## `ubuntu-vps`

The VPS changes how you reach it, from OpenSSH to Tailscale SSH, so it is set
up in two parts.

**As root, over the provider's SSH or web console:**

1. Name the machine, and keep cloud-init from setting the provider's name
   again at the next boot:

   ```sh
   hostnamectl set-hostname kurtis-ubuntu-vps
   echo 'preserve_hostname: true' > /etc/cloud/cloud.cfg.d/99-preserve-hostname.cfg
   ```

2. Create dev, with passwordless sudo and a password. The password logs you in
   on the provider's web console if Tailscale ever locks you out.

   ```sh
   useradd --create-home --shell /bin/bash dev
   echo 'dev ALL=(ALL:ALL) NOPASSWD: ALL' > /etc/sudoers.d/dev
   chmod 0440 /etc/sudoers.d/dev
   passwd dev
   ```

3. Install Tailscale with [its installer](https://tailscale.com/download/linux),
   then sign in, with Tailscale SSH, as `tag:hub`. `--qr` also shows the
   sign-in link as a QR code, for a phone. Tailscale then updates itself.

   ```sh
   curl -fsSL https://tailscale.com/install.sh | sh
   tailscale up --ssh --hostname=kurtis-ubuntu-vps --advertise-tags=tag:hub --qr
   tailscale set --auto-update
   ```

**As dev, over Tailscale SSH** (`ssh dev@kurtis-ubuntu-vps` from a machine in
the tailnet):

4. Install mise:

   ```sh
   curl -fsSL https://mise.run | sh
   ```

5. Run the bootstrap. chsh asks for dev's password.

   ```sh
   ~/.local/bin/mise bootstrap --adopt seven7thirty3five5/bootstrap -E ubuntu-vps --save-env
   ```

   This run masks OpenSSH, deletes root's SSH key and closes the firewall to
   everything but Tailscale. So while OpenSSH is on, a hook stops it before it
   changes anything, unless this is a Tailscale SSH session: getting in proves
   that Tailscale SSH works. If ssh doesn't get in, fix the tailnet policy and
   try again; nothing has been closed yet.

6. Log in again, so fish is your shell, and go through
   [the sign-ins](#sign-ins).

## Sign-ins

Sign-ins wait for you, and git's name and email stay out of this repository,
so these steps are by hand. On each machine, in a new terminal:

- [ ] **GitHub**, for gh and for git. `gh auth setup-git` makes git push and
  pull over HTTPS with gh's sign-in, so no machine needs an SSH key for
  GitHub.

  ```sh
  gh auth login --hostname github.com --git-protocol https --web --scopes workflow
  gh auth setup-git
  ```

  On the VPS, open the link it prints on any device, and add
  `--insecure-storage` to `gh auth login`: there is no keyring over SSH, so
  the token goes in `~/.config/gh/hosts.yml`.

- [ ] **git's name and email**, from your GitHub account, with its private
  noreply address:

  ```sh
  git config --global user.name "$(gh api user --jq '.name // .login')"
  git config --global user.email "$(gh api user --jq '"\(.id)+\(.login)@users.noreply.github.com"')"
  ```

- [ ] **Claude Code:** `claude auth login`.
- [ ] **Codex:** `codex login`. On the VPS, `codex login --device-auth`, which
  works once device code sign-in is on in ChatGPT's security settings.
- [ ] **Antigravity:** run `agy`, choose Google OAuth, open the URL, paste the
  code back, then type `/exit`.
- [ ] **Pi:** run `pi`, type `/login`, pick a provider and sign in, then press
  Ctrl-D.

`gh auth status`, `claude auth status` and `codex login status` check GitHub,
Claude Code and Codex.

## Day to day

- **`mise run update`** updates the machine: Homebrew, `omarchy-update` or apt
  first, then mise, this repository, the packages and tools it declares, and
  the gh extensions. Each machine's `[tasks.update]` lists its steps. The pull
  is a fast-forward only: when your commits and GitHub's have diverged, it
  stops for you to sort them out. In a project with its own `update` task, that
  one runs instead, so run this one from `~`.
- **See what's left:** `mise bootstrap --dry-run` shows what a run would still
  change, `mise bootstrap status` the state of each part, and `mise doctor`
  mise's own checks.
- **Edit a dotfile:** the files in `~/.config/fish` are links into
  `dotfiles/shared/`, so an edit is already a change here. Commit and push;
  `mise run update` brings it to the other machines.
- **Add a dotfile:** put it in `dotfiles/shared/` at its path under `~`, commit
  it, and run `mise bootstrap`. Only committed files are linked.
- **Add a tool:** in `conf.d/shared.toml` for every machine, or in
  `config.<machine>.toml` for one. `mise use -g` adds it to this machine only.
- **Sign in again:** the same commands as in [Sign-ins](#sign-ins).

## Layout

```text
.
├── conf.d/shared.toml       # every machine: tools, environment, dotfiles, login shell
├── config.mac-mini.toml     # Homebrew packages and apps, the update task
├── config.omarchy-vm.toml   # pacman packages, Tailscale, a firewall rule, the update task
├── config.ubuntu-vps.toml   # the lockout guard, apt, OpenSSH off, the firewall, the update task
├── dotfiles/shared/         # linked into ~ on every machine, file by file
├── AGENTS.md                # for coding agents working here (CLAUDE.md points to it)
└── .github/workflows/ci.yml # one lint job
```

Each machine also has files Git ignores: `config.toml`, which `mise use -g`
writes, `miserc.local.toml`, which names the machine, and any
`config.local.toml` you add.

## Recovery on the VPS

- **Tailscale SSH doesn't let you in:** open the provider's web console and log
  in as `dev` with your password. `tailscale status` shows what's wrong, and
  this signs the machine in again:

  ```sh
  sudo tailscale up --ssh --hostname=kurtis-ubuntu-vps --advertise-tags=tag:hub --force-reauth
  ```

- **Apply the config again:** as dev, `mise bootstrap`.

## Notes

- **Orca** isn't in the Mac's config: its tap publishes no metadata, so mise
  would need a Ruby to read it, and Homebrew's own `orca` is another app.
- If an older machine in your tailnet already has the name, Tailscale calls
  the VPS `kurtis-ubuntu-vps-1`. Remove the old machine in the admin console
  and rename this one; until then, connect to the name Tailscale gave it.
- Docker publishes container ports past ufw. On Omarchy, its ufw-docker rules
  block them from outside.
- fish's Catppuccin Mocha theme colors the text only. For the background, set
  your terminal's own Catppuccin Mocha color scheme.
- The Antigravity CLI keeps its Google sign-in in a desktop keyring. If it
  doesn't stay signed in over SSH, its docs offer a Gemini API key or a Google
  Cloud project instead.

## TODO

- Version the tailnet policy with
  [Tailscale GitOps](https://tailscale.com/docs/gitops). For now it lives only
  in the admin console.
- Run OpenClaw or Hermes on the VPS.
- Configure the coding agents' skills.
