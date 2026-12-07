# mac-mini

The Mac mini, macOS on Apple Silicon. Its config is
[`config.mac-mini.toml`](../config.mac-mini.toml), applied on top of
[`conf.d/shared.toml`](../conf.d/shared.toml), which every machine shares.
[README.md](../README.md) explains how the repository works, and the order to
set up the machines in: this Mac comes first.

- [What it gets](#what-it-gets)
- [Set it up](#set-it-up)
- [Keep it up to date](#keep-it-up-to-date)
- [Change it](#change-it)
- [Check on it](#check-on-it)
- [Rebuild or retire it](#rebuild-or-retire-it)
- [Notes](#notes)

## What it gets

- **From mise:**
  [every machine's tools and skills](../README.md#what-every-machine-gets),
  plus mole (`mo`), which cleans up and optimizes macOS.
- **From Homebrew:** git, fish (the login shell), btop (which publishes no
  macOS builds for mise) and the apps: BetterDisplay, CodexBar, Docker
  Desktop, Ghostty, Herdr, Logi Options+, Rectangle, Stats, T3 Code,
  Tailscale and Vorssaint.
- **Always on:** it never sleeps on its own, it starts up again after a power
  failure, and Try Omarchy opens at login, to start the VM. [Notes](#notes)
  has what still waits for you after a power failure.
- **Open at login** as well: BetterDisplay, CodexBar, Rectangle, Stats and
  Tailscale.
- **Every machine's dotfiles:** the fish config and the coding agents' global
  AGENTS.md, linked from `dotfiles/shared/`.
- **gh's gh-dash and gh-stack extensions**, Pi's pi-web-access package, and
  git set to sign in to GitHub through gh.
- **By hand:** Rex and Try Omarchy, which aren't Homebrew casks yet, in step 4
  of [Set it up](#set-it-up), and SSH from your other devices, through Remote
  Login, in steps 12 and 13. Once Rex and Try Omarchy are casks, they go in
  `config.mac-mini.toml`.

## Set it up

Do the steps in order, in Terminal, as yourself. Steps 1 to 5 run mise, 6 to 8
finish what mise can't, 9 to 11 sign in, and 12 and 13 let your other devices
in over SSH.

### Run mise

1. If this Mac has had mise, fish or the coding agents before, move their
   configs aside: mise adopts only into a `~/.config/mise` that is missing or
   empty, and never links a dotfile over a file that's already there, such as
   an agent's own AGENTS.md or CLAUDE.md. The loop moves each one only if
   it's there, so on a new Mac it does nothing. [Dotfiles](#dotfiles) shows
   where the agents' instructions go now.

   ```sh
   for f in ~/.config/mise ~/.config/fish ~/.agents/AGENTS.md \
     ~/.claude/CLAUDE.md ~/.codex/AGENTS.md ~/.gemini/AGENTS.md \
     ~/.pi/agent/AGENTS.md; do
     test -e "$f" && mv "$f" "$f.old"
   done
   ```

2. Install Homebrew with [its installer](https://brew.sh). It asks for your
   password, and installs Apple's Command Line Tools first if they're
   missing.

   ```sh
   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
   ```

   Skip the **Next steps** the installer prints, which put Homebrew on zsh's
   `PATH`. mise doesn't need it there, since it looks for Homebrew in
   `/opt/homebrew`, and from step 8 on your shell is fish, whose config puts
   Homebrew on `PATH` itself.

3. Install mise with [its installer](https://mise.jdx.dev/installing-mise.html),
   which puts it in `~/.local/bin`. Skip the line it suggests for activating
   mise, for the same reason: fish's config activates it.

   ```sh
   curl -fsSL https://mise.run | sh
   ```

4. Install Rex and Try Omarchy from their own sites, into Applications. They
   aren't Homebrew casks yet, so mise can't install them, and the next step
   makes Try Omarchy a login item, which needs it there. Try Omarchy runs
   [omarchy-vm](omarchy-vm.md), which you set up after this Mac.

5. Run the bootstrap. It clones this repository to `~/.config/mise`, installs
   the Homebrew packages and apps, links the dotfiles, sets the power
   settings that keep the Mac on, adds the login items, makes fish your
   login shell, installs the mise tools, gh among them, and sets git to sign
   in to GitHub through gh. sudo and chsh ask for your password, maybe more
   than once, and mise asks before it changes the power settings and adds
   the login items: answer yes. mise isn't on this terminal's `PATH` yet, so
   the command gives its full path.

   ```sh
   ~/.local/bin/mise bootstrap --adopt seven7thirty3five5/bootstrap -E mac-mini --save-env
   ```

   If it stops partway, fix what it reports and run the same command again:
   it reuses the clone, and every part of it is safe to repeat. If it stops
   because it can't add a login item, check that the app is in Applications:
   Try Omarchy, from step 4, has to be at `/Applications/Try Omarchy.app`.

### Finish what mise can't

6. Open Tailscale from Applications, let macOS add its system extension and
   VPN configuration when it asks, then sign in from its icon in the menu
   bar. If you don't have a tailnet yet, signing in creates one.

7. Open Docker Desktop from Applications, accept its terms, and give it your
   password if it asks. Docker's engine runs inside the app, so `docker`
   works only while the app is running.

8. Log out of macOS and back in, then open a terminal. macOS hands apps the
   shell you had when you logged in, so until you log in again, a terminal
   can still start zsh. Now it starts fish, with starship's `❯` prompt and
   mise's tools. The login items open too: quit Try Omarchy until you set up
   [omarchy-vm](omarchy-vm.md). If an app shows up twice under Open at Login,
   in System Settings → General → Login Items & Extensions, turn off the
   app's own setting to open at login, and keep mise's.

### Sign in

Sign-ins wait for you, and git's name and email stay out of this repository,
so these steps are by hand. Run them in the new terminal.

9. Sign in to GitHub, for gh and for git:

   ```sh
   gh auth login --hostname github.com --git-protocol https --web --scopes workflow
   ```

   It first asks whether to authenticate Git with your GitHub credentials:
   answer no. Step 5 already set git to sign in through gh, by way of mise,
   which finds gh after every upgrade. A yes, or `gh auth setup-git`, would
   point git at this gh version's path instead, until the next
   `mise bootstrap` sets it back. `--scopes workflow` lets git push changes
   to GitHub Actions workflows, which gh asks for on its own only after a
   yes. Then it shows a one-time code: press Enter to open GitHub in your
   browser, and enter the code there. git now pushes and pulls over HTTPS
   with gh's sign-in, so the Mac needs no SSH key for GitHub.

10. Set git's name and email from your GitHub account, with its private
    noreply address. This needs step 9's sign-in.

    ```sh
    git config --global user.name "$(gh api user --jq '.name // .login')"
    git config --global user.email "$(gh api user --jq '"\(.id)+\(.login)@users.noreply.github.com"')"
    ```

11. Sign in to the coding agents:

    - **Claude Code:** `claude auth login`.
    - **Codex:** `codex login`.
    - **Antigravity:** run `agy`, choose Google OAuth, open the URL, paste the
      code back, then type `/exit`.
    - **Pi:** run `pi`, type `/login`, pick a provider and sign in, then
      press Ctrl-D.

### Let your other devices in

Unlike the VM and the VPS, the Mac doesn't run Tailscale SSH, since on a Mac
only Tailscale's open-source `tailscaled` can serve it, not the Tailscale app.
So your other devices reach the Mac over the tailnet with plain SSH, through
macOS's Remote Login, and log in with their SSH keys.

12. Turn on **Remote Login**, in System Settings → General → Sharing. mise
    has no setting for it.

13. Add the public key of each device you SSH in from to
    `~/.ssh/authorized_keys`. On a device with a terminal, `ssh-copy-id`
    adds its key for you: it asks for your Mac password once, and the first
    time, ssh asks whether to trust the Mac's key: answer yes. Use the name
    `tailscale status` shows for the Mac.

    ```sh
    ssh-copy-id <you>@<mac>
    ```

    For a device without it, such as a phone's SSH app, copy the device's
    public key, a line that starts with its type, such as `ssh-ed25519`, and
    add it here, on the Mac:

    ```sh
    mkdir -p ~/.ssh
    chmod 700 ~/.ssh
    echo '<public key>' >> ~/.ssh/authorized_keys
    chmod 600 ~/.ssh/authorized_keys
    ```

The Mac is ready. Next comes
[the tailnet policy](../README.md#the-tailnet-policy), which the VM and the
VPS need before they sign in to Tailscale.

## Keep it up to date

About once a week:

1. If you're in the middle of a change, finish it first.
   [Change it](#change-it) ends with this repository's checkout back on
   `main`, and on any other branch the update doesn't bring in GitHub's
   changes.

2. Run the update. `update` is fish's abbreviation for
   `mise -C ~ run update`, which runs it from your home directory: in a
   project that has its own `update` task, `mise run update` would run that
   one instead.

   ```sh
   update
   ```

3. If a step fails, the update stops there. Fix what it reports, and run
   `update` again: every step is safe to repeat.
   [When Git stops a push or an update](#when-git-stops-a-push-or-an-update)
   covers failures from this repository's pull, [Skills](#skills) a stop at
   `~/.claude/skills`, and [Dotfiles](#dotfiles) one at an agent's AGENTS.md
   or CLAUDE.md.

4. Install macOS's own updates, from System Settings → General → Software
   Update. `mise run update` leaves macOS alone.

### What the update runs

`[tasks.update]` in `config.mac-mini.toml`, in this order:

1. `brew update` and `brew upgrade`: Homebrew, its formulae and the apps. It
   runs without `--greedy`, so apps that update themselves, such as
   Tailscale and Docker Desktop, are left to do that, and Logi Options+ never
   runs its installer with sudo in the middle of an update.
2. `mise bootstrap --self-update --update --upgrade --prune-dotfiles`: mise
   itself, then this repository (a fast-forward pull), then everything it
   declares: Homebrew packages it lacks, every mise tool at its newest
   version, gh among them, every skill at its newest commit, the power
   settings and login items if something changed them, links for new
   dotfiles, and no links for deleted ones.
3. `gh extension upgrade --all`: gh-dash and gh-stack.
4. `pi update --extensions`: Pi's packages, such as pi-web-access. A bare
   `pi update` would update Pi itself, which mise does.
5. `herdr-core update`, once the Herdr app has installed herdr-core: it swaps
   in the new version while its terminals keep running.

### What updates outside it

- **macOS**, in step 4 above.
- **Apps that update themselves**, and Rex and Try Omarchy, which didn't come
  from Homebrew: from their own menus or prompts.
- **The coding agents** update only through mise: their own updaters are off.

### When a sign-in stops working

None of the sign-ins expires on a schedule but Tailscale's, below. When one
stops working, such as a `git push` that asks for a password, check it, and
sign in again with its step from [Sign in](#sign-in):

```sh
gh auth status
claude auth status
codex login status
```

Tailscale signs the Mac out after 180 days, its default for a device signed in
as a person, and its menu bar icon then asks you to sign in again. To keep
that from happening, choose **Disable key expiry** for the Mac on the
**Machines** page of the Tailscale admin console.

## Change it

Everything this Mac gets comes from this repository, a Git checkout at
`~/.config/mise`, so a change is an edit there. GitHub takes a change into
`main` only through a pull request, so each change goes on a branch first:

1. Start a branch from GitHub's latest `main`, named for the change, such as
   `add-ripgrep`. An edit you've already made, such as to a dotfile through
   its link in `~`, comes along to the branch.

   ```sh
   cd ~/.config/mise
   git switch main
   git pull --ff-only
   git switch -c add-ripgrep
   ```

2. Make the change. [Tools](#tools), [Skills](#skills),
   [Homebrew packages and apps](#homebrew-packages-and-apps) and
   [Dotfiles](#dotfiles) below show what to edit. A change for every machine
   goes in `conf.d/shared.toml`, and one for this Mac alone in
   `config.mac-mini.toml`. [AGENTS.md](../AGENTS.md) has the rules a change
   follows, such as no email addresses or tokens in the repository.

3. Stage the change, see what applying it would do, then apply it to this
   Mac. Stage it first, because mise links only the dotfiles in Git's index.

   ```sh
   git add -A
   mise bootstrap --dry-run
   mise bootstrap
   ```

4. Commit it, push the branch, and open a pull request:

   ```sh
   git commit -m "Add ripgrep"
   git push -u origin HEAD
   gh pr create --fill
   ```

5. Wait for CI's lint job to pass, then merge. The merge deletes the branch,
   here and on GitHub, and switches this checkout back to `main`, with the
   change in it.

   ```sh
   gh pr checks --watch
   gh pr merge --squash --delete-branch
   ```

   If `gh pr checks` says no checks were reported, CI hasn't started yet: run
   it again a few seconds later. If lint fails, fix what it reports, commit
   and `git push` again, then go back to `gh pr checks --watch`.

6. The other machines apply the change at their next `mise run update`. To
   apply it sooner, run `update` on each.

### Tools

- **Add:** a line in `[tools]`, such as `ripgrep = "latest"`. `mise registry`
  lists the names mise knows, and a tool outside its registry can come from
  GitHub releases, as fresh does (`"github:sinelaw/fresh"`).
- **Pin:** `"latest"` follows the newest release at every update. A version,
  such as `node = "24"`, keeps it to 24.x.
- **Remove:** delete its line. After step 3, `mise prune` deletes the
  versions no config uses any more.
- **Try one out**, without a change: `mise use -g <tool>` installs it on this
  Mac only, in `~/.config/mise/config.toml`, which Git ignores. And
  `mise exec <tool> -- <command>` runs it once, without adding it to any
  config.
- **Look:** `mise ls` lists what's installed and which config asked for it,
  and `mise outdated` what the next update would upgrade.
- **Pi's packages and gh's extensions:** a line each in the `bootstrap` task
  in `conf.d/shared.toml`, which installs the ones that are missing, such as
  pi-web-access. To remove one, delete its line, and after step 3, uninstall
  it with `pi remove npm:<name>` or `gh extension remove <name>`.

### Skills

The coding agents' skills are the same on every machine, so they go in
`[skills]` in `conf.d/shared.toml`, and one only this Mac needs in
`config.mac-mini.toml`. mise links each into `~/.agents/skills`, and
`~/.claude/skills` is a link to that folder, so Claude Code reads the same
skills as the other agents.

- **Add one from GitHub:** a table that names its repository:

  ```toml
  [skills.<name>]
  source = "github:<owner>/<repo>"
  ```

  mise takes the folder `skills/<name>` from the default branch. `path`
  names another folder, and `ref` or `version` a branch, tag, commit or
  release. `mise skills add --path ~/.config/mise/conf.d/shared.toml <url>`
  writes the table from the URL of the skill's folder on GitHub.
- **Add your own:** put it in this repository's `skills/<name>/`, beside its
  `SKILL.md`, with `source = "path:~/.config/mise/skills/<name>"`. Its links
  lead into this checkout, so an edit to it is live.
- **Remove:** delete its table. Step 3's `mise bootstrap` removes its links.
- **Try one out**, without a change: `mise skills add -g <url>` adds it on
  this Mac only, in `~/.config/mise/config.toml`, which Git ignores.
- **Look:** `mise skills ls` lists them, with the commit each is at.
- **Not in `[skills]`:** worktrunk's two skills, which come with worktrunk.
  mise links every tool's own skills, and has no setting that leaves one
  tool's out.
- **If `mise bootstrap` stops at `~/.claude/skills`,** it's a folder from
  before, not the link. Move any skills of your own from it into
  `~/.agents/skills`, remove it with `rm -r ~/.claude/skills`, and run
  `mise bootstrap` again.

### Homebrew packages and apps

- **Add:** a `"brew:<formula>"` or `"brew-cask:<app>"` line in
  `[bootstrap.packages]` in `config.mac-mini.toml`. `brew search <name>`
  finds the name.
- **Remove:** delete the line. After step 3, `brew uninstall <name>`, or
  `brew uninstall --cask <name>` for an app, uninstalls it: mise doesn't
  uninstall what leaves the config.
- Something you `brew install` by hand stays on this Mac only, outside the
  config, and a rebuilt Mac won't have it. Add it to the config to keep it.

### Dotfiles

Every machine gets the same dotfiles, all declared in `conf.d/shared.toml`:
each file in `dotfiles/shared/`, and the agents' links into `~/.agents`. No
machine's config adds or leaves one out. What only one machine needs goes in
the file behind a check, as the fish config's lines for Homebrew and Omarchy
are, so it does nothing on the others.

- **Edit:** the files in `~/.config/fish`, and `~/.agents/AGENTS.md`, are
  links into `dotfiles/shared/`, so an edit there is an edit to this
  repository, and takes effect at once. The steps above make it a change.
- **Add:** put the file in `dotfiles/shared/` at its path under `~`. Step 3
  stages it and links it. mise never links over a file that's already there,
  so move an existing one aside first.
- **Remove:** `git rm` it. In step 3, run `mise bootstrap --prune-dotfiles`
  instead of `mise bootstrap`, which removes its link here as well. The other
  machines' links go at their next `mise run update`.
- **The coding agents' global AGENTS.md** is `~/.agents/AGENTS.md`, from
  `dotfiles/shared/.agents/AGENTS.md`: the instructions every agent follows,
  in every project. Each agent reads only its own global file, so
  `[dotfiles]` in `conf.d/shared.toml` makes each of those a link to it:
  `~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md`, `~/.gemini/AGENTS.md`
  (Antigravity's) and `~/.pi/agent/AGENTS.md`. A new agent's file gets a
  line there too.
- **If `mise bootstrap` stops at one of the agents' files,** it's a file from
  before, not the link. Rename it, such as with
  `mv ~/.codex/AGENTS.md ~/.codex/AGENTS.md.old`, and run `mise bootstrap`
  again. Then copy what you want to keep from it into `~/.agents/AGENTS.md`,
  and make that a change with the steps above.

### When Git stops a push or an update

- **`git push` says changes must be made through a pull request, or the
  update says it's not possible to fast-forward:** `main` here has a commit
  that GitHub's doesn't, made on `main` instead of a branch. Move it to a
  branch, put `main` back where GitHub has it, push the branch and open the
  pull request, then go on with step 5 of [Change it](#change-it):

  ```sh
  cd ~/.config/mise
  git switch -c add-ripgrep
  git branch -f main origin/main
  git push -u origin HEAD
  gh pr create --fill
  ```

- **The update says no such ref was fetched, or doesn't bring in a change
  merged on GitHub:** the checkout is still on a branch whose pull request
  was merged on github.com, which deleted the branch there. Go back to
  `main`, delete the branch here too, and run the update again:

  ```sh
  git -C ~/.config/mise switch main
  git -C ~/.config/mise branch -D add-ripgrep
  ```

- **The update says your local changes would be overwritten:** a file you've
  edited here, and not committed, changed on GitHub too. Set your edit
  aside, update, then bring it back:

  ```sh
  git -C ~/.config/mise stash
  update
  git -C ~/.config/mise stash pop
  ```

### Files that stay on this Mac

Git ignores three files in `~/.config/mise`, which belong to this Mac alone:

- `miserc.local.toml` names the machine, so that `mise bootstrap` alone knows
  it's mac-mini. Keep it.
- `config.toml` holds the tools you try out with `mise use -g`.
- `config.local.toml`, if you add one, holds settings that stay off GitHub.

## Check on it

- `mise bootstrap --dry-run` shows what a run would still change. When it
  plans nothing, the Mac matches the config.
- `mise bootstrap status` shows the state of each part, such as packages,
  power settings, login items, dotfiles and tools.
- `mise doctor` and `brew doctor` run mise's and Homebrew's own checks.
- `git -C ~/.config/mise status` shows the branch this checkout is on, and
  changes you haven't committed.

## Rebuild or retire it

The repository holds everything but the sign-ins and git's name and email.

To set up a new or wiped Mac:

1. On the old Mac, if it still runs, check that everything is on GitHub:
   `git -C ~/.config/mise status` shows `main`, with nothing to commit.
   Otherwise, finish the change with [Change it](#change-it).
2. Remove the old Mac from the **Machines** page of the Tailscale admin
   console.
3. On each device that SSHes in to the Mac, forget the old Mac's SSH key,
   which the new one doesn't have: `ssh-keygen -R <mac>`, with the name you
   log in to. Otherwise ssh refuses the new Mac, warning that its
   identification has changed.
4. Follow [Set it up](#set-it-up) on the new Mac, from step 1. Its steps 12
   and 13 let your devices in again.

To retire the Mac for good:

1. Run `gh auth logout` on it.
2. Remove it from the **Machines** page of the Tailscale admin console.

If it's already gone, instead of step 1, revoke **GitHub CLI** under
**Applications → Authorized OAuth Apps** in GitHub's settings. That signs gh
out on every machine, so sign in to GitHub again on the ones you keep, with
the step from their guide's Set it up.

## Notes

- After a power failure, the Mac starts up again by itself, but waits at the
  login window, and so do the apps that run as you. Once you log in, the login
  items open, and Try Omarchy starts the VM, as its Skip launcher setting has
  it do. Docker Desktop opens too if its own setting to start when you sign in
  is on. With FileVault on, Tailscale waits as well, since the disk unlocks
  only with your password. macOS 26 can unlock it over SSH, with Remote Login
  on (step 12), but only from the same network, since Tailscale isn't running
  yet. A Mac that comes back with nobody there needs FileVault off and
  automatic login on, which leaves its disk readable by whoever has the Mac.
  This config leaves that choice to you.
- fish's Catppuccin Mocha theme colors the text only. For the background,
  give Ghostty its Catppuccin Mocha theme too.
