# mac-mini

The Mac mini, macOS on Apple Silicon. Its config is
[`config.mac-mini.toml`](../config.mac-mini.toml), on top of
[`conf.d/shared.toml`](../conf.d/shared.toml). Set it up first.

- [What it gets](#what-it-gets)
- [Set it up](#set-it-up)
- [Keep it up to date](#keep-it-up-to-date)
- [Change it](#change-it)
- [Check on it](#check-on-it)
- [Rebuild or retire it](#rebuild-or-retire-it)
- [Notes](#notes)

## What it gets

- [Every machine's tools, skills and dotfiles](../conf.d/shared.toml), plus
  mole (`mo`), which cleans up macOS.
- **From Homebrew:** git, gh, fish, btop and the apps: BetterDisplay, CodexBar,
  Docker Desktop, Ghostty, Herdr, Logi Options+, Rectangle, Rex, Stats, T3
  Code, Tailscale and Vorssaint.
- **Always on:** it never sleeps, starts up again after a power failure, and
  opens Try Omarchy at login, to start the VM, with BetterDisplay, CodexBar,
  Rectangle, Stats and Tailscale.
- **By hand:** Try Omarchy, which isn't a Homebrew cask yet, and SSH from
  your phone.

## Set it up

In Terminal, as yourself.

### Run mise

1. Install Homebrew, and run the **Next steps** it prints, which put it on
   `PATH` in this Terminal: step 4 runs gh and Rex from it.

   ```sh
   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
   ```

2. Install mise. Skip the activation line it suggests: fish's config
   activates it.

   ```sh
   curl -fsSL https://mise.run | sh
   ```

3. Install Try Omarchy from its own site, into Applications. It has to be
   there before the next step, which adds it to the login items.

4. Run the bootstrap. It replaces any file already where a dotfile goes.
   `--yes` applies everything without asking, but sudo and chsh still ask
   for your password.

   ```sh
   ~/.local/bin/mise bootstrap --adopt seven7thirty3five5/bootstrap -E mac-mini --save-env --force-dotfiles --yes
   ```

   If it stops, fix what it reports and run it again.

### Finish what mise can't

5. Open Tailscale, allow its system extension and VPN configuration, and sign
   in from its menu bar icon.

6. Open Docker Desktop and accept its terms. `docker` works only while it's
   running.

7. Open T3 Code, and in **Settings → Worktrees**, set **Worktree location** to
   `~/worktrees`, where worktrunk keeps its worktrees too.

8. Log out and back in, so terminals start fish. Quit Try Omarchy until
   [omarchy-vm](omarchy-vm.md) is set up.

### Set the themes

mise links each tool's Catppuccin Mocha theme. These two take a step by hand,
in a new terminal, which now runs fish.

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

10. Open btop, press Esc, choose **Options**, and set **Color theme** to
    `catppuccin_mocha`.

### Sign in

11. Sign in to GitHub. When it asks whether to authenticate Git with your
    GitHub credentials, answer **yes**, so git signs in through gh.

    ```sh
    gh auth login --hostname github.com --git-protocol https --web --scopes workflow
    ```

12. Set git's name and email from your GitHub account:

    ```sh
    git config --global user.name "$(gh api user --jq '.name // .login')"
    git config --global user.email "$(gh api user --jq '"\(.id)+\(.login)@users.noreply.github.com"')"
    ```

13. Sign in to the coding agents: `claude auth login`, `codex login`, `agy`
    (choose Google OAuth, paste back the code, then `/exit`) and `pi`
    (`/login`, then Ctrl-D). In Codex, approve Rex's hook with `/hooks`.

### Let your phone in

The Tailscale app can't serve Tailscale SSH, so your phone uses plain SSH over
the tailnet.

14. Turn on **Remote Login**, in System Settings → General → Sharing.

15. Make a key in your phone's SSH app, copy its public key to the Mac, and
    add it:

    ```sh
    mkdir -p ~/.ssh && echo '<public key>' >> ~/.ssh/authorized_keys
    ```

    Then connect from the app to your user, at the Mac's tailnet name.

## Keep it up to date

About once a week, run:

```sh
update
```

It updates Homebrew and its apps, mise, this repository, every tool and
skill, gh's extensions, Pi's packages and herdr-core. If a step fails, fix it
and run `update` again. Finish a change first: on a branch, the update doesn't
bring in GitHub's `main`.

macOS updates come from System Settings. Tailscale, Docker Desktop, Rex and
Try Omarchy update themselves.

If a sign-in stops working, run its step from [Sign in](#sign-in) again.
Tailscale signs the Mac out after 180 days, unless you choose **Disable key
expiry** for it on the Tailscale admin console's **Machines** page.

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
- `mise doctor` and `brew doctor` run their own checks.

## Rebuild or retire it

To rebuild it, check that `git -C ~/.config/mise status` shows `main` with
nothing to commit, remove the old Mac from the Tailscale admin console's
**Machines** page, make your phone's SSH app forget the Mac's old key, and
follow [Set it up](#set-it-up).

To retire it, run `gh auth logout`, and remove it from the **Machines** page.

## Notes

- After a power failure, the Mac waits at the login window, and with FileVault
  on, so does Tailscale. Log in to start the login items and the VM.
