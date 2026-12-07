# Decisions

What's been decided, and why. Don't reverse one unasked: if a request would,
say which and ask first. A change that makes a new decision adds it here.

## The repository

- **No install script besides mise.** `mise bootstrap` is the only thing that
  runs, and what it can't do is a numbered step in the machine's guide.
- **`main` takes pull requests only**, with no bypass, and CI's lint job has
  to pass.
- **No AGENTS.md in the repository.** What an agent needs to change it is in
  this skill.

## Installing

- **Makers' install scripts over hand-written repositories.** The script adds
  its repository and key, so the configs hold no fingerprints. Each runs only
  when `command -v` doesn't find its app.
- **gh from mise on every machine**, rather than the system's, which is old on
  Ubuntu: the latest version, and the same everywhere.
- **fish and git from each system's package manager.** The login shell needs
  a fixed path in `/etc/shells`, which a version of mise's isn't. Ubuntu's
  fish is too old for the theme, so the VPS uses the fish project's PPA.
- **Tailscale** from the app's cask on the Mac, pacman on the VM, since Arch
  keeps it current, and its install script on the VPS.
- **Docker on every machine:** Docker Desktop on the Mac, Omarchy's own on
  the VM, and its install script on the VPS.
- **Rex and Try Omarchy by hand on the Mac** until they're casks. Rex comes
  from its install script on the Linux machines.
- **herdr-core** from its install script, updated by `herdr-core update`. On
  the Mac, the Herdr app installs it.
- **btop from Homebrew on the Mac**, which mise has no build for.

## Sign-ins and git

- **git over HTTPS through gh**, with no SSH key. The credential helper runs
  `mise -C ~ exec -- gh auth git-credential`, and when `gh auth login` offers
  to set up git, the guides answer no, since it would write one gh version's
  path.
- **`gh auth login --scopes workflow`**, so pushes that change workflows go
  through. The VPS adds `--insecure-storage`: it has no keyring, so the token
  is in `~/.config/gh/hosts.yml`.
- **git's name and email** come from the GitHub account, with its noreply
  address, in a guide step.

## Agents and skills

- **Four agents:** Claude Code, Codex, the Antigravity CLI (`agy`), chosen
  over the Gemini CLI, and Pi, all from mise. mise updates them, so their own
  updaters are off.
- **One `~/.agents/AGENTS.md`**, which each agent's own global file links to.
- **One skills folder**, `~/.agents/skills`, which `~/.claude/skills` links
  to.
- **Skills only when asked for:** herdr-core's, worktrunk's, which comes with
  it, and this one.
- **Pi's pi-web-access**, which searches the web with no API key.
- **worktrunk and hunk** for working with the agents: a worktree per task, and
  a viewer for their changes.

## The shell

- **fish everywhere**, with Catppuccin Mocha, starship, fzf, atuin and zoxide.
- **`update`** is a fish abbreviation for `mise -C ~ run update`, run from `~`
  so that a project's own `update` task can't take its place.

## mac-mini

- **Always on**, since the VM runs there: it never sleeps, starts again after
  a power failure, and opens Try Omarchy at login to start the VM. Logi
  Options+ isn't a login item, since it starts itself.
- **Homebrew upgrades without `--greedy`**: apps that update themselves are
  left to it.
- **No Tailscale SSH:** the Tailscale app can't serve it. Remote Login is a
  guide step, and a phone's key goes in with `add-key`.

## omarchy-vm

- **Omarchy owns the system**, and the config only adds to it. Everything
  upgrades together, through `omarchy-update`.
- **Tailscale SSH**, tagged `tag:vm`, and a firewall rule for the tailnet.

## ubuntu-vps

- **Reached only over Tailscale:** Tailscale SSH, tagged `tag:hub`, as `dev`.
  OpenSSH is masked, root's key is gone, and ufw lets in only the tailnet and
  Tailscale's port.
- **`dev` is made by hand**, as root, in the guide's first steps.
- **No fail2ban**: nothing public accepts logins.
- **Docker's published ports go on 127.0.0.1**, since they'd get past ufw,
  and its logs rotate with the local driver.
- **4 GiB of swap and higher inotify limits**, for dev servers and file
  watchers.
- **Security updates install daily**, with unattended-upgrades. The rest come
  from `update`, in a Herdr terminal, since upgrading Tailscale ends SSH
  sessions.
- **The server is named at the provider**, as `kurtis-ubuntu-vps`.

## Tailscale

- **The tailnet policy is managed in the admin console**, not here. A guide
  only says which tag to add if a sign-in refuses it.

## mise

- **`min_version`:** `hard` stays low, since Omarchy's mise lags, and `soft`
  is the version the config is written for.
