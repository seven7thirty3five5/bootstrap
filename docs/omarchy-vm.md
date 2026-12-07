# omarchy-vm

Omarchy, Arch Linux with the Hyprland desktop, in a Try Omarchy virtual
machine on the Mac mini. Its config is
[`config.omarchy-vm.toml`](../config.omarchy-vm.toml), applied on top of
[`conf.d/shared.toml`](../conf.d/shared.toml), which every machine shares.
[README.md](../README.md) explains how the repository works, and the order to
set up the machines in.

- [What it gets](#what-it-gets)
- [Set it up](#set-it-up)
- [Keep it up to date](#keep-it-up-to-date)
- [Change it](#change-it)
- [Check on it](#check-on-it)
- [Rebuild or retire it](#rebuild-or-retire-it)
- [Notes](#notes)

## What it gets

Omarchy owns the system and its desktop configs, and this config only adds to
them:

- **From mise:**
  [every machine's tools and skills](../README.md#what-every-machine-gets).
- **From pacman:** fish (the login shell), git and Tailscale, with tailscaled
  running. Docker comes with Omarchy, which installs and starts it.
- **From their own install scripts:** Rex and herdr-core, the Herdr server.
  Rex's adds Rex's pacman repository, so `omarchy-update` keeps Rex up to
  date, and its services come installed but stopped. herdr-core's puts it,
  and its short name `hc`, in `~/.local/bin`, and doesn't start it.
- **A firewall rule** that lets tailnet traffic in, such as a dev server here
  that the Mac opens. Omarchy's own rules stay as they are.
- **Every machine's dotfiles:** the fish config and the coding agents' global
  AGENTS.md, linked from `dotfiles/shared/`.
- **gh's gh-dash and gh-stack extensions**, Pi's pi-web-access package, and
  git set to sign in to GitHub through gh.

## Set it up

Two things come first: the Mac, set up with [its guide](mac-mini.md#set-it-up),
which installs Try Omarchy, and
[the tailnet policy](../README.md#the-tailnet-policy), which has to allow
`tag:vm` by step 7. Then do the steps in order, in the VM, as yourself. Steps
1 to 5 run mise, 6 to 9 finish what mise can't, and 10 to 12 sign in.

### Run mise

1. In Try Omarchy, on the Mac, create the VM, and turn on Skip launcher. The
   Mac opens Try Omarchy at login, and with Skip launcher on, the app starts
   the VM at once, with the settings you chose, instead of waiting in its
   launcher. Hold Option as it opens to see the launcher again. Then go
   through Omarchy's setup, and open a terminal in Omarchy.

2. If `~/.config/mise`, `~/.config/fish` or a coding agent's own AGENTS.md
   or CLAUDE.md is there, move it aside: mise adopts only into a
   `~/.config/mise` that is missing or empty, and never links a dotfile over
   a file that's already there. The loop moves each one only if it's there.
   [Dotfiles](#dotfiles) shows where the agents' instructions go now.

   ```sh
   for f in ~/.config/mise ~/.config/fish ~/.agents/AGENTS.md \
     ~/.claude/CLAUDE.md ~/.codex/AGENTS.md ~/.gemini/AGENTS.md \
     ~/.pi/agent/AGENTS.md; do
     test -e "$f" && mv "$f" "$f.old"
   done
   ```

3. Update Omarchy, and answer yes when it asks. Omarchy's mise is a pacman
   package, and the config needs a recent mise, its `min_version`, which an
   Omarchy that hasn't updated lately may not have. A mise that is new
   enough for `min_version`'s `hard` version but not its `soft` one still
   runs, with a warning, and leaves out what it doesn't know yet, such as
   the skills, until pacman brings a newer one.

   ```sh
   omarchy-update
   ```

4. Restart the VM with `sudo reboot`, unless `omarchy-update` just did, and
   open a terminal again. The update usually brings a new kernel, and until
   the VM restarts, Arch can't load a kernel module that isn't loaded yet,
   such as the one Tailscale needs in step 5.

5. Run the bootstrap. It clones this repository to `~/.config/mise`, installs
   Rex and herdr-core with their install scripts, then the pacman packages,
   starts Tailscale, lets the tailnet through the firewall, links the
   dotfiles, makes fish your login shell, installs the mise tools, gh among
   them, and sets git to sign in to GitHub through gh. sudo and chsh ask for
   your password.

   ```sh
   mise bootstrap --adopt seven7thirty3five5/bootstrap -E omarchy-vm --save-env
   ```

   If it stops partway, fix what it reports and run the same command again:
   it reuses the clone, and every part of it is safe to repeat.

### Finish what mise can't

6. Switch Omarchy to its Catppuccin theme, which uses the same Mocha colors
   as fish's theme:

   ```sh
   omarchy-theme-set catppuccin
   ```

7. Sign in to Tailscale, with Tailscale SSH, as `tag:vm`. It prints a link:
   open it, in the VM or on the Mac, and sign in to add the VM to your
   tailnet. If it says the tag is invalid or not permitted, the tailnet
   policy doesn't have `tag:vm` yet.

   ```sh
   sudo tailscale up --ssh --advertise-tags=tag:vm
   ```

8. Restart the VM again, with `sudo reboot`, then open a terminal. The
   desktop hands its terminals the shell you had when it logged you in, so
   until it restarts, a terminal still starts bash. Now it starts fish, with
   starship's `❯` prompt and mise's tools.

9. Check that the Mac gets in over Tailscale SSH: in a terminal on the Mac,
   log in with your account on the VM, at the name `tailscale status` shows
   for the VM. The first time, ssh asks whether to trust the VM's key:
   answer yes.

   ```sh
   ssh <you>@<name>
   ```

### Sign in

Sign-ins wait for you, and git's name and email stay out of this repository,
so these steps are by hand. Run them in a terminal in the VM.

10. Sign in to GitHub, for gh and for git:

    ```sh
    gh auth login --hostname github.com --git-protocol https --web --scopes workflow
    ```

    It first asks whether to authenticate Git with your GitHub credentials:
    answer no. Step 5 already set git to sign in through gh, by way of mise,
    which finds gh after every upgrade. A yes, or `gh auth setup-git`, would
    point git at this gh version's path instead, until the next
    `mise bootstrap` sets it back. `--scopes workflow` lets git push changes
    to GitHub Actions workflows, which gh asks for on its own only after a
    yes. Then it shows a one-time code: press Enter to open GitHub in the
    VM's browser, and enter the code there. git now pushes and pulls over
    HTTPS with gh's sign-in, so the VM needs no SSH key for GitHub.

11. Set git's name and email from your GitHub account, with its private
    noreply address. This needs step 10's sign-in.

    ```sh
    git config --global user.name "$(gh api user --jq '.name // .login')"
    git config --global user.email "$(gh api user --jq '"\(.id)+\(.login)@users.noreply.github.com"')"
    ```

12. Sign in to the coding agents:

    - **Claude Code:** `claude auth login`.
    - **Codex:** `codex login`.
    - **Antigravity:** run `agy`, choose Google OAuth, open the URL, paste the
      code back, then type `/exit`.
    - **Pi:** run `pi`, type `/login`, pick a provider and sign in, then
      press Ctrl-D.

The VM is ready.

## Keep it up to date

About once a week, in the VM's terminal or over Tailscale SSH from the Mac:

1. If you're in the middle of a change, finish it first.
   [Change it](#change-it) ends with this repository's checkout back on
   `main`, and on any other branch the update can't pull GitHub's changes.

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

4. If the update upgraded `linux`, the kernel, restart the VM with
   `sudo reboot`. Until then, Arch can't load a kernel module that isn't
   loaded yet.

**Never upgrade only some of the packages.** Arch doesn't support it, so on
this machine don't run `mise bootstrap --update`, `mise bootstrap --upgrade`,
`mise bootstrap packages upgrade` or `sudo pacman -Sy <package>`. Each
refreshes pacman's package lists and then upgrades only a few packages.
`omarchy-update`, the update's first step, upgrades everything together.

**If an update breaks the VM**, roll back to the snapshot `omarchy-update`
took, from the boot menu.

### What the update runs

`[tasks.update]` in `config.omarchy-vm.toml`, in this order:

1. `omarchy-update`: the whole system at once, as Arch requires. That's
   Omarchy, every pacman package (mise, Tailscale, Docker and Rex among
   them) and Omarchy's migrations. It takes a snapshot first.
2. `git pull --ff-only` in `~/.config/mise`: this repository.
3. `mise upgrade`: every mise tool at its newest version, gh among them, and
   every skill at its newest commit.
4. `mise bootstrap --prune-dotfiles`: anything the config declares that the
   VM lacks, links for new dotfiles, and no links for deleted ones.
5. `gh extension upgrade --all`: gh-dash and gh-stack.
6. `pi update --extensions`: Pi's packages, such as pi-web-access. A bare
   `pi update` would update Pi itself, which mise does.
7. `herdr-core update`: swaps in a new herdr-core while its terminals keep
   running.

### What updates outside it

- **Try Omarchy**, the app on the Mac that runs this VM: from its own
  prompts.
- **The coding agents** update only through mise: their own updaters are off.

### When a sign-in stops working

None of the sign-ins expires on a schedule, and as a tagged machine, the VM's
Tailscale key doesn't expire either. When one stops working, such as a
`git push` that asks for a password, check it, and sign in again with its
step from [Sign in](#sign-in), or step 7 for Tailscale:

```sh
gh auth status
claude auth status
codex login status
tailscale status
```

## Change it

Everything this config adds comes from this repository, a Git checkout at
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
   [pacman packages](#pacman-packages) and [Dotfiles](#dotfiles) below show
   what to edit. A change for every machine goes in `conf.d/shared.toml`, and
   one for this VM alone in `config.omarchy-vm.toml`.
   [AGENTS.md](../AGENTS.md) has the rules a change follows, such as no email
   addresses or tokens in the repository.

3. Stage the change, see what applying it would do, then apply it to this
   VM. Stage it first, because mise links only the dotfiles in Git's index.
   If the change adds a pacman package, run `omarchy-update` before this
   step, as [pacman packages](#pacman-packages) explains.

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
  VM only, in `~/.config/mise/config.toml`, which Git ignores. And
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
`[skills]` in `conf.d/shared.toml`, and one only this VM needs in
`config.omarchy-vm.toml`. mise links each into `~/.agents/skills`, and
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
  this VM only, in `~/.config/mise/config.toml`, which Git ignores.
- **Look:** `mise skills ls` lists them, with the commit each is at.
- **Not in `[skills]`:** worktrunk's two skills, which come with worktrunk.
  mise links every tool's own skills, and has no setting that leaves one
  tool's out.
- **If `mise bootstrap` stops at `~/.claude/skills`,** it's a folder from
  before, not the link. Move any skills of your own from it into
  `~/.agents/skills`, remove it with `rm -r ~/.claude/skills`, and run
  `mise bootstrap` again.

### pacman packages

- **Add:** a `"pacman:<package>"` line in `[bootstrap.packages]` in
  `config.omarchy-vm.toml`. Before step 3, run `omarchy-update`, so pacman's
  package lists are current: `mise bootstrap` installs from them as they
  are, without refreshing them. `pacman -Ss <name>` finds the name.
- **Remove:** delete the line. After step 3, `sudo pacman -Rns <package>`
  uninstalls it: mise doesn't uninstall what leaves the config.
- What you install from Omarchy's menu, or by hand, stays on this VM only,
  outside the config, and a rebuilt VM won't have it. Add it to the config to
  keep it.

### Omarchy itself

Omarchy's configs, such as Hyprland's in `~/.config/hypr`, its theme and its
own packages are Omarchy's, not this repository's. Change them with Omarchy's
menu and commands, as its manual describes.

`omarchy refresh pacman` and `omarchy channel set` rewrite pacman's config,
which drops Rex's repository, so `omarchy-update` stops upgrading Rex.
`mise bootstrap` runs Rex's install script only when Rex is missing, so run
it yourself afterwards to add the repository back:

```sh
curl -fsSL https://pkgs.superlogical.com/rex/install.sh | sh
```

### Dotfiles

Every machine gets the same dotfiles, all declared in `conf.d/shared.toml`:
each file in `dotfiles/shared/`, and the agents' links into `~/.agents`. No
machine's config adds or leaves one out. What only one machine needs goes in
the file behind a check, as the fish config's lines for Homebrew and Omarchy
are, so it does nothing on the others. Leave Omarchy's own configs out of
them.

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

- **The update says there is no tracking information for the current
  branch, or no such ref was fetched:** the checkout is on a change's
  branch, not `main`. If the change isn't merged yet, finish it with
  [Change it](#change-it). If its pull request was merged on github.com,
  which deleted the branch there, go back to `main`, delete the branch here
  too, and run the update again:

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

### Files that stay on this VM

Git ignores three files in `~/.config/mise`, which belong to this VM alone:

- `miserc.local.toml` names the machine, so that `mise bootstrap` alone knows
  it's omarchy-vm. Keep it.
- `config.toml` holds the tools you try out with `mise use -g`.
- `config.local.toml`, if you add one, holds settings that stay off GitHub.

## Check on it

- `mise bootstrap --dry-run` shows what a run would still change. When it
  plans nothing, the VM matches the config.
- `mise bootstrap status` shows the state of each part, such as packages,
  services, the firewall, dotfiles and tools.
- `mise doctor` runs mise's own checks.
- `tailscale status` shows the tailnet as this VM sees it, and
  `sudo ufw status verbose` the firewall's rules.
- `git -C ~/.config/mise status` shows the branch this checkout is on, and
  changes you haven't committed.

## Rebuild or retire it

The repository holds everything but the sign-ins and git's name and email.

To set up a new VM:

1. On the old VM, if it still runs, check that everything is on GitHub:
   `git -C ~/.config/mise status` shows `main`, with nothing to commit.
   Otherwise, finish the change with [Change it](#change-it).
2. Remove the old VM from the **Machines** page of the Tailscale admin
   console, so the new one gets its name, not the name with `-1` added.
3. On the Mac, forget the old VM's SSH key, which the new one doesn't have:
   `ssh-keygen -R <name>`, with the name you log in to. Otherwise ssh refuses
   the new VM, warning that its identification has changed.
4. Follow [Set it up](#set-it-up) for the new VM, from step 1.

To retire the VM for good:

1. Run `gh auth logout` on it.
2. Remove it from the **Machines** page of the Tailscale admin console.

If it's already gone, instead of step 1, revoke **GitHub CLI** under
**Applications → Authorized OAuth Apps** in GitHub's settings. That signs gh
out on every machine, so sign in to GitHub again on the ones you keep, with
the step from their guide's Set it up.

## Notes

- Docker publishes container ports past ufw. Omarchy's ufw-docker rules block
  them from outside.
- fish's Catppuccin Mocha theme colors the text only. Omarchy's Catppuccin
  theme, from step 6, colors the terminal's background.
