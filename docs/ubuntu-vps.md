# ubuntu-vps

`kurtis-ubuntu-vps`, a headless Ubuntu 26.04 dev machine that is reached only
over Tailscale. Its config is
[`config.ubuntu-vps.toml`](../config.ubuntu-vps.toml), applied on top of
[`conf.d/shared.toml`](../conf.d/shared.toml), which every machine shares.
[README.md](../README.md) explains how the repository works, and the order to
set up the machines in.

- [What it gets](#what-it-gets)
- [Set it up](#set-it-up)
- [Connect to it](#connect-to-it)
- [Keep it up to date](#keep-it-up-to-date)
- [Change it](#change-it)
- [Check on it](#check-on-it)
- [Recover it](#recover-it)
- [Rebuild or retire it](#rebuild-or-retire-it)
- [Notes](#notes)

## What it gets

- **From mise:**
  [every machine's tools and skills](../README.md#what-every-machine-gets).
- **From apt:** fish 4 (the login shell, from the fish project's PPA), git,
  build-essential, unzip, ufw and unattended-upgrades, which installs
  Ubuntu's security updates every day.
- **From their own install scripts:** Tailscale, Rex, Docker and herdr-core,
  the Herdr server. The first three scripts add their app's apt repository,
  so apt keeps them up to date. Rex's services come installed but stopped.
  herdr-core's script puts it, and its short name `hc`, in `~/.local/bin`,
  and doesn't start it.
- **Docker**, running, with its Buildx and Compose plugins. dev is in the
  docker group, so `docker` needs no sudo. A container's ports are published
  on `127.0.0.1` unless you name another address, and its logs rotate, at
  about 100 MB: see [Notes](#notes).
- **Locked down to Tailscale:** OpenSSH is masked, ufw lets in only the
  tailnet (`tailscale0`) and Tailscale's UDP port 41641, and root's SSH key is
  deleted. You log in as `dev` over Tailscale SSH.
- **Higher file-watcher limits**, for editors, dev servers and test runners.
- **A 4 GiB swap file**, `/swapfile`, so a build or an agent that runs out of
  memory slows down instead of being killed.
- **Every machine's dotfiles:** the fish config and the coding agents' global
  AGENTS.md, linked from `dotfiles/shared/`.
- **gh's gh-dash and gh-stack extensions**, Pi's pi-web-access package, and
  git set to sign in to GitHub through gh.

## Set it up

The Mac comes first, set up with [its guide](mac-mini.md#set-it-up), since
you log in to the VPS from it in step 5. Then do the steps in order. Step 1
creates the server, 2 to 4 run mise, in the provider's SSH session or web
console, 5 checks the way in from the Mac, 6 closes the provider's session,
and 7 to 9 sign in.

### Create the server

1. Create the server at your provider, from its Ubuntu 26.04 image, and name
   it `kurtis-ubuntu-vps`. The provider makes that name the server's
   hostname, which Tailscale names the machine after in step 4.

### Run mise

2. Log in as root, over the provider's SSH or its web console, and create
   dev, with passwordless sudo and a password. The password logs you in on
   the provider's web console if Tailscale ever locks you out, so keep it in
   your password manager.

   ```sh
   useradd --create-home --shell /bin/bash dev
   echo 'dev ALL=(ALL:ALL) NOPASSWD: ALL' > /etc/sudoers.d/dev
   chmod 0440 /etc/sudoers.d/dev
   passwd dev
   ```

3. Become dev, in the same session, and install mise with
   [its installer](https://mise.jdx.dev/installing-mise.html), which puts it
   in `~/.local/bin`. Skip the line it suggests for activating mise: fish's
   config, which the next step links, activates it.

   ```sh
   su - dev
   curl -fsSL https://mise.run | sh
   ```

4. Run the bootstrap. mise isn't on `PATH` yet, so the command gives its full
   path. chsh asks for dev's password.

   ```sh
   ~/.local/bin/mise bootstrap --adopt seven7thirty3five5/bootstrap -E ubuntu-vps --save-env
   ```

   It installs Tailscale, Rex, Docker and herdr-core with their install
   scripts and the rest from apt, then signs in to Tailscale, with Tailscale
   SSH, as `tag:hub`. The sign-in waits for you: open the link it prints, on
   the Mac. If it says the tag is invalid or not permitted, add `tag:hub` to
   the tailnet policy, in the Tailscale admin console, and run the command
   again. Once Tailscale is signed in, the run masks OpenSSH, deletes root's
   SSH key and closes the firewall to everything but Tailscale. If the
   sign-in fails, it stops before any of that. Then it links the dotfiles,
   makes fish dev's login shell, turns on swap and loads the file-watcher
   limits, installs the mise tools, gh among them, and sets git to sign in to
   GitHub through gh.

   If it stops because apt's lock is held, the image's own updates, which
   run in its first minutes, aren't done yet: wait a few minutes, then run
   the same command again. If it stops for another reason, fix what it
   reports and run the same command again. It reuses the clone, and every
   part of it is safe to repeat.

   Run the command as it stands. With `--only`, `--no-hooks` or
   `MISE_NO_HOOKS=1`, the sign-in doesn't run, but OpenSSH can still close.

### Check the way in

5. Keep the provider's session open, and from a terminal on the Mac, log in
   over Tailscale SSH. The first time, ssh asks whether to trust the VPS's
   key: answer yes.

   ```sh
   ssh dev@kurtis-ubuntu-vps
   ```

   The bootstrap leaves the session it ran in connected. If Tailscale SSH
   doesn't let you in, fix it while you still have that session:
   [Recover it](#recover-it) shows how. If Tailscale named the machine
   `kurtis-ubuntu-vps-1`, see [Notes](#notes).

6. Once you're in from the Mac, and only then, close the provider's session:
   type `exit` twice, once for dev and once for root. From now on, Tailscale
   SSH and the provider's web console are the only ways in.

### Sign in

Sign-ins wait for you, and git's name and email stay out of this repository,
so these steps are by hand. Run them in the session from step 5, where fish is
your shell. The VPS has no browser, so each sign-in prints a link or a code to
open on the Mac or another device.

7. Sign in to GitHub, for gh and for git:

   ```sh
   gh auth login --hostname github.com --git-protocol https --web --insecure-storage --scopes workflow
   ```

   It first asks whether to authenticate Git with your GitHub credentials:
   answer no. Step 4 already set git to sign in through gh, by way of mise,
   which finds gh after every upgrade. A yes, or `gh auth setup-git`, would
   point git at this gh version's path instead, until the next
   `mise bootstrap` sets it back. `--scopes workflow` lets git push changes
   to GitHub Actions workflows, which gh asks for on its own only after a
   yes. Then it shows a one-time code and a link: open the link on the Mac,
   and enter the code there. On the Mac and the VM, gh keeps its token in
   the system's keyring, but the VPS has none, so `--insecure-storage` has gh
   keep it in `~/.config/gh/hosts.yml`, without trying a keyring first. git
   now pushes and pulls over HTTPS with gh's sign-in, so the VPS needs no SSH
   key for GitHub.

8. Set git's name and email from your GitHub account, with its private
   noreply address. This needs step 7's sign-in.

   ```sh
   git config --global user.name "$(gh api user --jq '.name // .login')"
   git config --global user.email "$(gh api user --jq '"\(.id)+\(.login)@users.noreply.github.com"')"
   ```

9. Sign in to the coding agents:

   - **Claude Code:** `claude auth login`, then open the link it prints on
     the Mac.
   - **Codex:** with a device code. First turn on device code sign-in in
     ChatGPT's security settings, in a browser on the Mac, since Codex
     refuses it until then. Then run `codex login --device-auth`, open the
     link it prints, and enter its code.
   - **Antigravity:** run `agy`, choose Google OAuth, open the URL on the
     Mac, paste the code back, then type `/exit`. If it doesn't stay signed
     in, see [Notes](#notes).
   - **Pi:** run `pi`, type `/login`, pick a provider, and open its link on
     the Mac. If Pi asks, paste back the code the page shows, or the address
     the browser ends on. Then press Ctrl-D.

The VPS is ready.

## Connect to it

From any device in your tailnet that the tailnet policy lets in:

```sh
ssh dev@kurtis-ubuntu-vps
```

Tailscale SSH checks who you are through the tailnet, so there are no SSH keys
to manage. The VPS's other services, such as a dev server, are reachable from
the tailnet at `kurtis-ubuntu-vps` and from nowhere else. A container's ports
are the exception: see [Notes](#notes).

## Keep it up to date

Ubuntu's security updates install themselves every day. For everything else,
about once a week:

1. If you're in the middle of a change, finish it first.
   [Change it](#change-it) ends with this repository's checkout back on
   `main`, and on any other branch the update doesn't bring in GitHub's
   changes.

2. Run the update in a Herdr terminal rather than a plain `ssh` session.
   When apt upgrades Tailscale, it restarts tailscaled, which ends every
   Tailscale SSH session, and an update running in one stops partway. A
   Herdr terminal runs in herdr-core, on the VPS, so the update carries on,
   and Herdr reconnects to it. `update` is fish's abbreviation for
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
   or CLAUDE.md. If the update ran in a plain session that ended, apt may
   have stopped halfway through a package, and says dpkg was interrupted.
   Log in again, let dpkg finish, then run the update again:

   ```sh
   sudo dpkg --configure -a
   update
   ```

4. Reboot if the update ends by saying a reboot finishes it, or whenever
   `/var/run/reboot-required` exists:

   ```sh
   sudo reboot
   ```

   Running programs stop, herdr-core's terminals among them. Tailscale starts
   at boot, so after a minute `ssh dev@kurtis-ubuntu-vps` gets back in.

### What the update runs

`[tasks.update]` in `config.ubuntu-vps.toml`, in this order:

1. `apt-get update` and `apt-get full-upgrade`: every apt package, Tailscale,
   Rex and Docker included, and new kernels. Config files you changed are
   kept, without asking.
2. `mise bootstrap --self-update --update --upgrade --prune-dotfiles`: mise
   itself, then this repository (a fast-forward pull), then everything it
   declares: packages it lacks, every mise tool at its newest version, gh
   among them, every skill at its newest commit, links for new dotfiles, and
   no links for deleted ones.
3. `gh extension upgrade --all`: gh-dash and gh-stack.
4. `pi update --extensions`: Pi's packages, such as pi-web-access. A bare
   `pi update` would update Pi itself, which mise does.
5. `herdr-core update`: swaps in a new herdr-core while its terminals keep
   running.
6. A note to reboot, when an update needs it.

### What updates outside it

- **Ubuntu's security updates**, every day, from unattended-upgrades.
- **The coding agents** update only through mise: their own updaters are off.
- **A new Ubuntu release**, below.

### A new Ubuntu release

`mise run update` stays on 26.04, a long-term release that Ubuntu supports for
years. To move to the next one, in a Herdr terminal, as for the update, so a
session that ends can't stop it partway:

1. Check that the fish PPA, Tailscale, Rex and Docker publish packages for
   it.
2. Run `sudo do-release-upgrade`, and let it restart the VPS at the end. It
   turns off the repositories that aren't Ubuntu's: the fish PPA, and
   Tailscale's, Rex's and Docker's.
3. Log in again, and run `mise bootstrap`. It turns the fish PPA back on, and
   points it at the new release.
4. Run Tailscale's, Rex's and Docker's install scripts again, which do the
   same for their apps' repositories. `mise bootstrap` runs each one only
   when its app is missing, so this step is by hand:

   ```sh
   curl -fsSL https://tailscale.com/install.sh | sh
   curl -fsSL https://pkgs.superlogical.com/rex/install.sh | sh
   curl -fsSL https://get.docker.com | sh
   ```

5. Run `update`.

### When a sign-in stops working

None of the sign-ins expires on a schedule, and as a tagged machine, the VPS's
Tailscale key doesn't expire either. When one stops working, such as a
`git push` that asks for a password, check it, and sign in again with its
step from [Sign in](#sign-in):

```sh
gh auth status
claude auth status
codex login status
tailscale status
```

## Change it

Everything the VPS gets comes from this repository, a Git checkout at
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
   [apt packages](#apt-packages), [The firewall](#the-firewall) and
   [Dotfiles](#dotfiles) below show what to edit. A change for every machine
   goes in `conf.d/shared.toml`, and one for this VPS alone in
   `config.ubuntu-vps.toml`. [AGENTS.md](../AGENTS.md) has the rules a change
   follows, such as no email addresses or tokens in the repository.

3. Stage the change, see what applying it would do, then apply it to this
   VPS. Stage it first, because mise links only the dotfiles in Git's index.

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

Keep the hook that signs in to Tailscale ahead of the files, services and
firewall, as `config.ubuntu-vps.toml` has it: it's what keeps a run from
closing OpenSSH before Tailscale SSH works.

### Tools

- **Add:** a line in `[tools]`, such as `ripgrep = "latest"`. `mise registry`
  lists the names mise knows, and a tool outside its registry can come from
  GitHub releases, as fresh does (`"github:sinelaw/fresh"`).
- **Pin:** `"latest"` follows the newest release at every update. A version,
  such as `node = "24"`, keeps it to 24.x.
- **Remove:** delete its line. After step 3, `mise prune` deletes the
  versions no config uses any more.
- **Try one out**, without a change: `mise use -g <tool>` installs it on this
  VPS only, in `~/.config/mise/config.toml`, which Git ignores. And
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
`[skills]` in `conf.d/shared.toml`, and one only this VPS needs in
`config.ubuntu-vps.toml`. mise links each into `~/.agents/skills`, and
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
  this VPS only, in `~/.config/mise/config.toml`, which Git ignores.
- **Look:** `mise skills ls` lists them, with the commit each is at.
- **Not in `[skills]`:** worktrunk's two skills, which come with worktrunk.
  mise links every tool's own skills, and has no setting that leaves one
  tool's out.
- **If `mise bootstrap` stops at `~/.claude/skills`,** it's a folder from
  before, not the link. Move any skills of your own from it into
  `~/.agents/skills`, remove it with `rm -r ~/.claude/skills`, and run
  `mise bootstrap` again.

### apt packages

- **Add:** an `"apt:<package>"` line in `[bootstrap.packages]` in
  `config.ubuntu-vps.toml`. `apt search <name>` finds the name.
- **From another repository:** if the app has an install script, run it from
  the `pre-packages` hook in `config.ubuntu-vps.toml`, only when
  `command -v` doesn't find its command, as Tailscale, Rex, Docker and
  herdr-core are. For a PPA, a `[bootstrap.apt.sources.<name>]` table with
  its `ppa` is enough, as fish's is. Otherwise, the table names the
  repository's `uris` and `suites`, its `key`, and the key's `fingerprint`.
- **Remove:** delete the line. After step 3, `sudo apt remove <package>` and
  `sudo apt autoremove` uninstall it: mise doesn't uninstall what leaves the
  config.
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

### Files that stay on this VPS

Git ignores three files in `~/.config/mise`, which belong to this VPS alone:

- `miserc.local.toml` names the machine, so that `mise bootstrap` alone knows
  it's ubuntu-vps. Keep it.
- `config.toml` holds the tools you try out with `mise use -g`.
- `config.local.toml`, if you add one, holds settings that stay off GitHub.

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
- `free -h` shows memory and swap in use, and `swapon --show` the swap file.
- `git -C ~/.config/mise status` shows the branch this checkout is on, and
  changes you haven't committed.

## Recover it

**Tailscale SSH doesn't let you in:**

1. Get a shell another way: the first run's provider session, if it's still
   open, or the provider's web console, where you log in as `dev` with your
   password.
2. Run `tailscale status`, which shows what's wrong.
3. If the machine is signed out, sign it in again, and open the link it
   prints:

   ```sh
   sudo tailscale up --ssh --advertise-tags=tag:hub --force-reauth
   ```

4. If it's signed in but SSH still refuses you, check the tailnet policy, in
   the Tailscale admin console.

**An update failed partway:** fix what it reported and run `update` again.
Every step is safe to repeat. If apt says dpkg was interrupted, run
`sudo dpkg --configure -a` first.

**The config needs applying again,** such as after an edit by hand: as dev,
`mise bootstrap`.

## Rebuild or retire it

The repository holds everything but the sign-ins and git's name and email.

To set up a new VPS:

1. On the old VPS, if it still runs, check that everything is on GitHub:
   `git -C ~/.config/mise status` shows `main`, with nothing to commit.
   Otherwise, finish the change with [Change it](#change-it).
2. Remove the old VPS from the **Machines** page of the Tailscale admin
   console, so the new one can take the name `kurtis-ubuntu-vps`.
3. On the Mac, forget the old VPS's SSH key, which the new one doesn't have.
   Otherwise ssh refuses the new VPS, warning that its identification has
   changed.

   ```sh
   ssh-keygen -R kurtis-ubuntu-vps
   ```

4. Follow [Set it up](#set-it-up), from step 1. If the new VPS is a
   different server, delete the old one at the provider.

To retire the VPS for good:

1. Run `gh auth logout` on it.
2. Remove it from the **Machines** page of the Tailscale admin console.
3. Delete it at the provider.

If it's already gone, instead of step 1, revoke **GitHub CLI** under
**Applications → Authorized OAuth Apps** in GitHub's settings. That signs gh
out on every machine, so sign in to GitHub again on the ones you keep, with
the step from their guide's Set it up.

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
- Docker's default log driver, json-file, never rotates a container's logs,
  so `/etc/docker/daemon.json` sets the local driver, which keeps about
  100 MB per container, compressed. `docker logs` reads them as before. A
  container keeps the driver it was created with, so one created before the
  change keeps json-file until you create it again, such as with
  `docker compose up -d --force-recreate`.
- The Antigravity CLI keeps its Google sign-in in a desktop keyring. If it
  doesn't stay signed in over SSH, its docs offer a Gemini API key or a Google
  Cloud project instead.
- fish's Catppuccin Mocha theme colors the text only. For the background, set
  your terminal's own Catppuccin Mocha color scheme on the device you connect
  from.
