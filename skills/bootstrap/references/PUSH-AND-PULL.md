# Save, land, and update

Use this file to save the user's edits, land a save, handle a reported merge,
or update a checkout or machine. The rules in `SKILL.md` apply, but its steps
for proposing changes do not. An update still needs separate approval.

Work in `~/.config/mise` on the machine the request concerns. A save ends at
the open pull request unless the user also asks you to land it.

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
   passes. If it is already merged, skip the merge command.
3. Follow [After a merge](#after-a-merge).

## After a merge

1. Check that GitHub marks the named PR as merged. Record its merge commit ID.
2. Follow [Return to main](../SKILL.md#return-to-main) if the checkout is on the
   PR branch. Stop if the checkout is not on `main` or does not track
   `origin/main`.
3. Run `git fetch origin main`. Stop if the fetch fails. Record the fetched
   `origin/main` commit ID. Use `git merge-base --is-ancestor` to check that it
   contains both `HEAD` and the PR merge commit. Stop if either check fails.
4. If the checkout is clean, go to step 6 and let `update` do the pull.
   Otherwise, accept only unstaged edits to tracked files that you changed to
   preview this PR. Stop if there are other edits, staged changes, or untracked
   files. Use `git diff --quiet origin/main -- PATHS` to check the exact preview
   paths. If any differ from `origin/main`, stop. Otherwise, stage only those
   paths with `git add -- PATHS`.
5. Run `git merge --ff-only origin/main` to reconcile the preview. If it fails
   and `HEAD` did not move, unstage only the paths from step 4 with
   `git restore --staged -- PATHS`. Report any failure and stop. Proceed only
   with a clean checkout.
6. Offer to run `update` and `doctor` on this machine, as `SKILL.md` says.
   If the user approves, read [Update this machine](UPDATE.md). If they
   decline, run `git merge --ff-only origin/main` on the clean checkout if it
   is still behind, then give the manual `update` command. If the fast-forward
   fails, report the blocker instead. Give the commands for the other affected
   machines as step 7 of `SKILL.md` says.

## Update a checkout

For a merged bootstrap PR, follow [After a merge](#after-a-merge). If the user
wants only the latest files, pull them on `main` without running `update`:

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
