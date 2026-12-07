---
name: dev-setup
description: Changes the mise bootstrap config at ~/.config/mise that sets up mac-mini, omarchy-vm and ubuntu-vps, from tools, packages and apps to skills, dotfiles, services, the firewall, updates and the machines' guides. Makes the change on a branch, checks it and opens a pull request. Only when the user invokes /dev-setup.
argument-hint: "[what to change]"
disable-model-invocation: true
---

# dev-setup

Make the change the user asks for in their mise config, the repository that
sets up their three machines. Work on a branch, check the change, and open a
pull request. The user applies it with `mise bootstrap`, and merges it.

If they only ask a question, answer it from the configs, the guides and the
references below, with nothing to branch or open.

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
  (`manifest = "git"`).
- `docs/<machine>.md` is each machine's guide, with numbered steps for what
  mise can't do. README.md is the overview.
- `skills/` holds the user's own skills, this one included.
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
  step in the guide, or, if the user runs it again and again, to a fish
  function in `dotfiles/shared/.config/fish/functions/`, as `add-key` is.
- **Configure less.** Use each app's own installer and defaults. Change a
  default only when it does harm, as Docker publishing ports past the VPS's
  firewall would.
- **The same everywhere.** Every machine gets the same tools, skills and
  dotfiles, and the configs and guides use the same patterns, names and order.
  A machine differs only where it has to, and its comment says why.
- **One source, linked.** Where several apps need the same file, one copy is
  the source and the others link to it, as with `~/.agents/AGENTS.md` and
  `~/.agents/skills`.
- **The latest versions.** Tools come from mise, at `"latest"`. The system's
  package manager holds only what doesn't suit mise, such as fish, git and
  desktop apps, and an app the system keeps old comes from its maker's install
  script.
- **Do what others do.** Follow each maker's documented way of installing and
  setting up, and note the quirks the user would trip on in the guide, at the
  step where they bite.
- **Short comments and guides.** Only what the user needs to know.
- **Suggest, then ask.** Point out what the user may be missing, such as a
  setting, a risk or a simpler way, but ask before adding anything they didn't
  ask for. If a request would undo a past decision, in
  [references/decisions.md](references/decisions.md), say so and ask first.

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
  tasks run in full every time, so each step must be safe to repeat: guard
  what should happen once.
- **Nothing private.** No secrets, tokens, email addresses, IP addresses or
  tailnet names, and nothing personal beyond the machine names and the GitHub
  URL. Paths use `~` or `$HOME`. [references/secrets.md](references/secrets.md)
  says where a secret goes instead.
- **Edit the configs by hand.** `mise use -g` writes `config.toml`, which,
  like `*.local.toml`, belongs to one machine and stays out of Git: use it
  only for what the user wants on one machine alone.

## Where a change goes

| Change | Where |
| --- | --- |
| For every machine | `conf.d/shared.toml` and `dotfiles/shared/` |
| For one machine | `config.<machine>.toml` |
| A command-line tool | `[tools]`, with `os = [...]` if only some platforms can install it |
| What doesn't suit mise, such as fish, git or a desktop app | `[bootstrap.packages]`: `brew:`, `brew-cask:`, `pacman:` or `apt:` |
| An app the system lacks or keeps old | its maker's install script, in the machine's `pre-packages` hook |
| A skill | `[skills.<name>]`, and the user's own in `skills/<name>/` |
| A dotfile | its file in `dotfiles/shared/`, the same on every machine |
| gh's extensions, Pi's packages | a line in the `bootstrap` task |
| An update | the machine's `update` task |
| What the user does by hand | a numbered step in the machine's guide |

[references/recipes.md](references/recipes.md) shows how each is written, with
its mise docs and what else to update.

## Make the change

1. **Check the checkout.** Run `git status`. If it isn't on `main`, or has
   changes, another change may be in progress: ask whether to build on it or
   start afresh.

2. **Start a branch** from GitHub's `main`, named for the change, unless your
   environment names it:

   ```sh
   git switch main && git pull --ff-only && git switch -c add-ripgrep
   ```

3. **Read first:** the files you'll change, the guide of each machine the
   change affects, and the [recipe](references/recipes.md) for this kind of
   change. For a new machine, follow
   [references/new-machine.md](references/new-machine.md). Before changing how
   something is installed or set up, check
   [references/decisions.md](references/decisions.md).

