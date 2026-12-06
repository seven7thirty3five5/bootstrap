# omarchy-vm

Omarchy, Arch Linux with the Hyprland desktop, in a Try Omarchy virtual
machine on the Mac mini. Its config is
[`config.omarchy-vm.toml`](../config.omarchy-vm.toml), applied on top of
[`conf.d/shared.toml`](../conf.d/shared.toml), which every machine shares.
[README.md](../README.md) explains how the repository works.

- [What it gets](#what-it-gets)
- [Set it up](#set-it-up)
- [Sign in](#sign-in)
- [Keep it up to date](#keep-it-up-to-date)
- [Change it](#change-it)
- [Check on it](#check-on-it)
- [Rebuild or retire it](#rebuild-or-retire-it)
- [Notes](#notes)

## What it gets

Omarchy owns the system and its desktop configs, and this config only adds to
them:

- **From mise:** [every machine's tools](../README.md#what-every-machine-gets).
- **From pacman:** fish (the login shell), git, Tailscale, and Docker with
  its Buildx and Compose plugins, with tailscaled and Docker running. Omarchy
  comes with Docker too; the config makes sure it stays.
- **Rex**, from its own pacman repository, which Rex's installer adds. Its
  services come installed but stopped.
- **herdr-core** (`hc`), the Herdr server, which its installer puts in
  `~/.local/bin`. The installer doesn't start it.
- **A firewall rule** that lets tailnet traffic in, such as a dev server here
  that the Mac opens. Omarchy's own rules stay as they are.
- **The fish config**, linked from `dotfiles/shared/`, and git's GitHub
  sign-in through gh.

## Set it up

The VM runs in Try Omarchy, on the Mac. Try Omarchy isn't a Homebrew cask yet,
so you install it by hand, as [the Mac's guide](mac-mini.md#set-it-up) shows.
The tailnet policy needs `tag:vm` first: see
[the tailnet policy](../README.md#the-tailnet-policy).

In Omarchy's terminal, as yourself. Omarchy ships mise as a pacman package.
mise adopts only into a `~/.config/mise` that is missing or empty, and never
links a dotfile over a file that is already there, so first move any older
`~/.config/mise` or `~/.config/fish` aside.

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

5. Open a new terminal, where fish is your shell, and [sign in](#sign-in).
   From the Mac, `ssh <you>@<name>` connects over Tailscale SSH, with your
   account on this VM and the name `tailscale status` shows for it.

## Sign in

Sign-ins wait for you, and git's name and email stay out of this repository,
so these steps are by hand, in a new terminal:

- [ ] **GitHub**, for gh and for git. mise has already set git to push and pull
  over HTTPS with gh's sign-in, so the VM needs no SSH key for GitHub. When gh
  offers to authenticate Git with your GitHub credentials, answer no: that
  would point git at one gh version, until the next `mise bootstrap` puts
  mise's helper back.

  ```sh
  gh auth login --hostname github.com --git-protocol https --web --scopes workflow
  ```

- [ ] **git's name and email**, from your GitHub account, with its private
  noreply address:

  ```sh
  git config --global user.name "$(gh api user --jq '.name // .login')"
  git config --global user.email "$(gh api user --jq '"\(.id)+\(.login)@users.noreply.github.com"')"
  ```

- [ ] **Claude Code:** `claude auth login`.
- [ ] **Codex:** `codex login`.
- [ ] **Antigravity:** run `agy`, choose Google OAuth, open the URL, paste the
  code back, then type `/exit`.
- [ ] **Pi:** run `pi`, type `/login`, pick a provider and sign in, then press
  Ctrl-D.

## Keep it up to date

About once a week, from `~`, in the VM's terminal or over Tailscale SSH:

```sh
mise run update
```

In a directory whose project has its own `update` task, that one runs instead,
which is why you run this one from `~`. It runs these steps, as
`[tasks.update]` in `config.omarchy-vm.toml` lists them:

1. `omarchy-update`: the whole system at once, as Arch requires. That's
   Omarchy, every pacman package (mise, Tailscale, Docker and Rex among them)
   and Omarchy's migrations. It takes a snapshot first.
2. `git pull --ff-only` in `~/.config/mise`: this repository.
3. `mise upgrade`: every mise tool, at its newest version.
4. `mise bootstrap --prune-dotfiles`: anything the config declares that the
   VM lacks, links for new dotfiles, and no links for deleted ones.
5. `gh extension upgrade --all`: gh-dash and gh-stack.
6. `herdr-core update`: swaps in a new herdr-core while its terminals keep
   running.

Each step stops the update if it fails. Fix what it reports, and run
`mise run update` again: every step is safe to repeat. When an update brings a
new kernel, restart the VM.

**Never upgrade only some of the packages.** Arch doesn't support it, so on
this machine don't run `mise bootstrap --update`, `mise bootstrap --upgrade`,
`mise bootstrap packages upgrade` or `sudo pacman -Sy <package>`. Each
refreshes pacman's package lists and then upgrades only a few packages.
`omarchy-update` upgrades everything together.

**If an update breaks the VM**, roll back to the snapshot `omarchy-update`
took, from the boot menu.

Outside `mise run update`:

- **Try Omarchy**, the app on the Mac that runs this VM: from its own prompts.
- **The coding agents:** their own updaters are off, because mise updates
  them with the other tools.

## Change it

Everything this config adds comes from this repository, which is a Git
checkout at `~/.config/mise`. So a change is an edit there, then:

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
change for every machine in `conf.d/shared.toml`, and one for this VM alone in
`config.omarchy-vm.toml`. [AGENTS.md](../AGENTS.md) has the rules a change
follows, such as no email addresses or tokens in the repository.

### Tools

- **Add:** a line in `[tools]`, such as `ripgrep = "latest"`, then
  `mise bootstrap`. `mise registry` lists the names mise knows, and a tool
  outside its registry can come from GitHub releases, as fresh does
  (`"github:sinelaw/fresh"`).
- **Pin:** `"latest"` follows the newest release at every update. A version,
  such as `node = "24"`, keeps it to 24.x.
- **Remove:** delete its line, then `mise prune`, which deletes the versions
  no config uses any more.
- **Try one out:** `mise use -g <tool>` installs it on this VM only, in
  `~/.config/mise/config.toml`, which Git ignores. And
  `mise exec <tool> -- <command>` runs it once, without adding it to any
  config.
- **Look:** `mise ls` lists what's installed and which config asked for it,
  and `mise outdated` what the next update would upgrade.

### pacman packages

- **Add:** a `"pacman:<package>"` line in `[bootstrap.packages]` in
  `config.omarchy-vm.toml`. Run `omarchy-update` first, so pacman's package
  lists are current, then `mise bootstrap`, which installs from those lists
  without refreshing them. `pacman -Ss <name>` finds the name.
- **Remove:** delete the line, then `sudo pacman -Rns <package>`. mise doesn't
  uninstall what leaves the config.
- What you install from Omarchy's menu, or by hand, stays on this VM only,
  outside the config, and a rebuilt VM won't have it. Add it to the config to
  keep it.

### Omarchy itself

Omarchy's configs, such as Hyprland's in `~/.config/hypr`, its theme and its
own packages are Omarchy's, not this repository's. Change them with Omarchy's
menu and commands, as its manual describes.

`omarchy refresh pacman` and `omarchy channel set` rewrite pacman's config,
which drops Rex's repository. The next `mise bootstrap` or `mise run update`
runs Rex's installer again, which adds it back.

### Dotfiles

- **Edit:** the files in `~/.config/fish` are links into `dotfiles/shared/`,
  so an edit there is already a change to the repository. Commit and push it.
- **Add:** put the file in `dotfiles/shared/` at its path under `~`, then
  `git add` it and run `mise bootstrap`. Only files Git knows about are
  linked, and mise never links over a file that's already there, so move an
  existing one aside first. Leave Omarchy's own configs out of it.
- **Remove:** `git rm` it, commit and push. `mise run update` removes its link.
- Every machine gets the same dotfiles. A file only this VM needs is a
  `[dotfiles]` entry in `config.omarchy-vm.toml`.

### This repository

- `mise run update` pulls with a fast-forward only. When your commits and
  GitHub's have diverged, it stops; sort them out, then run it again:

  ```sh
  git -C ~/.config/mise pull --rebase
  git -C ~/.config/mise push
  ```

- Git ignores three files that belong to this VM alone: `miserc.local.toml`,
  which names the machine, so that `mise bootstrap` alone knows it's
  omarchy-vm (keep it); `config.toml`, which `mise use -g` writes; and any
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
  plans nothing, the VM matches the config.
- `mise bootstrap status` shows the state of each part, such as packages,
  services, the firewall, dotfiles and tools.
- `mise doctor` runs mise's own checks.
- `tailscale status` shows the tailnet as this VM sees it, and
  `sudo ufw status verbose` the firewall's rules.
- `git -C ~/.config/mise status` shows changes you haven't committed.

## Rebuild or retire it

The repository holds everything but the sign-ins and git's name and email. To
set up a new VM, commit and push any changes on the old one, then follow
[Set it up](#set-it-up) and [Sign in](#sign-in) again. Remove the old machine
from the Tailscale admin console's **Machines** page first, or the new one gets
its name with `-1` added.

When the VM goes for good, run `gh auth logout` on it, and remove it from the
admin console. If it's already gone, revoke GitHub CLI under
**Applications → Authorized OAuth Apps** in GitHub's settings. That signs gh
out on every machine, so sign in again on the ones you keep.

## Notes

- Docker publishes container ports past ufw. Omarchy's ufw-docker rules block
  them from outside.
- fish's Catppuccin Mocha theme colors the text only. Omarchy's Catppuccin
  theme colors the terminal's background.
