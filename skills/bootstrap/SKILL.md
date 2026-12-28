---
name: bootstrap
description: Changes the mise bootstrap config at ~/.config/mise that sets up mac-mini, omarchy-vm and ubuntu-vps, from tools, packages and apps to skills, dotfiles, services, the firewall, updates and the machines' guides. Proposes the change and waits for the user to confirm it, then makes it on a branch, checks it and opens a pull request. Also saves edits the user made on a machine, such as to a dotfile, through a pull request, lands one, and brings a machine's checkout up to date. Only when the user invokes /skill:bootstrap.
disable-model-invocation: true
---

# bootstrap

Make the change the user asks for in their mise config, the repository that
sets up their three machines. Propose it first, and once they confirm it, make
it on a branch, check it, and open a pull request. The user applies it, and
merges it.

If they only ask a question, answer it from the configs and the guides, with
nothing to branch or open.

If they ask to save edits they made themselves, such as to a dotfile, to land
a save, or to bring a machine's checkout up to date, follow
[references/push-and-pull.md](references/push-and-pull.md) instead of
[Make the change](#make-the-change).

## The repository

[seven7thirty3five5/bootstrap](https://github.com/seven7thirty3five5/bootstrap)
is each machine's global mise config, a live Git checkout at `~/.config/mise`.
Work there, or in the clone you're in, such as in a cloud session.

| Machine | What it is | Its system's packages |
| --- | --- | --- |
| `mac-mini` | macOS on Apple Silicon, always on, the VM's host | Homebrew |
| `omarchy-vm` | Omarchy (Arch Linux) in Try Omarchy, a VM on the Mac | pacman, through `omarchy-update` |
| `ubuntu-vps` | `kurtis-ubuntu-vps`, headless Ubuntu 26.04, reached only over Tailscale | apt |

- `conf.d/shared.toml` is every machine's config, and `config.<machine>.toml`
  adds one machine's, chosen by its Git-ignored `miserc.local.toml`.
- The dotfiles in `~` are links into `dotfiles/shared/`, so an edit there
  changes the machine at once. Only files Git tracks are linked
  (`manifest = "git"`). Settings files their apps also write, Claude Code's,
  Codex's, Antigravity's and fresh's, aren't linked: a merge entry of the
  `shared` group sets only the keys of the file at the same path there.
- `docs/<machine>.md` is each machine's guide, with numbered steps for what
  mise can't do. README.md is the overview.
- `skills/bootstrap/` is this skill. The user's other skills are in
  [seven7thirty3five5/skills](https://github.com/seven7thirty3five5/skills).
  mise links both into Pi's skills folder, through `[skills]`.
- `main` takes pull requests only. CI's one lint job runs fish's syntax check,
  actionlint, gitleaks, and the configs against mise's schema.

## What the user wants

Simplicity and consistency come first: leave the configs as plain and as
uniform as you found them.

- **Declare it, or write it down.** The configs declare what each machine
  gets, and mise does the work. What mise can't declare, such as a sign-in, an
  app with no package, or git's name and email, is a numbered step in the
  machine's guide, not a script. There's no install script besides mise.
- **Keep hooks rare and short.** A hook is for work that has to happen at a
  set point in a run and that nothing declares: today, installing apps from
  their makers' scripts, and on the VPS, signing in to Tailscale and turning
  on swap. Each is a few guarded lines, with a comment saying why it runs at
  that point. Don't put long bash in a config: move the imperative part to a
  numbered step in the guide.
- **Configure less.** Use each app's own installer and defaults. Change a
  default only when it does harm, as Docker publishing ports past the VPS's
  firewall would.
- **The same everywhere.** Every machine gets the same tools, skills and
  dotfiles, and the configs and guides use the same patterns, names and order.
  A machine differs only where it has to, and its comment says why.
- **One source, linked.** Where several apps need the same file, one copy is
  the source and the others link to it.
- **Skills and AGENTS.md for Pi alone.** Skills reach Pi through mise's
  `[skills]`, which links them only into `~/.pi/agent/skills`, and the user's
  global instructions are its `~/.pi/agent/AGENTS.md`. Claude Code, Codex and
  Antigravity run stock, so give them no skill, plugin, hook or global
  instructions, and put nothing in `~/.agents/skills`, which the last two also
  read.
- **The repository is the source of truth**, but only setup overwrites. The
  command that sets a machine up has `--force-dotfiles`, which replaces any
  file where a dotfile goes, since a new machine comes with its own. No other
  `mise bootstrap` has it: a run stops and names the file, so the user
  decides what to keep from it.
- **The latest versions.** Tools come from mise, at `"latest"`. The system's
  package manager holds only what doesn't suit mise, such as fish, git, gh
  and desktop apps, and an app the system keeps old comes from its maker's
  install script or apt repository. gh is a package because git runs it to
  sign in to GitHub, by the path `gh auth login` writes into git's config,
  which has to stay put when gh upgrades.
- **Do what others do.** Follow each maker's documented way of installing and
  setting up, and note the quirks the user would trip on in the guide, at the
  step where they bite.
- **The official way, or none.** Use what each tool documents: its own flags,
  settings and commands, and mise's own sections. Don't piece together a
  workaround to make something work, such as a background loop, a hook that
  does a mise step's job, a guard that looks inside a tool's own folders, or
  a fallback that hides a failure. If what the user asks for has no official
  or idiomatic way, say so, with what the tool does offer and what stays a
  step by hand. Leaving it undone is a fine answer.
- **Short comments and guides.** Only what the user needs to know.
- **Propose, then make it.** The user reviews each change before you make it,
  so nothing unconventional gets in unseen. Suggest what they may be missing,
  such as a setting, a risk or a simpler way, but make only what they confirm.

## Rules

- **Don't apply the config.** Never run `mise bootstrap` for real, on any
  machine: the user applies a change. The VPS's config masks OpenSSH and
  closes the firewall, and every config changes the system with sudo. Check a
  change with a dry run instead.
- **omarchy-vm upgrades as a whole**, through `omarchy-update`. Never use
  `mise bootstrap --update`, `--upgrade` or `packages upgrade` there, or in its
  config or guide: they upgrade only some packages, which Arch doesn't
  support.
- **ubuntu-vps closes OpenSSH only after Tailscale is signed in.** Keep its
  `post-packages` hook that signs in, ahead of the files, services and
  firewall, and never unmask OpenSSH. `--only`, a part's own `apply`,
  `--no-hooks`, `MISE_NO_HOOKS=1` and safe mode skip that hook.
- **Every run repeats everything.** Hooks, the `bootstrap` task and the update
  tasks run in full every time, so each step must be safe to repeat: use a
  command that already is, and guard only one that isn't.
- **Nothing private.** No secrets, tokens, email addresses, IP addresses or
  tailnet names, and nothing personal beyond the machine names and the GitHub
  URL. Paths use `~` or `$HOME`. This repository handles no secrets: if a
  request comes with one, keep it out, and tell the user where it goes on the
  machine instead, such as the app's own config.
- **Edit the configs by hand.** `mise use -g` writes `config.toml`, which,
  like `*.local.toml`, belongs to one machine and stays out of Git: use it
  only for what the user wants on one machine alone.

## Where a change goes

| Change | Where |
| --- | --- |
| For every machine | `conf.d/shared.toml` and `dotfiles/shared/` |
| For one machine | `config.<machine>.toml` |
| A command-line tool | `[tools]`, with `os = [...]` if only some platforms can install it |
| What doesn't suit mise, such as fish, git, gh or a desktop app | `[bootstrap.packages]`: `brew:`, `brew-cask:`, `pacman:` or `apt:` |
| An app the system lacks or keeps old | its maker's install script, in the machine's `pre-packages` hook, or its apt repository, in `[bootstrap.apt.sources]` |
| A skill | the user's own, in [seven7thirty3five5/skills](https://github.com/seven7thirty3five5/skills), with an entry in `[skills]` for a new folder there; another's, as its own entry in `[skills]` |
| A dotfile | its file in `dotfiles/shared/`, the same on every machine |
| A setting in a file its app also writes | its key in its file in `dotfiles/shared/`, merged by an entry in `[dotfile_groups.shared.entries]` |
| A key or command of a tool that isn't obvious | a comment beside the tool where the config lists it |
| gh's extensions, Pi's packages | a line in the `bootstrap` task |
| An update, or a chore to repeat, such as a cleanup | one line in the machine's `update` task, not a timer or a service |
| What the user does by hand | a numbered step in the machine's guide |

The code is the spec: write each the way the configs already do.

## Make the change

1. **Check the checkout.** Run `git status`. If it isn't on `main`, or has
   changes, another change may be in progress, or the user may have edits of
   their own waiting: ask whether to build on it, start afresh, or
   [save their edits](references/push-and-pull.md) first. Otherwise, run
   `git pull --ff-only`, to read GitHub's latest.

2. **Read first:** the files you'll change, and the guide of each machine the
   change affects.

3. **Check the docs** for each key, flag and command you'll write: mise's, as
   [mise moves fast](#mise-moves-fast) says, and each tool's own, for its
   official way.

4. **Propose the change, and wait.** Tell the user what each machine will get
   or stop getting, what you'll change in each file, quoting the lines that
   show a choice, such as a config entry or a hook, and what they'll do by
   hand. Say where it departs from how the configs already do things, and
   where part of the request has no official way. Change nothing until they
   confirm it; if they ask for edits, propose it again.

5. **Start a branch** named for the change, unless your environment names one
   or you're building on a change in progress:

   ```sh
   git switch -c add-ripgrep
   ```

6. **Make the change** in the configs, then in README.md, each guide and this
   skill wherever they describe it: search them for the names you touched.
   Write it [the way the rest is written](#write-it-like-the-rest). If it needs
   something the proposal didn't cover, ask before adding it.

7. **[Check it](#check-it)**, and fix what fails.

8. **Commit, push and open [the pull request](#the-pull-request).** Then watch
   CI with `gh pr checks --watch`, and fix a failure on the branch. If it
   reports no checks, CI hasn't started yet: run it again. Don't merge.

9. **Tell the user** what changed, the pull request's link, and its Applying
   it section: how to try the change, merge it, and finish it on each machine.

## Check it

Stage everything first, with `git add -A`: mise links only the dotfiles Git
tracks.

- **fish:** `fish --no-execute <file>` for each fish file.
- **The schema**, as CI checks it:

  ```sh
  uvx check-jsonschema --schemafile https://mise.jdx.dev/schema/mise.json conf.d/shared.toml config.*.toml
  ```

- **A dry run** of each machine the change affects, from the repository's
  root, with throwaway mise directories and home:

  ```sh
  t=$(mktemp -d) && mkdir "$t/home" &&
    env HOME="$t/home" MISE_CONFIG_DIR="$PWD" MISE_STATE_DIR="$t/state" \
      MISE_DATA_DIR="$t/data" MISE_CACHE_DIR="$t/cache" \
      mise -C "$t" bootstrap -E mac-mini --dry-run
  ```

  On macOS, omarchy-vm's config skips its Linux-only parts, but ubuntu-vps's
  stops at its `docker` group: dry-run that one on Linux. On the machine the
  change is for, `mise bootstrap --dry-run` in the checkout also shows just
  what applying it will change.
- **By eye:** the comment rule, the 80-column wrap, the guides' step numbers
  and links, and that nothing private got in.

If a check can't run, for want of mise or the network, say so in the pull
request.

## Write it like the rest

- **Comments** go on lines of their own, never after code, with a blank line
  above each, except on a file's first line. They say what a part does and
  the quirk that bites, in a sentence or two.
- **Configs** keep their order, roughly the order a run applies things, with
  the update task last. Related entries share a commented block, as the
  linters do.
- **Update tasks** run the system's packages first, then mise and this
  repository, then what they install. Leave a blank line between different
  programs' commands, and none between one program's, such as `brew update`
  and `brew upgrade`.
- **Guides** number their steps in the order the user runs them, numbering on
  across subsections, with each quirk at its step. Every guide has the same
  sections.
- **README.md, the guides and this skill** stay in step with the configs.
  README.md has the machines, the command that sets one up, and what works
  the same on every machine: updating and changing the setup. A guide has
  only what differs on its machine.
- **Prose** is short and plain, wrapped at about 80 columns. Tables may run
  longer.
- **Commands** are called by name, never by path, and herdr-core as
  `herdr-core`, not `hc`.

## mise moves fast

mise releases often, and its bootstrap and dotfiles features are new and
still changing, so don't write a key, flag or command from memory. Find
its page through https://mise.jdx.dev/llms.txt, which lists every page of
mise's docs with what it covers, and check what the installed mise says:
`mise --version`, and `mise help <command>`, such as `mise help bootstrap`.
Where they disagree, the installed mise is what runs. The config has to work
on the oldest mise its `min_version` allows, and Omarchy's lags behind.

## The pull request

One pull request per request; if you built on a change in progress, update
its pull request instead. The title is the commit's subject: imperative,
capitalized, with no period, like the history's "Add ripgrep" or "Merge only
once CI passes". The body:

```markdown
## What changed

- What each machine gets or stops getting, and why.

## Checked

- Each check and its result, and any that couldn't run, with why.

## Applying it

- **Try it** on <machine>, before merging: `mise bootstrap` in a checkout on
  this branch, after any step it needs first, such as deleting the file a new
  dotfile was copied from.
- **Merge it** once CI passes, from that checkout, which switches it back to
  `main`: `gh pr checks --watch && gh pr merge --squash --delete-branch`.
- **Finish it**: the other machines get it at their next `update`. By hand:
  <each machine's step, such as `mise prune` after removing a tool, or
  "nothing">.
```
