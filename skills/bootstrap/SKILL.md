---
name: bootstrap
description: "Change or save the setup of mac-mini, omarchy-vm and ubuntu-vps, or update the current machine."
compatibility: "Requires git, the GitHub CLI with a signed-in account, and internet access. The checks also need mise, and Linux for ubuntu-vps."
disable-model-invocation: true
---

# Change the machines' setup

Change the user's mise config, the repository that sets up their three
machines. You propose a change. After the user approves it, you make it and
open a pull request. The user merges it. Offer to update the current machine
when the user tells you it merged.

**What to work on.** The request is the text that came with the invocation. If
there is none, it is what you and the user last discussed about this setup. If
there is no such discussion, look for edits that wait in the checkout, and
offer to save them. If there are none, ask the user what they want.

| Request | What to do |
| --- | --- |
| A question | Answer it from the configs and the guides. Change nothing |
| The user says they merged a bootstrap PR | Follow [After a merge](references/PUSH-AND-PULL.md#after-a-merge) |
| Update this machine | Follow [Update this machine](references/UPDATE.md) |
| Save the user's own edits, land a save, or update only a checkout | Follow `references/PUSH-AND-PULL.md`, and the rules below |
| Any other change | Follow the steps below |

**Prerequisites.** Check these before you change anything. If one is missing,
say which, and stop:

- The repository: the clone that you are in, or the checkout at
  `~/.config/mise`.
- A `gh` that is signed in and can push to the repository.

**Done.** The pull request is open, CI passes, you have returned the checkout
to `main` or explained why it stayed on the branch, and the user has the PR
link and the commands to run after the merge.

Before you read the configs, load the `mise` skill to learn how mise works and
where its documentation is. Read the page for each mise key, flag and command
that you write, because mise changes often. If you do not have that skill, use
https://mise.jdx.dev/llms.txt. If the two skills disagree, follow this one.

## The repository

`~/.config/mise` is a live Git checkout, and each machine's global mise config.
`README.md` is the overview.

- `conf.d/shared.toml` is the config of every machine. `config.<machine>.toml`
  adds the config of one machine.
- `dotfiles/shared/` has the dotfiles. Most of them are links in `~`, so an
  edit changes the machine immediately.
- `docs/<machine>.md` is the guide of a machine, with the steps that the user
  does by hand.
- The user's own skills are in another repository:
  https://github.com/seven7thirty3five5/skills.

## Rules

- **Apply only with approval.** Run `mise bootstrap` directly only with
  `--dry-run`. Before running [the machine update](references/UPDATE.md), ask
  the user to approve `update` and `doctor` on this machine. Say that `update`
  also upgrades system packages. A reported merge is not approval.
- **Edit the config files by hand.** The `mise` skill recommends commands such
  as `mise use` for this. But `mise use -g` writes `config.toml`, which Git
  ignores, so the other machines never get the change.
- **Support the oldest mise that `min_version` allows.** The mise of Omarchy is
  often behind.
- **Upgrade omarchy-vm only through `omarchy-update`.** Never use
  `mise bootstrap --update`, `--upgrade` or `packages upgrade` for it.
- **On ubuntu-vps, Tailscale signs in before OpenSSH closes.** Another order
  locks the user out. Keep the `post-packages` hook that signs in, and keep
  OpenSSH masked. Never suggest a run that skips this hook. `--only`,
  `--no-hooks` and the `apply` command of one part all skip it.
- **Use `--force-dotfiles` only for the first setup of a machine.** Any other
  run stops at a file that is in the place of a dotfile. Then the user decides
  what to keep. So if you copy a file from `~` to make a new dotfile, the user
  must remove the original before the next run.
- **Make each step safe to repeat,** because every run repeats every hook and
  task.
- **Keep private details out:** secrets, email addresses, IP addresses and
  tailnet names. If a request has a secret, tell the user where to put it on
  the machine.

## What the user wants

The user wants simple configs that all look the same. Write each thing as the
configs already do. Keep the machines the same, unless one must differ. If a
request goes against a point below, say so in the proposal, and let the user
decide.

- **The official way, or none.** Use documented options and mise's own
  sections. If neither mise nor the app has a documented way, keep the
  existing behavior and explain why. Do not add a helper script or wrapper
  to imitate a missing feature. Do not replace a mise step with a hook.
  Do not add background loops or fallbacks that hide failures.
- **Declare it, or write it down.** If mise cannot declare something, such as a
  sign-in, make it a numbered step in the guide of the machine. Use a hook only
  if nothing else works, and keep it to a few lines.
- **The latest versions, with their defaults.** Tools come from mise at
  `"latest"`, without pins. Use the package manager of the system only for what
  does not suit mise. Change a default only if it does harm.
- **Upkeep goes into the `update` task,** not into a timer or a service.
- **Skills and global instructions are for Pi alone.** Claude Code, Codex and
  Antigravity keep their defaults. Leave `~/.agents/skills` empty, because the
  last two also read it.
- **Short comments and guides.** Write only what the user needs to know. Put a
  comment on its own line. Wrap text at about 80 columns.

## Steps

1. **Look at the checkout.** If it is on `main` without changes, get the latest
   `main` with `git pull --ff-only`. If it is not, ask the user what to do:
   build on that work, start again from `main`, or save the edits first. If the
   pull fails, tell the user why, and stop.
2. **Read** the files that you will change, the guides of the machines that the
   change affects, and the documentation of each tool.
3. **Propose the change, and wait for the user's yes.** Until then, change
   nothing. Say:
   - what each machine gets or loses
   - which lines you will write, where they show a choice
   - what the user must do by hand
   - what is unusual, and what the user possibly did not think of.
4. **Make the change on a new branch**, unless the user chose to build on an
   open PR. Also correct `README.md`, the guides and this skill where they
   describe it. If the change needs something that you did not propose, ask
   first.
5. **Check it,** as "Check" below says. Correct what fails, and check again.
6. **Commit, push and open the pull request,** as "The pull request" below
   says. Wait for CI, and correct what fails. If `gh pr checks --watch` reports
   no checks, CI has not started, so run it again. Leave the merge to the user.
   Follow [Return to main](#return-to-main) before reporting back.
7. **Tell the user** what changed, and give the link. Ask them to tell you
   when they merge it so you can offer to update this machine. Always end with
   the commands that bring each affected machine back in sync after the merge,
   the current one first. Give shared commands once and name the machines they
   apply to.
   - **To get the change:** `update`. Include
     `git -C ~/.config/mise switch main` only for a machine still on the PR branch.
   - **To remove what the change drops:** `update` removes only skills and
     dotfiles. Give the command for each other thing, such as
     `mise prune <tool>`, `brew uninstall <package>`, `pi remove <source>` or
     `gh extension remove <name>`. The command can differ between machines,
     because their package managers do. Say if one must run before `update`.

## Return to main

After CI passes on an open bootstrap PR, switch the local checkout back to
`main`. The PR stays open.

Run `git switch main` only from that PR's branch and only if
`git status --porcelain` is empty. If the checkout is already on `main`, do
nothing. If there are edits, the branch is unrelated, the user asked to keep
it for testing, or Git refuses the switch, leave it alone and say why. Never
stash, discard edits, or delete a branch to make the switch work. Returning to
`main` before the merge does not authorize an update.

## Check

1. Run `git add -A` first, because mise links only the dotfiles that Git
   tracks.
2. Do a dry run for each machine that the change affects. This command keeps it
   away from the real home folder. Run it from the root of the repository:

   ```sh
   t=$(mktemp -d) && mkdir "$t/home" &&
     env HOME="$t/home" MISE_CONFIG_DIR="$PWD" MISE_STATE_DIR="$t/state" \
       MISE_DATA_DIR="$t/data" MISE_CACHE_DIR="$t/cache" \
       mise -C "$t" bootstrap -E mac-mini --dry-run
   ```

   The dry run of ubuntu-vps needs Linux. On macOS, the dry run of omarchy-vm
   skips the parts that are only for Linux.
3. Compare the diff with the rules, and with what the user approved.

CI does the other checks. `.github/workflows/ci.yml` has their commands. If you
cannot do a check, say so in the pull request.

## The pull request

Open one for each request. If you built on work that already has a pull request,
update that one. Its title is an instruction, such as "Add ripgrep".
Its body has this form:

```markdown
## What changed

- What each machine gets or loses, and why.

## Checked

- Each check and its result. Each check that could not run, and why.

## Applying it

- **Try it** on <machine>, before the merge: switch `~/.config/mise` to this
  branch, and run `mise bootstrap`, after any step that it needs first.
- **Merge it** after CI passes. Use the PR link or number even from `main`:
  `gh pr checks <PR> --watch && gh pr merge <PR> --squash --delete-branch`.
- **Finish it:** tell Pi when it merges to get an offer to update the current
  machine, or run `update` yourself on each machine. If a checkout is still on
  the PR branch after testing, return it to `main` first. To remove what this
  drops: <the commands for each machine, or "nothing">.
```
