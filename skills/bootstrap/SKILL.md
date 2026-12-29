---
name: bootstrap
description: Changes the mise config that sets up mac-mini, omarchy-vm and ubuntu-vps, through a pull request. Also saves and lands your own edits, and pulls a machine's checkout up to date.
disable-model-invocation: true
---

# bootstrap

Change the user's mise config, the repository that sets up their three
machines. You propose the change, make it once they confirm, and open a pull
request. They apply it and merge it.

**Load the `mise` skill first**, and follow it for how mise works. Read the
page in its `docs/` for each mise key, flag and command you write, since mise
changes too fast to go from memory. Without that skill, use
https://mise.jdx.dev/llms.txt. Where the two skills differ, this one wins.

- **For a question**, answer it from the configs and guides, and change
  nothing.
- **To save the user's own edits, land a save, or update a checkout**, follow
  [references/push-and-pull.md](references/push-and-pull.md), with the
  [rules](#rules) below.
- **For anything else**, [make the change](#make-the-change).

## The repository

It's a live Git checkout at `~/.config/mise`, each machine's global mise
config. Work there, or in the clone you're in. README.md is the overview.

- `conf.d/shared.toml` is every machine's config, and `config.<machine>.toml`
  adds one machine's.
- `dotfiles/shared/` holds the dotfiles. Most are linked into `~`, so an edit
  changes the machine at once.
- `docs/<machine>.md` is each machine's guide, with the steps done by hand.

The user's own skills are in
[seven7thirty3five5/skills](https://github.com/seven7thirty3five5/skills).

## Rules

- **Don't apply anything.** Never run `mise bootstrap` without `--dry-run`, or
  the `update` task, on any machine: that's the user's to do.
- **Edit the configs by hand**, not with `mise use` or the other commands the
  `mise` skill suggests for it. `mise use -g` writes `config.toml`, which Git
  ignores, so the other machines would never get the change.
- **Support the oldest mise that `min_version` allows.** Omarchy's lags
  behind.
- **omarchy-vm upgrades only through `omarchy-update`.** Never use
  `mise bootstrap --update`, `--upgrade` or `packages upgrade` for it.
- **ubuntu-vps closes OpenSSH only after Tailscale is signed in**, or the user
  is locked out. Keep the `post-packages` hook that signs in, never unmask
  OpenSSH, and never suggest a run that skips the hook, such as one with
  `--only` or `--no-hooks`, or a part's own `apply`.
- **Only a machine's first setup has `--force-dotfiles`.** Any other run stops
  at a file in a dotfile's place, so the user decides what to keep.
- **Every run repeats every hook and task**, so each step must be safe to
  repeat.
- **Nothing private:** no secrets, email addresses, IP addresses or tailnet
  names. If a request comes with a secret, tell the user where it goes on the
  machine instead.

## What the user wants

Simple, uniform configs. Write each thing the way the configs already do, and
keep every machine the same unless it has to differ.

- **The official way, or none.** Use what each tool documents, and mise's own
  sections. Don't build a workaround, such as a background loop, a hook that
  does a mise step's job, or a fallback that hides a failure. If there's no
  official way, say so, with what the tool does offer. Leaving it undone is a
  fine answer.
- **Declare it, or write it down.** What mise can't declare, such as a
  sign-in, is a numbered step in the machine's guide, not a script. A hook is
  a last resort, and a few lines at most.
- **The latest versions, at their defaults.** Tools come from mise at
  `"latest"`, with no pins, and the system's packages hold only what doesn't
  suit mise. Change a default only when it does harm.
- **Upkeep goes in the `update` task**, not in a timer or a service.
- **Skills and global instructions are for Pi alone.** Claude Code, Codex and
  Antigravity run stock, so put nothing in `~/.agents/skills`, which the last
  two also read.
- **Short comments and guides**, with only what the user needs to know.
  Comments go on lines of their own, and text wraps at about 80 columns.

## Make the change

1. **Check the checkout.** If it isn't on `main`, or has changes, ask whether
   to build on them, start afresh, or
   [save them](references/push-and-pull.md) first. Otherwise, run
   `git pull --ff-only`.
2. **Read** the files you'll change, the guides of the machines affected, and
   the docs of each tool involved.
3. **Propose it, and wait.** Say what each machine gets or loses, quote the
   lines that show a choice, and list what the user does by hand. Point out
   anything unconventional, and anything they may be missing. Change nothing
   until they confirm.
4. **Make it on a branch**, and update README.md, the guides and this skill
   wherever they describe it. If it needs something you didn't propose, ask
   first.
5. **[Check it](#check-it)**, then open [the pull request](#the-pull-request).
   Watch CI with `gh pr checks --watch`, and fix what fails. If it reports no
   checks, CI hasn't started yet: run it again. Don't merge.
6. **Tell the user** what changed, with the link. Always end with the commands
   to run on the machine they're on once it's merged, in order, and give them
   again if they tell you they merged it:
   - **To get the change:** `update`, after `git switch main` if the checkout
     is still on the branch.
   - **To remove what it drops:** `update` removes only skills and dotfiles.
     Anything else stays installed, so give the command for each, such as
     `mise prune <tool>`, `brew uninstall <package>`, `pi remove <source>` or
     `gh extension remove <name>`. Say if one has to run before `update`.

## Check it

Run `git add -A` first, since mise links only the dotfiles Git tracks. CI
checks the syntax, the schema and for secrets, with the commands in
`.github/workflows/ci.yml`. What it doesn't do is a dry run, so do one for
each machine affected, from the repository's root, in a throwaway home:

```sh
t=$(mktemp -d) && mkdir "$t/home" &&
  env HOME="$t/home" MISE_CONFIG_DIR="$PWD" MISE_STATE_DIR="$t/state" \
    MISE_DATA_DIR="$t/data" MISE_CACHE_DIR="$t/cache" \
    mise -C "$t" bootstrap -E mac-mini --dry-run
```

ubuntu-vps's needs Linux. On macOS, omarchy-vm's skips its Linux-only parts.

## The pull request

One for each request. The title is imperative, like "Add ripgrep". The body:

```markdown
## What changed

- What each machine gets or stops getting, and why.

## Checked

- Each check and its result, and any that couldn't run, with why.

## Applying it

- **Try it** on <machine>, before merging: `mise bootstrap` in a checkout on
  this branch, after any step it needs first.
- **Merge it** once CI passes, from that checkout:
  `gh pr checks --watch && gh pr merge --squash --delete-branch`.
- **Finish it**: run `update` on each machine. To remove what this drops:
  <each machine's commands, or "nothing">.
```
