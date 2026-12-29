# mac-mini

The Mac mini, macOS on Apple Silicon. Its config is
[`config.mac-mini.toml`](../config.mac-mini.toml), on top of
[`conf.d/shared.toml`](../conf.d/shared.toml). Set it up first.

- [What it gets](#what-it-gets)
- [Set it up](#set-it-up)
- [Keep it up to date](#keep-it-up-to-date)
- [Save an edit, or change the setup](../README.md#change-the-setup), as on
  every machine
- [Check on it](#check-on-it)
- [Rebuild or retire it](#rebuild-or-retire-it)
- [Notes](#notes)

## What it gets

- [Every machine's tools, skills and dotfiles](../conf.d/shared.toml), plus
  mole (`mo`), which cleans up macOS.
- **From Homebrew:** git, gh, fish, btop, JetBrains Mono Nerd Font, and the
  apps: BetterDisplay, CodexBar, Docker Desktop, Ghostty, Herdr, Logi Options+,
  Rectangle, Rex, Stats, T3 Code, Tailscale and Vorssaint.
- **Always on:** it never sleeps, starts up again after a power failure, and
  opens Try Omarchy at login, to start the VM, with BetterDisplay, CodexBar,
  Rectangle, Stats and Tailscale.
- **By hand:** Try Omarchy, which isn't a Homebrew cask yet, and SSH from
  your phone.

## Set it up

In Terminal, as yourself.

### Run mise

1. Install Homebrew, and run the **Next steps** it prints, which put it on
   `PATH` in this Terminal: step 4 runs gh from it.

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

7. Open Rex, and don't install the agent skill its setup offers: it gives
   Claude Code and Codex a skill and a hook, and they run stock. For terminal
   icons, choose **JetBrainsMono Nerd Font Mono** in **Settings → Terminal →
   Typography → Terminal Font**.

8. Open T3 Code, and in **Settings → Worktrees**, set **Worktree location** to
   `~/agents/worktrees`, where repos' mise configs load without `mise trust`.

9. Log out and back in, so terminals start fish. Quit Try Omarchy until
   [omarchy-vm](omarchy-vm.md) is set up.

### Sign in

10. Sign in to GitHub, for gh and Git both. Press Enter at each question: the
    first choices are GitHub.com, your browser, HTTPS, and gh as Git's
    credential helper, which has Git sign in through gh.

    ```sh
    gh auth login
    ```

11. Set git's name and email from your GitHub account:

    ```sh
    git config --global user.name "$(gh api user --jq '.name // .login')"
    git config --global user.email "$(gh api user --jq '"\(.id)+\(.login)@users.noreply.github.com"')"
    ```

12. Sign in to the coding agents: `claude auth login`, `codex login`, `agy`
    (choose Google OAuth, paste back the code, then `/exit`) and `pi`
    (`/login`, then Ctrl-D).

### Let your phone in

Herdr and Rex each have a free phone app, for the agents you run in it:
[Herdr's](https://herdr.dev/mobile/) for iPhone and Android, and
[Rex's](https://apps.apple.com/us/app/rex-by-superlogical/id6813649254) for
iPhone. The Tailscale app can't serve Tailscale SSH, so they use plain SSH
over the tailnet.

13. Turn on **Remote Login**, in System Settings → General → Sharing.

14. Install the apps. Each makes a key of its own: copy its public key to the
    Mac, and add it:

    ```sh
    mkdir -p ~/.ssh && echo '<public key>' >> ~/.ssh/authorized_keys
    ```

    Then connect from each app to your user, at the Mac's tailnet name.

## Keep it up to date

Run [`update`](../README.md#update) about once a week, as on every machine.
Here it updates Homebrew and its apps, then mise, this repository, every tool
and skill, gh's extensions, and Pi's packages.

macOS updates come from System Settings. Tailscale, Docker Desktop, Rex, Try
Omarchy and Herdr update themselves, and Herdr updates herdr-core.

If a sign-in stops working, run its step from [Sign in](#sign-in) again.
Tailscale signs the Mac out after 180 days, unless you choose **Disable key
expiry** for it on the Tailscale admin console's **Machines** page.

## Check on it

- [`doctor`](../README.md#doctor) checks the setup and sign-ins. Open Docker
  Desktop first if you want the Docker check to pass.
- `mise bootstrap --dry-run` shows what a run would still change.

## Rebuild or retire it

To rebuild it, check that `git -C ~/.config/mise status` shows `main` with
nothing to commit, remove the old Mac from the Tailscale admin console's
**Machines** page, make the apps on your phone forget the Mac's old key, and
follow [Set it up](#set-it-up).

To retire it, run `gh auth logout`, and remove it from the **Machines** page.

## Notes

- After a power failure, the Mac waits at the login window, and with FileVault
  on, so does Tailscale. Log in to start the login items and the VM.
