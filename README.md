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
pnpm, gh with the gh-dash and gh-stack extensions, bat, btop, duf, dust, eza,
fd, jq, lazydocker, lazygit, ripgrep, yazi, yq, the
[fresh](https://github.com/sinelaw/fresh) editor as `EDITOR`, the coding
agents Claude Code, Codex, Antigravity (`agy`) and Pi, and two tools for
working with them: [worktrunk](https://worktrunk.dev) (`wt`), a Git worktree
per task, and [hunk](https://hunk.dev), a diff viewer for reviewing their
changes. mise updates the agents with the other tools, so their own updaters
are off.

git signs in to GitHub through gh. mise sets git's credential helper to run gh
with `mise -C ~ exec`, which reads only this global config. In a repository
with a `mise.toml` you haven't trusted, mise's shim for gh would fail, and
`mise exec` without `-C ~` would trust that file without asking. The path of
one gh version would break when gh upgrades.

Each machine keeps its system package manager for what doesn't fit mise:

- **`mac-mini`:** Homebrew holds git, fish, btop (which publishes no macOS
  builds for mise) and the apps: BetterDisplay, CodexBar, Ghostty, Herdr, Logi
  Options+, Rectangle, Stats, T3 Code, Tailscale and Vorssaint. Homebrew
  upgrades the apps mise installs. mise also installs mole (`mo`). Rex and Try
  Omarchy aren't casks yet (see [Notes](#notes)).
- **`omarchy-vm`:** pacman installs fish, git and Tailscale, and Rex from its
  own repository. Omarchy's configs and its firewall stay as they are; mise
  adds one rule that lets tailnet traffic in.
- **`ubuntu-vps`:** apt installs fish 4 (from the fish project's PPA), git,
  Tailscale and Rex (from their own repositories), build-essential, unzip, ufw
  and unattended security updates. OpenSSH is masked, ufw lets in only
  `tailscale0` and Tailscale's UDP port 41641, and root's SSH key is deleted.
  Higher file-watcher limits too.

The VM and the VPS also get herdr-core (`hc`), the Herdr server, which its own
installer puts in `~/.local/bin`. Rex's services come installed but stopped.

Each of these updates from where it came from, and `mise run update` runs them
all: Tailscale and Rex upgrade with the system's packages, and herdr-core
swaps in a new version of itself while its terminals keep running.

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

4. Sign in to Tailscale from its icon in the menu bar. Then open a new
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

Over the provider's SSH, or its web console, as root:

1. Create dev, with passwordless sudo and a password. The password logs you in
   on the provider's web console if Tailscale ever locks you out.

   ```sh
   useradd --create-home --shell /bin/bash dev
   echo 'dev ALL=(ALL:ALL) NOPASSWD: ALL' > /etc/sudoers.d/dev
   chmod 0440 /etc/sudoers.d/dev
   passwd dev
   ```

2. Become dev, in the same session, and install mise:

   ```sh
   su - dev
   curl -fsSL https://mise.run | sh
   ```

3. Run the bootstrap. Right after the packages, it names the machine
   `kurtis-ubuntu-vps` and signs in to Tailscale, with Tailscale SSH, as
   `tag:hub`: open the link it prints, or scan its QR code with a phone. chsh
   asks for dev's password.

   ```sh
   ~/.local/bin/mise bootstrap --adopt seven7thirty3five5/bootstrap -E ubuntu-vps --save-env
   ```

   Once Tailscale is signed in, the run masks OpenSSH, deletes root's SSH key
   and closes the firewall to everything but Tailscale. If the sign-in fails,
   it stops before any of that.

4. Keep this session open, and log in from the Mac over Tailscale SSH. Then go
   through [the sign-ins](#sign-ins) there, where fish is your shell.

   ```sh
   ssh dev@kurtis-ubuntu-vps
   ```

   The run leaves the session it ran in connected. If Tailscale SSH doesn't let
   you in, fix the tailnet policy while you still have that session; once it's
   closed, the provider's web console is the only other way in.

## Sign-ins

Sign-ins wait for you, and git's name and email stay out of this repository,
so these steps are by hand. On each machine, in a new terminal:

- [ ] **GitHub**, for gh and for git. mise has already set git to push and pull
  over HTTPS with gh's sign-in, so no machine needs an SSH key for GitHub.
  When gh offers to authenticate Git with your GitHub credentials, answer no:
  that would point git at one gh version, until the next `mise bootstrap`
  puts mise's helper back.

  ```sh
  gh auth login --hostname github.com --git-protocol https --web --scopes workflow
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
  first, then mise, this repository, the packages and tools it declares, the
  gh extensions, and herdr-core. Each machine's `[tasks.update]` lists its
  steps. The pull is a fast-forward only: when your commits and GitHub's have
  diverged, it stops for you to sort them out. In a project with its own
  `update` task, that one runs instead, so run this one from `~`.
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
├── conf.d/shared.toml       # every machine: tools, environment, dotfiles, login shell, git's GitHub sign-in
├── config.mac-mini.toml     # Homebrew packages and apps, the update task
├── config.omarchy-vm.toml   # pacman packages, Rex, herdr-core, Tailscale, a firewall rule, the update task
├── config.ubuntu-vps.toml   # apt and its sources, Tailscale's sign-in, OpenSSH off, the firewall, herdr-core, the update task
├── dotfiles/shared/         # linked into ~ on every machine, file by file
├── AGENTS.md                # for coding agents working here (CLAUDE.md points to it)
└── .github/workflows/ci.yml # one lint job
```

Each machine also has files Git ignores: `config.toml`, which `mise use -g`
writes, `miserc.local.toml`, which names the machine, and any
`config.local.toml` you add.

## Recovery on the VPS

- **Tailscale SSH doesn't let you in:** use the first run's session, if it's
  still open, or the provider's web console, where you log in as `dev` with
  your password. `tailscale status` shows what's wrong, and this signs the
  machine in again:

  ```sh
  sudo tailscale up --ssh --hostname=kurtis-ubuntu-vps --advertise-tags=tag:hub --force-reauth
  ```

- **Apply the config again:** as dev, `mise bootstrap`.

## Notes

- **Rex** and **Try Omarchy** aren't Homebrew casks yet, so the Mac's config
  can't install them: install them from their own sites. Once they are casks,
  they go in `config.mac-mini.toml`.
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
