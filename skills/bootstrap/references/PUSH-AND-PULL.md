# Push and pull the user's edits

This file is for three requests: save edits that the user made on a machine,
land a save, or update the checkout of a machine. The edits are the user's own
work, so propose nothing. The rules in `SKILL.md` apply, but its steps do not.

Work in `~/.config/mise`, on the machine that has the edits. Do only the part
that the user asks for. A save ends at the open pull request, unless the user
also asks you to land it.

## Where the edits are

- An edit to a linked dotfile in `~` is already in the checkout.
- Claude Code, Codex, Antigravity and fresh also write their own settings
  files, so those files are not links. An edit to one in `~` never reaches the
  checkout. To give it to every machine, put the key in the file at the same
  path in `dotfiles/shared/`.

## Save

1. **Look at the edits,** with `git status --short --branch` and `git diff`.
   - If nothing changed, say so, and stop.
   - If the checkout is not on `main`, an earlier change is not finished. Read
     its pull request. Ask the user whether to add these edits to it, or to
     land it first.
   - If there are untracked files, ask which ones belong to the save. Add
     those with `git add`, because mise links only the files that Git tracks.
2. **Look for private details in the diff.** If there are any, tell the user,
   and do not commit them.
3. **Check the edits,** as "Check" in `SKILL.md` says. Stage only the files that
   belong to the save.
4. **Start a branch from the latest `main` on GitHub.** This command keeps the
   edits:

   ```sh
   git fetch origin
   git switch --no-track --create <branch> origin/main
   ```

   If Git refuses, `main` changed the same file. Stop, and tell the user. Do
   not stash or discard their edits.
5. **Commit, push and open the pull request,** as "The pull request" in
   `SKILL.md` says. Wait for CI. If a check fails, tell the user the cause and
   the correction. Make the correction after they agree.
6. **Tell the user** the link. Also say that the checkout stays on this branch
   until the save lands. Until then, `update` cannot get the latest `main`.

## Land

Merge a save only if the user asks for it. A change that you made yourself is
always theirs to merge.

1. **Make sure that CI passes,** with `gh pr checks` on the branch of the save.
2. **Merge it.** This command also deletes the branch and puts the checkout on
   the latest `main`:

   ```sh
   gh pr merge --squash --delete-branch
   ```

   If the user already merged it on GitHub, only correct the checkout:

   ```sh
   git switch main
   git pull --ff-only
   git branch -D <branch>
   ```

3. **Tell the user** what to run on each machine, as step 7 of `SKILL.md` says.
   On this machine, a linked dotfile already has the edit, and an edit to a
   config needs `update`. Every other machine needs `update` for both.

## Update a checkout

`update` pulls and then applies, so the user runs it. If they want only the
latest files, pull them on `main`:

```sh
git pull --ff-only
```

This changes linked dotfiles immediately. All other changes wait for the next
`update`.

If the pull fails:

- **`You have unstaged changes`:** edits wait in the checkout. Ask the user
  whether to save them.
- **`no such ref was fetched`:** the branch of the save is merged and deleted on
  GitHub. Correct the checkout as step 2 of "Land" says.
