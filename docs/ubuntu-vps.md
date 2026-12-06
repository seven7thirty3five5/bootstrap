# ubuntu-vps

`kurtis-ubuntu-vps`, a headless Ubuntu 26.04 dev machine that is reached only
over Tailscale. Its config is
[`config.ubuntu-vps.toml`](../config.ubuntu-vps.toml), applied on top of
[`conf.d/shared.toml`](../conf.d/shared.toml), which every machine shares.
[README.md](../README.md) explains how the repository works.

- [What it gets](#what-it-gets)
- [Set it up](#set-it-up)
- [Sign in](#sign-in)
- [Connect to it](#connect-to-it)
- [Keep it up to date](#keep-it-up-to-date)
- [Change it](#change-it)
- [Check on it](#check-on-it)
- [Recover it](#recover-it)
- [Rebuild or retire it](#rebuild-or-retire-it)
- [Notes](#notes)

## What it gets

- **From mise:** [every machine's tools](../README.md#what-every-machine-gets).
- **From apt:** fish 4 (the login shell, from the fish project's PPA), gh
  (from GitHub's repository), git, build-essential, unzip, ufw and
  unattended-upgrades, which installs Ubuntu's security updates every day.
- **From their own install scripts:** Tailscale, Rex and Docker. Each script
  adds its app's apt repository, so apt keeps them up to date. Rex's services
  come installed but stopped.
- **Docker**, running, with its Buildx and Compose plugins. dev is in the
  docker group, so `docker` needs no sudo, and a container's ports are
  published on `127.0.0.1` unless you name another address: see
  [Notes](#notes).
- **herdr-core** (`hc`), the Herdr server, which its installer puts in
  `~/.local/bin`. The installer doesn't start it.
- **Locked down to Tailscale:** OpenSSH is masked, ufw lets in only the
  tailnet (`tailscale0`) and Tailscale's UDP port 41641, and root's SSH key is
  deleted. You log in as `dev` over Tailscale SSH.
- **Higher file-watcher limits**, for editors, dev servers and test runners,
  and a hostname that cloud-init no longer resets.
- **The fish config**, linked from `dotfiles/shared/`, and gh's gh-dash and
  gh-stack extensions.

## Set it up

The tailnet policy needs `tag:hub` first: see
[the tailnet policy](../README.md#the-tailnet-policy). Start from a fresh
Ubuntu 26.04 image. Over the provider's SSH, or its web console, as root:

1. Create dev, with passwordless sudo and a password. The password logs you in
   on the provider's web console if Tailscale ever locks you out, so keep it
   in your password manager.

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

3. Run the bootstrap. It installs Tailscale, Rex and Docker with their
   install scripts and the rest from apt, then names the machine
   `kurtis-ubuntu-vps` and signs in to Tailscale, with Tailscale SSH, as
   `tag:hub`: open the link it prints, or scan its QR code with a phone. chsh
   asks for dev's password.

   ```sh
   ~/.local/bin/mise bootstrap --adopt seven7thirty3five5/bootstrap -E ubuntu-vps --save-env
   ```

   Once Tailscale is signed in, the run masks OpenSSH, deletes root's SSH key
   and closes the firewall to everything but Tailscale. If the sign-in fails,
   it stops before any of that. Run it as it stands: with `--only`,
   `--no-hooks` or `MISE_NO_HOOKS=1`, the sign-in doesn't run, but OpenSSH can
   still close.

4. Keep this session open, and log in from the Mac over Tailscale SSH. Then
   [sign in](#sign-in) there, where fish is your shell.

   ```sh
   ssh dev@kurtis-ubuntu-vps
   ```

   The run leaves the session it ran in connected. If Tailscale SSH doesn't
   let you in, fix the tailnet policy while you still have that session; once
   it's closed, the provider's web console is the only other way in.

## Sign in

Sign-ins wait for you, and git's name and email stay out of this repository,
so these steps are by hand, logged in as dev. The VPS has no browser, so each
sign-in prints a link or a code to open on another device.

- [ ] **GitHub**, for gh and for git. Open the link it prints on any device.
  There is no keyring over SSH, so `--insecure-storage` keeps the token in
  `~/.config/gh/hosts.yml`. When gh asks whether to authenticate Git with
  your GitHub credentials, answer yes: git then pushes and pulls over HTTPS
  with gh's sign-in, so the VPS needs no SSH key for GitHub.

  ```sh
  gh auth login --hostname github.com --git-protocol https --web --insecure-storage
  ```

- [ ] **git's name and email**, from your GitHub account, with its private
  noreply address:

  ```sh
  git config --global user.name "$(gh api user --jq '.name // .login')"
  git config --global user.email "$(gh api user --jq '"\(.id)+\(.login)@users.noreply.github.com"')"
  ```

- [ ] **Claude Code:** `claude auth login`.
- [ ] **Codex:** `codex login --device-auth`, which works once device code
  sign-in is on in ChatGPT's security settings.
- [ ] **Antigravity:** run `agy`, choose Google OAuth, open the URL, paste the
  code back, then type `/exit`. If it doesn't stay signed in, see
  [Notes](#notes).
- [ ] **Pi:** run `pi`, type `/login`, pick a provider and sign in, then press
  Ctrl-D.

## Connect to it

From any device in your tailnet that the policy lets in:

```sh
ssh dev@kurtis-ubuntu-vps
```

Tailscale SSH checks who you are through the tailnet, so there are no SSH keys
to manage. The VPS's other services, such as a dev server, are reachable from
the tailnet at `kurtis-ubuntu-vps` and from nowhere else. A container's ports
are the exception: see [Notes](#notes).

## Keep it up to date

Ubuntu's security updates install themselves every day. For everything else,
about once a week, from `~`:

```sh
mise run update
```

In a directory whose project has its own `update` task, that one runs instead,
which is why you run this one from `~`. It runs these steps, as
`[tasks.update]` in `config.ubuntu-vps.toml` lists them:

1. `apt-get update` and `apt-get full-upgrade`: every apt package, gh,
   Tailscale, Rex and Docker included, and new kernels. Config files you
   changed are kept, without asking.
2. `mise bootstrap --self-update --update --upgrade --prune-dotfiles`: mise
   itself, then this repository (a fast-forward pull), then everything it
   declares: packages it lacks, every mise tool at its newest version, links
   for new dotfiles, and no links for deleted ones.
3. `gh extension upgrade --all`: gh-dash and gh-stack.
4. `herdr-core update`: swaps in a new herdr-core while its terminals keep
   running.
5. A note to reboot, when an update needs it.

Each step stops the update if it fails. Fix what it reports, and run
`mise run update` again: every step is safe to repeat.

**Reboot** when it says so, or when `/var/run/reboot-required` exists:

```sh
sudo reboot
```

Tailscale starts at boot, so after a minute `ssh dev@kurtis-ubuntu-vps` gets
back in. Running programs stop, herdr-core's terminals among them.

The coding agents' own updaters are off, because mise updates them with the
other tools.

**A new Ubuntu release** isn't something `mise run update` does. 26.04 is a
long-term release, supported for years. Before you move to the next one with
`do-release-upgrade`, check that the fish PPA, Tailscale, Rex and Docker
publish packages for it. The upgrade turns their repositories off, and
GitHub's for gh. Afterwards, `mise bootstrap` turns the fish PPA and GitHub's
repository back on, pointing the PPA at the new release, and running the
install scripts again does the same for the other three:

```sh
curl -fsSL https://tailscale.com/install.sh | sh
curl -fsSL https://pkgs.superlogical.com/rex/install.sh | sh
curl -fsSL https://get.docker.com | sh
```

## Change it

Everything the VPS gets comes from this repository, which is a Git checkout at
`~/.config/mise`. So a change is an edit there, then:

```sh
cd ~/.config/mise
mise bootstrap --dry-run
mise bootstrap
git add -A
git commit -m "Say what changed"
git push
```

The dry run shows what applying would change, and `mise bootstrap` applies it.
The other machines get the change at their next `mise run update`. Put a
change for every machine in `conf.d/shared.toml`, and one for this VPS alone in
`config.ubuntu-vps.toml`. [AGENTS.md](../AGENTS.md) has the rules a change
follows, such as no email addresses or tokens in the repository.

Keep the hook that signs in to Tailscale ahead of the files, services and
firewall, as `config.ubuntu-vps.toml` has it: it's what keeps a run from
closing OpenSSH before Tailscale SSH works.

### Tools

- **Add:** a line in `[tools]`, such as `ripgrep = "latest"`, then
  `mise bootstrap`. `mise registry` lists the names mise knows, and a tool
  outside its registry can come from GitHub releases, as fresh does
  (`"github:sinelaw/fresh"`).
- **Pin:** `"latest"` follows the newest release at every update. A version,
  such as `node = "24"`, keeps it to 24.x.
- **Remove:** delete its line, then `mise prune`, which deletes the versions
  no config uses any more.
- **Try one out:** `mise use -g <tool>` installs it on this VPS only, in
  `~/.config/mise/config.toml`, which Git ignores. And
  `mise exec <tool> -- <command>` runs it once, without adding it to any
  config.
- **Look:** `mise ls` lists what's installed and which config asked for it,
  and `mise outdated` what the next update would upgrade.

### apt packages

- **Add:** an `"apt:<package>"` line in `[bootstrap.packages]` in
  `config.ubuntu-vps.toml`, then `mise bootstrap`. `apt search <name>` finds
  the name.
- **From another repository:** if the app has an install script, run it from
  the `pre-packages` hook in `config.ubuntu-vps.toml`, only when the app is
  missing, as Tailscale, Rex and Docker are. For a PPA, a
  `[bootstrap.apt.sources.<name>]` table with its `ppa` is enough, as fish's
  is. Otherwise, the table names the repository, its key and the key's
  fingerprint, as gh's does.
- **Remove:** delete the line, then `sudo apt remove <package>` and
  `sudo apt autoremove`. mise doesn't uninstall what leaves the config.
- What you `apt install` by hand stays on this VPS only, outside the config,
  and a rebuilt VPS won't have it. Add it to the config to keep it.

### The firewall

The config's rules are the firewall's whole policy (`exclusive = true`), so a
rule you add with `ufw allow` disappears at the next `mise bootstrap`.
Everything on the tailnet already gets in. To open a port to the whole
internet, such as a public web server, add a rule to `config.ubuntu-vps.toml`:

```toml
[[bootstrap.linux.firewall.rules]]
name = "https"
port = 443
protocol = "tcp"
```

OpenSSH stays masked. Don't unmask it: Tailscale SSH and the provider's web
console are the ways in.

### Dotfiles

- **Edit:** the files in `~/.config/fish` are links into `dotfiles/shared/`,
  so an edit there is already a change to the repository. Commit and push it.
- **Add:** put the file in `dotfiles/shared/` at its path under `~`, then
  `git add` it and run `mise bootstrap`. Only files Git knows about are
  linked, and mise never links over a file that's already there, so move an
  existing one aside first.
- **Remove:** `git rm` it, commit and push. `mise run update` removes its link.
- Every machine gets the same dotfiles. A file only this VPS needs is a
  `[dotfiles]` entry in `config.ubuntu-vps.toml`.

### This repository

- `mise run update` pulls with a fast-forward only. When your commits and
  GitHub's have diverged, it stops; sort them out, then run it again:

  ```sh
  git -C ~/.config/mise pull --rebase
  git -C ~/.config/mise push
  ```

- Git ignores three files that belong to this VPS alone: `miserc.local.toml`,
  which names the machine, so that `mise bootstrap` alone knows it's
  ubuntu-vps (keep it); `config.toml`, which `mise use -g` writes; and any
  `config.local.toml` you add for settings that stay off GitHub.

### Sign-ins

None of them needs renewing on a schedule. Tagged machines' Tailscale keys
don't expire either. When a sign-in stops working, such as a `git push` that
asks for a password, check it, and sign in again with the command from
[Sign in](#sign-in):

```sh
gh auth status
claude auth status
codex login status
tailscale status
```

## Check on it

- `mise bootstrap --dry-run` shows what a run would still change. When it
  plans nothing, the VPS matches the config.
- `mise bootstrap status` shows the state of each part, such as packages,
  services, the firewall, dotfiles and tools.
- `mise doctor` runs mise's own checks.
- `tailscale status` shows the tailnet as the VPS sees it, and
  `sudo ufw status verbose` the firewall's rules.
- `duf` and `dust` show disk use. `sudo apt autoremove`, `mise prune`,
  `docker system prune` and `sudo journalctl --vacuum-time=4weeks` free space.
- `git -C ~/.config/mise status` shows changes you haven't committed.

## Recover it

- **Tailscale SSH doesn't let you in:** use the first run's session, if it's
  still open, or the provider's web console, where you log in as `dev` with
  your password. `tailscale status` shows what's wrong, and this signs the
  machine in again:

  ```sh
  sudo tailscale up --ssh --hostname=kurtis-ubuntu-vps --advertise-tags=tag:hub --force-reauth
  ```

  If it's signed in but SSH still refuses you, the tailnet policy is the
  likely cause: check its SSH rules in the admin console.
- **An update failed partway:** fix what it reported and run
  `mise run update` again. Every step is safe to repeat.
- **`apt-get update` fails on cli.github.com with NO_PUBKEY:** GitHub has a
  new key for gh's packages. Put its fingerprint, from
  [gh's install guide](https://github.com/cli/cli/blob/trunk/docs/install_linux.md#recommended-official),
  in `fingerprint` under `[bootstrap.apt.sources.github-cli]` in
  `config.ubuntu-vps.toml`. Then run `mise bootstrap`, which fetches the new
  key, and `mise run update` again. Commit and push the change.
- **The config needs applying again,** such as after an edit by hand: as dev,
  `mise bootstrap`.

## Rebuild or retire it

The repository holds everything but the sign-ins and git's name and email. To
rebuild, commit and push any changes on the old VPS, and remove it from the
Tailscale admin console's **Machines** page, so the new one can take the name
`kurtis-ubuntu-vps`. Then follow [Set it up](#set-it-up) and
[Sign in](#sign-in) on a fresh image.

When the VPS goes for good, run `gh auth logout` on it, remove it from the
admin console, and delete it at the provider. If it's already gone, revoke
GitHub CLI under **Applications → Authorized OAuth Apps** in GitHub's settings.
That signs gh out on every machine, so sign in again on the ones you keep.

## Notes

- If an older machine in your tailnet already has the name, Tailscale calls
  the VPS `kurtis-ubuntu-vps-1`. Remove the old machine in the admin console
  and rename this one; until then, connect to the name Tailscale gave it.
- Docker publishes a container's ports past ufw, so `/etc/docker/daemon.json`
  makes it publish them on `127.0.0.1` unless you name another address:
  `-p 8080:80` reaches the container from the VPS alone. To reach it from the
  tailnet, publish it on the VPS's tailnet address, such as
  `-p "$(tailscale ip -4)":8080:80`. An address of `0.0.0.0` publishes it to
  the whole internet.
- The Antigravity CLI keeps its Google sign-in in a desktop keyring. If it
  doesn't stay signed in over SSH, its docs offer a Gemini API key or a Google
  Cloud project instead.
- fish's Catppuccin Mocha theme colors the text only. For the background, set
  your terminal's own Catppuccin Mocha color scheme on the device you connect
  from.
