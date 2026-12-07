# ubuntu-vps

`kurtis-ubuntu-vps`, a headless Ubuntu 26.04 dev machine reached only over
Tailscale. Its config is [`config.ubuntu-vps.toml`](../config.ubuntu-vps.toml),
on top of [`conf.d/shared.toml`](../conf.d/shared.toml).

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

- [Every machine's tools, skills and
  dotfiles](../README.md#what-every-machine-gets).
- **From apt:** fish (from the fish project's PPA), git, build-essential,
  unzip, ufw and unattended-upgrades, which installs security updates daily.
- **From their install scripts:** Tailscale, Rex, Docker and herdr-core.
- **Docker**, without sudo. Containers' ports go on `127.0.0.1` unless you name
  an address, and their logs rotate.
- **Locked down to Tailscale:** OpenSSH is off, root's SSH key is gone, and the
  firewall lets in only the tailnet. You log in as `dev`, over Tailscale SSH.
- **4 GiB of swap**, and higher file-watcher limits.

## Set it up

Set up [the Mac](mac-mini.md#set-it-up) first.

### Run mise

1. Create the server at your provider, from its Ubuntu 26.04 image, and name
   it `kurtis-ubuntu-vps`.

2. Log in as root, over the provider's SSH or web console, and create dev,
   with passwordless sudo. Keep dev's password: it logs you in on the web
   console if Tailscale ever fails.

   ```sh
   useradd --create-home --shell /bin/bash dev
   echo 'dev ALL=(ALL:ALL) NOPASSWD: ALL' > /etc/sudoers.d/dev
   chmod 0440 /etc/sudoers.d/dev
   passwd dev
   ```

3. Become dev, and install mise:

   ```sh
   su - dev
   curl -fsSL https://mise.run | sh
   ```

4. Run the bootstrap as it stands: `--only` and `--no-hooks` skip the
   Tailscale sign-in, but can still close OpenSSH.

   ```sh
   ~/.local/bin/mise bootstrap --adopt seven7thirty3five5/bootstrap -E ubuntu-vps --save-env
   ```

   It waits for you to open Tailscale's sign-in link on the Mac. If it refuses
   the tag, add `tag:hub` to the tailnet policy in the Tailscale admin console,
   and run it again. Then it turns OpenSSH off and closes the firewall to all
   but Tailscale, leaving this session connected. chsh asks for dev's
   password.

   If apt's lock is held, the image is still updating itself: wait a few
   minutes, and run it again. If it stops for another reason, fix what it
   reports and run it again.

### Check the way in

5. Keep that session open, and log in from the Mac:

   ```sh
   ssh dev@kurtis-ubuntu-vps
   ```

   If you can't get in, fix it from the open session, with
   [Recover it](#recover-it).

6. Close the provider's session, with `exit` twice.

### Sign in

In the session from step 5. The VPS has no browser, so open each link on the
Mac.

7. Sign in to GitHub. When it asks whether to authenticate Git with your
   GitHub credentials, answer **no**: git already signs in through gh. The VPS
   has no keyring, so gh keeps its token in `~/.config/gh/hosts.yml`.

   ```sh
   gh auth login --hostname github.com --git-protocol https --web --insecure-storage --scopes workflow
   ```

8. Set git's name and email from your GitHub account:

   ```sh
   git config --global user.name "$(gh api user --jq '.name // .login')"
   git config --global user.email "$(gh api user --jq '"\(.id)+\(.login)@users.noreply.github.com"')"
   ```

9. Sign in to the coding agents:

   - **Claude Code:** `claude auth login`.
   - **Codex:** turn on device code sign-in in ChatGPT's security settings,
     then run `codex login --device-auth`.
   - **Antigravity:** run `agy`, choose Google OAuth, paste back the code,
     then type `/exit`.
   - **Pi:** run `pi` and type `/login`. Paste back the code, or the address
     the browser ends on, then press Ctrl-D.

## Connect to it

From any device in your tailnet:

```sh
ssh dev@kurtis-ubuntu-vps
```

Its services, such as a dev server, are reachable only from the tailnet.

## Keep it up to date

Security updates install themselves daily. About once a week, in a Herdr
terminal, run:

```sh
update
```

Use a Herdr terminal, not a plain `ssh` session: upgrading Tailscale ends SSH
sessions, but Herdr's terminals keep running.

It updates apt's packages, mise, this repository, every tool and skill, gh's
extensions, Pi's packages and herdr-core. If a step fails, fix it and run
`update` again; if apt says dpkg was interrupted, run
`sudo dpkg --configure -a` first. Finish a change first: on a branch, the
update doesn't bring in GitHub's `main`. When it says a reboot finishes the
update, run `sudo reboot`.

To move to a new Ubuntu release, in a Herdr terminal:

1. Once the fish PPA, Tailscale, Rex and Docker have packages for it, run
   `sudo do-release-upgrade`.
2. Run `mise bootstrap`, which turns the fish PPA back on.
3. Run the install scripts again, which turn their repositories back on:

   ```sh
   curl -fsSL https://tailscale.com/install.sh | sh
   curl -fsSL https://pkgs.superlogical.com/rex/install.sh | sh
   curl -fsSL https://get.docker.com | sh
   ```

4. Run `update`.

If a sign-in stops working, run its step from [Sign in](#sign-in) again.

## Change it

The repository is a Git checkout at `~/.config/mise`, and `main` takes pull
requests only. A coding agent can make a change for you: run `/dev-setup` in
it with what you want (`$dev-setup` in Codex, `/skill:dev-setup` in Pi). It
makes the branch, the change and the pull request, and tells you how to apply
it and merge it. To make one yourself:

1. Start a branch from GitHub's `main`:

   ```sh
   cd ~/.config/mise
   git switch main
   git pull --ff-only
   git switch -c add-ripgrep
   ```

2. Make the change. [What to edit](#what-to-edit) is below.

3. Stage it, since mise links only staged dotfiles, and apply it here:

   ```sh
   git add -A
   mise bootstrap
   ```

4. Commit, push and open a pull request:

   ```sh
   git commit -m "Add ripgrep"
   git push -u origin HEAD
   gh pr create --fill
   ```

5. Merge once CI passes, which switches the checkout back to `main`. If gh
   says no checks were reported, CI hasn't started yet: run it again.

   ```sh
   gh pr checks --watch && gh pr merge --squash --delete-branch
   ```

The other machines get the change at their next `update`.

### What to edit

- **Every machine:** `conf.d/shared.toml` and `dotfiles/shared/`. **This VPS
  only:** `config.ubuntu-vps.toml`.
- **Tools:** a line in `[tools]`, such as `ripgrep = "latest"`. After removing
  one, `mise prune` deletes it.
- **apt packages:** an `"apt:<package>"` line in `[bootstrap.packages]`. After
  removing one, `sudo apt remove` it.
- **An app from its install script:** a block in the `pre-packages` hook, like
  Tailscale's, which runs it only when `command -v` doesn't find the app.
- **Skills:** a `[skills.<name>]` table, with
  `source = "github:<owner>/<repo>"`.
- **gh's extensions and Pi's packages:** a line in the `bootstrap` task in
  `conf.d/shared.toml`.
- **Dotfiles:** files in `dotfiles/shared/`, at their path under `~`. After
  removing one, apply with `mise bootstrap --prune-dotfiles`.
- **Just this VPS, outside Git:** `mise use -g <tool>`.
- **The firewall:** the config's rules replace all others, so a `ufw allow`
  doesn't last. The tailnet already gets in. To open a port to the internet,
  add a rule:

  ```toml
  [[bootstrap.linux.firewall.rules]]
  name = "https"
  port = 443
  protocol = "tcp"
  ```

Don't unmask OpenSSH, and keep the hook that signs in to Tailscale ahead of
the files, services and firewall. [The dev-setup
skill](../skills/dev-setup/SKILL.md) has the rules a change follows.

## Check on it

- `mise bootstrap --dry-run` shows what a run would still change.
- `mise doctor` runs mise's own checks.
- `tailscale status` shows the tailnet, and `sudo ufw status verbose` the
  firewall.
- `duf`, `dust` and `free -h` show disk, folder and memory use.

## Recover it

If Tailscale SSH doesn't let you in:

1. Get a shell another way: the first run's session, if it's still open, or
   the provider's web console, as `dev`.
2. Run `tailscale status`.
3. If it's signed out, sign it in again, and open the link it prints:

   ```sh
   sudo tailscale up --ssh --advertise-tags=tag:hub --force-reauth
   ```

4. If it's signed in but SSH still refuses you, check the tailnet policy in
   the Tailscale admin console.

## Rebuild or retire it

To rebuild it, check that `git -C ~/.config/mise status` shows `main` with
nothing to commit, remove the old VPS from the Tailscale admin console's
**Machines** page, forget its key on the Mac, and follow
[Set it up](#set-it-up):

```sh
ssh-keygen -R kurtis-ubuntu-vps
```

To retire it, run `gh auth logout`, remove it from the **Machines** page, and
delete it at the provider.

## Notes

- If Tailscale names it `kurtis-ubuntu-vps-1`, an older machine has the name:
  remove that one in the admin console, and rename this one.
- To reach a container from the tailnet, publish it on the VPS's tailnet
  address, such as `-p "$(tailscale ip -4)":8080:80`. `-p 8080:80` reaches it
  from the VPS alone, and `0.0.0.0` from the whole internet.
- The Antigravity CLI keeps its sign-in in a desktop keyring. If it doesn't
  stay signed in over SSH, its docs offer a Gemini API key instead.
- fish's theme colors only the text. Give your terminal its Catppuccin Mocha
  theme for the background.
