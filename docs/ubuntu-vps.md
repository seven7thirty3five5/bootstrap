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

- [Every machine's tools, skills and dotfiles](../conf.d/shared.toml).
- **From apt:** fish (from the fish project's PPA), gh (from GitHub's
  repository), git, build-essential, unzip, ufw and unattended-upgrades, which
  installs security updates daily.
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
   ~/.local/bin/mise bootstrap --adopt seven7thirty3five5/bootstrap -E ubuntu-vps --save-env --force-dotfiles --yes
   ```

   It waits for you to open Tailscale's sign-in link on the Mac. If it refuses
   the tag, add `tag:hub` to the tailnet policy in the Tailscale admin console,
   and run it again. Then it turns OpenSSH off and closes the firewall to all
   but Tailscale, leaving this session connected. `--yes` applies everything
   without asking, but chsh still asks for dev's password.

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

### Set the themes

In the session from step 5. mise links each tool's Catppuccin Mocha theme.
These two take a step by hand.

7. Give fzf its colors, by running
   [catppuccin/fzf](https://github.com/catppuccin/fzf)'s fish snippet once:

   ```fish
   set -Ux FZF_DEFAULT_OPTS "\
   --color=bg+:#313244,bg:#1E1E2E,spinner:#F5E0DC,hl:#F38BA8 \
   --color=fg:#CDD6F4,header:#F38BA8,info:#CBA6F7,pointer:#F5E0DC \
   --color=marker:#B4BEFE,fg+:#CDD6F4,prompt:#CBA6F7,hl+:#F38BA8 \
   --color=selected-bg:#45475A \
   --color=border:#6C7086,label:#CDD6F4"
   ```

8. Open btop, press Esc, choose **Options**, and set **Color theme** to
   `catppuccin_mocha`.

### Sign in

In the session from step 5. The VPS has no browser, so open each link on the
Mac.

9. Sign in to GitHub. When it asks whether to authenticate Git with your
   GitHub credentials, answer **yes**, so git signs in through gh. The VPS
   has no keyring, so gh keeps its token in `~/.config/gh/hosts.yml`.

   ```sh
   gh auth login --hostname github.com --git-protocol https --web --insecure-storage --scopes workflow
   ```

10. Set git's name and email from your GitHub account:

    ```sh
    git config --global user.name "$(gh api user --jq '.name // .login')"
    git config --global user.email "$(gh api user --jq '"\(.id)+\(.login)@users.noreply.github.com"')"
    ```

11. Sign in to the coding agents:

    - **Claude Code:** `claude auth login`.
    - **Codex:** turn on device code sign-in in ChatGPT's security settings,
      then run `codex login --device-auth`. In Codex, approve Rex's hook with
      `/hooks`.
    - **Antigravity:** run `agy`, choose Google OAuth, paste back the code,
      then type `/exit`.
    - **Pi:** run `pi` and type `/login`. Paste back the code, or the address
      the browser ends on, then press Ctrl-D.

### Add it to herdr-core

12. On the Mac, add the VPS to herdr-core, so you can start terminals and
    agents on it from the Mac and come back to them:

    ```sh
    herdr-core machine add dev@kurtis-ubuntu-vps --name ubuntu-vps
    ```

    If `herdr-core machine ls` then shows `! stops at logout`, run the
    `sudo loginctl enable-linger` command it suggests, on the VPS.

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
2. Run `mise bootstrap --force-dotfiles`, which turns the fish PPA and
   GitHub's repository back on.
3. Run the install scripts again, which turn their repositories back on:

   ```sh
   curl -fsSL https://tailscale.com/install.sh | sh
   curl -fsSL https://pkgs.superlogical.com/rex/install.sh | sh
   curl -fsSL https://get.docker.com | sh
   ```

4. Run `update`.

If a sign-in stops working, run its step from [Sign in](#sign-in) again.

## Change it

Use the [bootstrap skill](../skills/bootstrap/SKILL.md): in a coding agent,
run `/bootstrap` with what you want (`$bootstrap` in Codex, `/skill:bootstrap`
in Pi). It proposes the change, and once you confirm it, makes it on a branch
and opens a pull request that says how to try it here, merge it, and finish it
on the other machines.

For an edit you made yourself, such as to a dotfile, run `save` in fish with
what changed: `save "Name the machine in the prompt"`. It commits the edit on
a branch and opens a pull request. Merge it once CI passes, from
`~/.config/mise`, which switches it back to `main`:
`gh pr checks --watch && gh pr merge --squash --delete-branch`. The other
machines get it at their next `update`. A new file needs `git add` first, in
`~/.config/mise`. Claude Code's, Codex's and fresh's settings files aren't
links, so edit theirs in `~/.config/mise/dotfiles/shared/`.

## Check on it

- `mise bootstrap --force-dotfiles --dry-run` shows what a run would still
  change.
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
- The themes color only the text: the background is your terminal's. Ghostty
  has Catppuccin Mocha's. Give any other terminal you log in from its own.
