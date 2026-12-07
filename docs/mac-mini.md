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

- [Every machine's tools, skills and
  dotfiles](../README.md#what-every-machine-gets), plus mole (`mo`), which
  cleans up macOS.
- **From Homebrew:** git, fish, btop and the apps: BetterDisplay, CodexBar,
  Docker Desktop, Ghostty, Herdr, Logi Options+, Rectangle, Stats, T3 Code,
  Tailscale and Vorssaint.
- **Always on:** it never sleeps, starts up again after a power failure, and
  opens Try Omarchy at login, to start the VM, with BetterDisplay, CodexBar,
  Rectangle, Stats and Tailscale.
- **By hand:** Rex and Try Omarchy, which aren't Homebrew casks yet, and SSH
  from your phone.

## Set it up

In Terminal, as yourself.

### Run mise

1. If this Mac has had mise, fish or the coding agents before, move their
   configs aside, since mise won't replace them. On a new Mac this does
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

2. Install Homebrew. Skip the **Next steps** it prints: fish's config puts
   Homebrew on `PATH`.

   ```sh
   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
   ```

3. Install mise. Skip the activation line it suggests: fish's config
   activates it.

   ```sh
   curl -fsSL https://mise.run | sh
   ```

4. Install Rex and Try Omarchy from their own sites, into Applications. Try
   Omarchy has to be there before the next step, which adds it to the login
   items.

5. Run the bootstrap. Answer yes when it asks to change the power settings
   and login items, and give sudo and chsh your password.

   ```sh
   ~/.local/bin/mise bootstrap --adopt seven7thirty3five5/bootstrap -E mac-mini --save-env
   ```

   If it stops, fix what it reports and run it again.

### Finish what mise can't

6. Open Tailscale, allow its system extension and VPN configuration, and sign
   in from its menu bar icon.

7. Open Docker Desktop and accept its terms. `docker` works only while it's
   running.

8. Log out and back in, so terminals start fish. Quit Try Omarchy until
   [omarchy-vm](omarchy-vm.md) is set up.

### Sign in

9. Sign in to GitHub. When it asks whether to authenticate Git with your
   GitHub credentials, answer **no**: git already signs in through gh.

   ```sh
   gh auth login --hostname github.com --git-protocol https --web --scopes workflow
   ```

10. Set git's name and email from your GitHub account:

    ```sh
    git config --global user.name "$(gh api user --jq '.name // .login')"
    git config --global user.email "$(gh api user --jq '"\(.id)+\(.login)@users.noreply.github.com"')"
    ```

11. Sign in to the coding agents: `claude auth login`, `codex login`, `agy`
    (choose Google OAuth, paste back the code, then `/exit`) and `pi`
    (`/login`, then Ctrl-D).

### Let your phone in

The Tailscale app can't serve Tailscale SSH, so your phone uses plain SSH over
the tailnet.

12. Turn on **Remote Login**, in System Settings → General → Sharing.

13. Make a key in your phone's SSH app, copy its public key to the Mac, and
    add it:

    ```sh
    add-key '<public key>'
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

- **Every machine:** `conf.d/shared.toml` and `dotfiles/shared/`. **This Mac
  only:** `config.mac-mini.toml`.
- **Tools:** a line in `[tools]`, such as `ripgrep = "latest"`. After removing
  one, `mise prune` deletes it.
- **Homebrew packages and apps:** a `"brew:<formula>"` or `"brew-cask:<app>"`
  line in `[bootstrap.packages]`. After removing one, `brew uninstall` it.
- **Skills:** a `[skills.<name>]` table, with
  `source = "github:<owner>/<repo>"`.
- **gh's extensions and Pi's packages:** a line in the `bootstrap` task in
  `conf.d/shared.toml`.
- **Dotfiles:** files in `dotfiles/shared/`, at their path under `~`. After
  removing one, apply with `mise bootstrap --prune-dotfiles`.
- **Just this Mac, outside Git:** `mise use -g <tool>`.

[The dev-setup skill](../skills/dev-setup/SKILL.md) has the rules a change
follows.

## Check on it

- `mise bootstrap --dry-run` shows what a run would still change.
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
- fish's theme colors only the text. Give Ghostty its Catppuccin Mocha theme
  for the background.
