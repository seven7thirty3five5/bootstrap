# omarchy-vm

Omarchy, Arch Linux with the Hyprland desktop, in a Try Omarchy VM on the Mac
mini. Its config is [`config.omarchy-vm.toml`](../config.omarchy-vm.toml), on
top of [`conf.d/shared.toml`](../conf.d/shared.toml). Omarchy owns the system,
and this config only adds to it.

- [What it gets](#what-it-gets)
- [Set it up](#set-it-up)
- [Keep it up to date](#keep-it-up-to-date)
- [Change it](#change-it)
- [Check on it](#check-on-it)
- [Rebuild or retire it](#rebuild-or-retire-it)
- [Notes](#notes)

## What it gets

- [Every machine's tools, skills and dotfiles](../conf.d/shared.toml).
- **From pacman:** fish, git and Tailscale. gh and Docker come with Omarchy.
- **From their install scripts:** Rex and herdr-core.
- **A firewall rule** that lets the tailnet in, such as the Mac opening a dev
  server here.

## Set it up

Set up [the Mac](mac-mini.md#set-it-up) first. Then, in the VM, as yourself:

### Run mise

1. In Try Omarchy, on the Mac, create the VM with **Skip launcher** on, so it
   starts at login. Go through Omarchy's setup, and open a terminal.

2. Update Omarchy, since the config needs a recent mise:

   ```sh
   omarchy-update
   ```

3. Restart with `sudo reboot`, unless the update just did, so Tailscale's
   kernel module can load.

4. Run the bootstrap. It replaces any file already where a dotfile goes.
   `--yes` applies everything without asking, but sudo and chsh still ask
   for your password.

   ```sh
   mise bootstrap --adopt seven7thirty3five5/bootstrap -E omarchy-vm --save-env --force-dotfiles --yes
   ```

   If it stops, fix what it reports and run it again.

### Finish what mise can't

5. Switch Omarchy to its Catppuccin theme, to match fish's:

   ```sh
   omarchy-theme-set catppuccin
   ```

6. Sign in to Tailscale, with Tailscale SSH, and open the link it prints. If it
   refuses the tag, add `tag:vm` to the tailnet policy in the Tailscale admin
   console, and run it again.

   ```sh
   sudo tailscale up --ssh --advertise-tags=tag:vm
   ```

7. Restart again with `sudo reboot`, so terminals start fish.

8. From the Mac, check that you can get in, at the VM's name in
   `tailscale status`:

   ```sh
   ssh <you>@<name>
   ```

### Set the themes

mise links each tool's Catppuccin Mocha theme, and btop follows Omarchy's.
This one takes a step by hand.

9. Give fzf its colors, by running
   [catppuccin/fzf](https://github.com/catppuccin/fzf)'s fish snippet once:

   ```fish
   set -Ux FZF_DEFAULT_OPTS "\
   --color=bg+:#313244,bg:#1E1E2E,spinner:#F5E0DC,hl:#F38BA8 \
   --color=fg:#CDD6F4,header:#F38BA8,info:#CBA6F7,pointer:#F5E0DC \
   --color=marker:#B4BEFE,fg+:#CDD6F4,prompt:#CBA6F7,hl+:#F38BA8 \
   --color=selected-bg:#45475A \
   --color=border:#6C7086,label:#CDD6F4"
   ```

### Sign in

10. Sign in to GitHub. When it asks whether to authenticate Git with your
    GitHub credentials, answer **yes**, so git signs in through gh.

    ```sh
    gh auth login --hostname github.com --git-protocol https --web --scopes workflow
    ```

11. Set git's name and email from your GitHub account:

    ```sh
    git config --global user.name "$(gh api user --jq '.name // .login')"
    git config --global user.email "$(gh api user --jq '"\(.id)+\(.login)@users.noreply.github.com"')"
    ```

12. Sign in to the coding agents: `claude auth login`, `codex login`, `agy`
    (choose Google OAuth, paste back the code, then `/exit`) and `pi`
    (`/login`, then Ctrl-D). In Codex, approve Rex's hook with `/hooks`.

### Add it to herdr-core

13. On the Mac, add the VM to herdr-core, at the name from step 8, so you can
    start terminals and agents on it from the Mac and come back to them:

    ```sh
    herdr-core machine add <you>@<name> --name omarchy-vm
    ```

    If `herdr-core machine ls` then shows `! stops at logout`, run the
    `sudo loginctl enable-linger` command it suggests, in the VM.

## Keep it up to date

About once a week, run:

```sh
update
```

It runs `omarchy-update`, which upgrades the whole system after taking a
snapshot, then updates this repository, every tool and skill, gh's
extensions, Pi's packages and herdr-core. If a step fails, fix it and run
`update` again. Finish a change first: on a branch, the update doesn't bring
in GitHub's `main`. If it upgraded `linux`, restart the VM.

**Never upgrade only some packages**, which Arch doesn't support: don't run
`mise bootstrap --update` or `--upgrade`, or `sudo pacman -Sy <package>`.

If an update breaks the VM, roll back to its snapshot from the boot menu.

`omarchy refresh pacman` and `omarchy channel set` drop Rex's repository, so
Rex stops updating. Add it back with:

```sh
curl -fsSL https://pkgs.superlogical.com/rex/install.sh | sh
```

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

## Rebuild or retire it

To rebuild it, check that `git -C ~/.config/mise status` shows `main` with
nothing to commit, remove the old VM from the Tailscale admin console's
**Machines** page, forget its SSH key on the Mac with `ssh-keygen -R <name>`,
and follow [Set it up](#set-it-up).

To retire it, run `gh auth logout`, and remove it from the **Machines** page.

## Notes

- Docker publishes containers' ports past ufw, but Omarchy's ufw-docker rules
  block them from outside.
