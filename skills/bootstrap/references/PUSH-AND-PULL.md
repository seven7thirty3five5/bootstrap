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
6. Follow [Return to main](../SKILL.md#return-to-main), then tell the user the
   PR link. Returning to `main` takes unmerged linked dotfile changes out of
   use until the user lands the save or checks out the PR branch again.

## Land

Merge a save only if the user asks for it. A change that you made yourself is
always theirs to merge.

1. **Identify the save PR** and check it with `gh pr checks <PR>`. Use its
   link or number because the checkout may already be on `main`.
2. **Merge it** with `gh pr merge <PR> --squash --delete-branch` after CI
   passes. If it is already merged, skip the merge command. Follow
   [Return to main](../SKILL.md#return-to-main), then run `git pull --ff-only`
   only if the checkout is clean and on `main`.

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
- **`no such ref was fetched`:** check whether GitHub shows the PR as merged.
  If so, follow [Return to main](../SKILL.md#return-to-main) and retry the pull
  only once the checkout is clean and on `main`.
