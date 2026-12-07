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

- [Every machine's tools, skills and
  dotfiles](../README.md#what-every-machine-gets).
- **From pacman:** fish, git and Tailscale. Docker comes with Omarchy.
- **From their install scripts:** Rex and herdr-core.
- **A firewall rule** that lets the tailnet in, such as the Mac opening a dev
  server here.

## Set it up

Set up [the Mac](mac-mini.md#set-it-up) first. Then, in the VM, as yourself:

### Run mise

1. In Try Omarchy, on the Mac, create the VM with **Skip launcher** on, so it
   starts at login. Go through Omarchy's setup, and open a terminal.

2. If the VM has had mise, fish or the coding agents before, move their
   configs aside, since mise won't replace them. On a new VM this does
   nothing.

   ```sh
   for f in ~/.config/mise ~/.config/fish ~/.agents/AGENTS.md \
     ~/.claude/CLAUDE.md ~/.claude/skills ~/.codex/AGENTS.md \
     ~/.gemini/AGENTS.md ~/.pi/agent/AGENTS.md; do
     test -e "$f" && mv "$f" "$f.old"
   done
   ```

   To keep anything from them, add it to this repository afterwards, with
   [Change it](#change-it).

3. Update Omarchy, since the config needs a recent mise:

   ```sh
   omarchy-update
   ```

4. Restart with `sudo reboot`, unless the update just did, so Tailscale's
   kernel module can load.

5. Run the bootstrap, and give sudo and chsh your password:

   ```sh
   mise bootstrap --adopt seven7thirty3five5/bootstrap -E omarchy-vm --save-env
   ```

   If it stops, fix what it reports and run it again.

### Finish what mise can't

6. Switch Omarchy to its Catppuccin theme, to match fish's:

   ```sh
   omarchy-theme-set catppuccin
   ```

7. Sign in to Tailscale, with Tailscale SSH, and open the link it prints. If it
   refuses the tag, add `tag:vm` to the tailnet policy in the Tailscale admin
   console, and run it again.

   ```sh
   sudo tailscale up --ssh --advertise-tags=tag:vm
   ```

8. Restart again with `sudo reboot`, so terminals start fish.

9. From the Mac, check that you can get in, at the VM's name in
   `tailscale status`:

   ```sh
   ssh <you>@<name>
   ```

### Sign in

10. Sign in to GitHub. When it asks whether to authenticate Git with your
    GitHub credentials, answer **no**: git already signs in through gh.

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
    (`/login`, then Ctrl-D).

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

- **Every machine:** `conf.d/shared.toml` and `dotfiles/shared/`. **This VM
  only:** `config.omarchy-vm.toml`.
- **Tools:** a line in `[tools]`, such as `ripgrep = "latest"`. After removing
  one, `mise prune` deletes it.
- **pacman packages:** a `"pacman:<package>"` line in `[bootstrap.packages]`.
  Run `omarchy-update` before applying it, since mise doesn't refresh pacman's
  package lists. After removing one, `sudo pacman -Rns` it.
- **Skills:** a `[skills.<name>]` table, with
  `source = "github:<owner>/<repo>"`.
- **gh's extensions and Pi's packages:** a line in the `bootstrap` task in
  `conf.d/shared.toml`.
- **Dotfiles:** files in `dotfiles/shared/`, at their path under `~`. After
  removing one, apply with `mise bootstrap --prune-dotfiles`.
- **Just this VM, outside Git:** `mise use -g <tool>`.
- **Omarchy's own configs**, such as Hyprland's, stay Omarchy's: change them
  with its menu.

[The dev-setup skill](../skills/dev-setup/SKILL.md) has the rules a change
follows.

## Check on it

- `mise bootstrap --dry-run` shows what a run would still change.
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