4. **Check mise's docs** for each key, flag and command you write, as
   [mise moves fast](#mise-moves-fast) says.

5. **Make the change** in the configs, then in README.md, each guide and this
   skill wherever they describe it: search them for the names you touched.
   Write it [the way the rest is written](#write-it-like-the-rest).

6. **[Check it](#check-it)**, and fix what fails.

7. **Commit, push and open [the pull request](#the-pull-request).** Then watch
   CI with `gh pr checks --watch`, and fix a failure on the branch. If it
   reports no checks, CI hasn't started yet: run it again. Don't merge.

8. **Tell the user** what changed, the pull request's link, and its Applying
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
  t=$(mktemp -d) && mkdir -p "$t/home" &&
    env HOME="$t/home" MISE_CONFIG_DIR="$PWD" MISE_STATE_DIR="$t/state" \
      MISE_DATA_DIR="$t/data" MISE_CACHE_DIR="$t/cache" \
      mise -C "$t" bootstrap -E mac-mini --dry-run
  ```

  On macOS, the Linux configs skip their Linux-only parts. On the machine the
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
  the update task last. Related entries share a commented block, as worktrunk
  and hunk do.
- **Update tasks** run the system's packages first, then mise and this
  repository, then what they install. Leave a blank line between different
  programs' commands, and none between one program's, such as `brew update`
  and `brew upgrade`.
- **Guides** number their steps in the order the user runs them, numbering on
  across subsections, with each quirk at its step. Every guide has the same
  sections.
- **README.md, the guides and this skill** stay in step with the configs.
  README.md has what each machine gets, where its updates come from, and the
  layout. A new choice that a later change could undo by accident goes in
  [references/decisions.md](references/decisions.md), with its reason.
- **Prose** is short and plain, wrapped at about 80 columns. Tables and the
  README's layout block may run longer.
- **Commands** are called by name, never by path, and herdr-core as
  `herdr-core`, not `hc`.

## mise moves fast

mise releases often, and its bootstrap, dotfiles and skills features are new
and still changing, so don't write a key, flag or command from memory. Check
its page in the docs, and what the installed mise says: `mise --version`, and
`mise help <command>`, such as `mise help bootstrap`. Where they disagree,
the installed mise is what runs. The config has to work on the oldest mise its
`min_version` allows, and Omarchy's lags behind.

- Bootstrap, and the order a run takes: https://mise.jdx.dev/bootstrap.html
  (#how-it-runs). Its flags: https://mise.jdx.dev/cli/bootstrap.html
- Each part a run applies, such as packages, files or the firewall, has a
  page of its own, which its recipe in
  [references/recipes.md](references/recipes.md) links.
- Tools: https://mise.jdx.dev/dev-tools/, their backends:
  https://mise.jdx.dev/dev-tools/backends/, and the registry:
  https://mise.jdx.dev/registry.html
- Skills: https://mise.jdx.dev/dev-tools/packslip-resources.html#declared-skills
- Dotfiles: https://mise.jdx.dev/dotfiles.html and
  https://mise.jdx.dev/dotfiles/reference.html
- Tasks: https://mise.jdx.dev/tasks/ and
  https://mise.jdx.dev/tasks/task-configuration.html
- Config files, `conf.d` and settings: https://mise.jdx.dev/configuration.html
  and https://mise.jdx.dev/configuration/settings.html. `-E` environments:
  https://mise.jdx.dev/configuration/environments.html
- Every command: https://mise.jdx.dev/cli/
- The schema CI checks against: https://mise.jdx.dev/schema/mise.json
- What each release changed: https://github.com/jdx/mise/releases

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
  this branch, after any step it needs first.
- **Merge it** once CI passes, from that checkout, which switches it back to
  `main`: `gh pr checks --watch && gh pr merge --squash --delete-branch`.
- **Finish it**: the other machines get it at their next `update`. By hand:
  <each machine's step, such as `mise prune` after removing a tool, or
  "nothing">.
```

## References

Read these when the change calls for them:

- [references/recipes.md](references/recipes.md): how each kind of change is
  written, from a tool to a firewall rule, and what to update with it.
- [references/decisions.md](references/decisions.md): what's been decided, and
  why, so that nothing is undone by accident.
- [references/new-machine.md](references/new-machine.md): adding or retiring a
  machine.
- [references/secrets.md](references/secrets.md): where secrets and sign-ins
  go, since never in this repository.
