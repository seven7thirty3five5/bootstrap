# mac-mini

The Mac mini, macOS on Apple Silicon. Its config is
[`config.mac-mini.toml`](../config.mac-mini.toml), applied on top of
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

- **From mise:** [every machine's tools](../README.md#what-every-machine-gets),
  plus mole (`mo`), which cleans up and optimizes macOS.
- **From Homebrew:** git, fish (the login shell), btop (which publishes no
  macOS builds for mise) and the apps: BetterDisplay, CodexBar, Docker
  Desktop, Ghostty, Herdr, Logi Options+, Rectangle, Stats, T3 Code,
  Tailscale and Vorssaint.
- **The fish config**, linked from `dotfiles/shared/`, and git's GitHub
  sign-in through gh.

Rex and Try Omarchy aren't Homebrew casks yet, so you install them by hand,
from their own sites, as [Set it up](#set-it-up) shows. Once they are casks,
they go in `config.mac-mini.toml`.

## Set it up

In a terminal on the Mac, as yourself. mise adopts only into a
`~/.config/mise` that is missing or empty, and never links a dotfile over a
file that is already there, so first move any older `~/.config/mise` or
`~/.config/fish` aside.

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

4. Sign in to Tailscale from its icon in the menu bar.

5. Open Docker Desktop once, from Applications, and accept its terms to
   finish its setup. Docker's engine runs inside it, so `docker` works while
   it's running.

6. Install Rex and Try Omarchy from their own sites, since they aren't
   Homebrew casks yet. Try Omarchy runs [omarchy-vm](omarchy-vm.md).

7. Open a new terminal window, where fish is your shell, and
   [sign in](#sign-in).

## Sign in

Sign-ins wait for you, and git's name and email stay out of this repository,
so these steps are by hand, in a new terminal:

- [ ] **GitHub**, for gh and for git. mise has already set git to push and pull
  over HTTPS with gh's sign-in, so the Mac needs no SSH key for GitHub. When gh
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

About once a week, from `~`:

```sh
mise run update
```

In a directory whose project has its own `update` task, that one runs instead,
which is why you run this one from `~`. It runs these steps, as
`[tasks.update]` in `config.mac-mini.toml` lists them:

1. `brew update` and `brew upgrade`: Homebrew, its formulae and the apps.
   Apps that update themselves, such as Tailscale and Docker Desktop, are
   left to do that.
2. `mise bootstrap --self-update --update --upgrade --prune-dotfiles`: mise
   itself, then this repository (a fast-forward pull), then everything it
   declares: Homebrew packages it lacks, every mise tool at its newest
   version, links for new dotfiles, and no links for deleted ones.
3. `gh extension upgrade --all`: gh-dash and gh-stack.
4. `hc update`: herdr-core, which the Herdr app installs. It swaps in the new
   version while its terminals keep running.

Each step stops the update if it fails. Fix what it reports, and run
`mise run update` again: every step is safe to repeat.

Outside `mise run update`:

- **macOS:** System Settings → General → Software Update.
- **Apps that update themselves**, and Rex and Try Omarchy, which didn't come
  from Homebrew: from their own menus or prompts.
- **The coding agents:** their own updaters are off, because mise updates
  them with the other tools.

## Change it

Everything this Mac gets comes from this repository, which is a Git checkout
at `~/.config/mise`. So a change is an edit there, then:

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
change for every machine in `conf.d/shared.toml`, and one for this Mac alone in
`config.mac-mini.toml`. [AGENTS.md](../AGENTS.md) has the rules a change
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
- **Try one out:** `mise use -g <tool>` installs it on this Mac only, in
  `~/.config/mise/config.toml`, which Git ignores. And
  `mise exec <tool> -- <command>` runs it once, without adding it to any
  config.
- **Look:** `mise ls` lists what's installed and which config asked for it,
  and `mise outdated` what the next update would upgrade.

### Homebrew packages and apps

- **Add:** a `"brew:<formula>"` or `"brew-cask:<app>"` line in
  `[bootstrap.packages]` in `config.mac-mini.toml`, then `mise bootstrap`.
  `brew search <name>` finds the name.
- **Remove:** delete the line, then `brew uninstall <name>`, or
  `brew uninstall --cask <name>` for an app. mise doesn't uninstall what
  leaves the config.
- Something you `brew install` by hand stays on this Mac only, outside the
  config, and a rebuilt Mac won't have it. Add it to the config to keep it.

### Dotfiles

- **Edit:** the files in `~/.config/fish` are links into `dotfiles/shared/`,
  so an edit there is already a change to the repository. Commit and push it.
- **Add:** put the file in `dotfiles/shared/` at its path under `~`, then
  `git add` it and run `mise bootstrap`. Only files Git knows about are
  linked, and mise never links over a file that's already there, so move an
  existing one aside first.
- **Remove:** `git rm` it, commit and push. `mise run update` removes its link.
- Every machine gets the same dotfiles. A file only this Mac needs is a
  `[dotfiles]` entry in `config.mac-mini.toml`.

### This repository

- `mise run update` pulls with a fast-forward only. When your commits and
  GitHub's have diverged, it stops; sort them out, then run it again:

  ```sh
  git -C ~/.config/mise pull --rebase
  git -C ~/.config/mise push
  ```

- Git ignores three files that belong to this Mac alone: `miserc.local.toml`,
  which names the machine, so that `mise bootstrap` alone knows it's mac-mini
  (keep it); `config.toml`, which `mise use -g` writes; and any
  `config.local.toml` you add for settings that stay off GitHub.

### Sign-ins

None of them needs renewing on a schedule. When one stops working, such as a
`git push` that asks for a password, check it, and sign in again with the
command from [Sign in](#sign-in):

```sh
gh auth status
claude auth status
codex login status
```

## Check on it

- `mise bootstrap --dry-run` shows what a run would still change. When it
  plans nothing, the Mac matches the config.
- `mise bootstrap status` shows the state of each part, such as packages,
  dotfiles and tools.
- `mise doctor` and `brew doctor` run mise's and Homebrew's own checks.
- `git -C ~/.config/mise status` shows changes you haven't committed.

## Rebuild or retire it

The repository holds everything but the sign-ins and git's name and email. To
set up a new or wiped Mac, commit and push any changes on the old one, then
follow [Set it up](#set-it-up) and [Sign in](#sign-in) again.

When a Mac leaves for good, run `gh auth logout` on it, and remove it from
the Tailscale admin console's **Machines** page. If it's already gone, revoke
GitHub CLI under **Applications → Authorized OAuth Apps** in GitHub's settings.
That signs gh out on every machine, so sign in again on the ones you keep.

## Notes

- fish's Catppuccin Mocha theme colors the text only. For the background,
  give Ghostty its Catppuccin Mocha theme too.
- `brew upgrade` runs without `--greedy`, so apps that update themselves are
  left alone, and Logi Options+ never runs its installer with sudo in the
  middle of an update.
