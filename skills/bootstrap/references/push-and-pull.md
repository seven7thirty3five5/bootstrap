# Push and pull the user's edits

For when the user asks to save edits they made on a machine, to land a save,
or to bring a machine's checkout up to date. The edits are theirs and already
made, so there's nothing to propose, and SKILL.md's Make the change doesn't
apply. Its Rules do.

Work in `~/.config/mise`, on the machine the edits are on, and do only the
part the user asks for: saving stops at the pull request unless they also ask
to land it.

## How an edit gets into the checkout

- A dotfile in `~` is a link into `dotfiles/shared/`, so editing one edits
  the checkout.
- Claude Code's, Codex's, Antigravity's, Pi's and fresh's settings files
  aren't links, so an edit to one in `~` never reaches the checkout. For every
  machine to get it, the key goes in the file at the same path in
  `dotfiles/shared/`.
- `update` brings in GitHub's `main` only while the checkout is on `main`
  with no edits waiting. So an edit left unsaved, or a save left unlanded,
  stops the machine's updates of this repository.

## Save: open a pull request

1. **See what's there:** `git status --short --branch` and `git diff`.
   - Nothing changed: say so, and stop.
   - Not on `main`: an earlier save or change is unfinished. Read its pull
     request with `gh pr view`, and ask whether to add these edits to it, by
     committing and pushing on that branch, or to land it first.
   - Untracked files: Git commits, and mise links, only files Git tracks. Ask
     which ones belong, and `git add` those.

2. **Read the diff for anything private**, as SKILL.md's Rules say. If
   something is, tell the user and leave it uncommitted.

3. **Check it**, with each check of SKILL.md's Check it that applies to the
   files edited.

4. **Start a branch from GitHub's `main`**, named for the edit, which carries
   the edits along:

   ```sh
   git fetch origin
   git switch --no-track --create name-the-machine-in-the-prompt origin/main
   ```

   If Git refuses because `main` changed the same file, stop and tell the
   user. Don't stash or discard their edits to get past it.

5. **Commit, push and open the pull request.** The message is the pull
   request's title, written as SKILL.md's The pull request says:

   ```sh
   git commit --all --message "Name the machine in the prompt"
   git push --set-upstream origin HEAD
   gh pr create --fill
   ```

6. **Watch CI** with `gh pr checks --watch`. If it reports no checks, CI
   hasn't started yet: run it again. If a check fails, tell the user what
   failed and what would fix it, and fix it on the branch once they agree.

7. **Tell the user** the pull request's link, and that `~/.config/mise` stays
   on the save's branch until it's landed, where `update` can't pull.

## Land: merge a save

Only when the user asks you to land or merge it. Merging a change you made
yourself stays theirs to do.

1. **Check CI passed:** `gh pr checks`, from the save's branch.

2. **Merge it**, which squashes the branch into one commit on `main`, deletes
   the branch on GitHub and here, switches to `main` and pulls:

   ```sh
   gh pr merge --squash --delete-branch
   ```

3. **If the user already merged it on GitHub's site**, only the checkout is
   left to put back:

   ```sh
   git switch main
   git pull --ff-only
   git branch -D name-the-machine-in-the-prompt
   ```

4. **Tell the user** that each other machine gets it at its next `update`. On
   this machine a dotfile's edit is already in place. An edit to a config
   isn't applied until they run `update`.

## Pull: bring a checkout up to date

`update` pulls and then applies, and applying is the user's to run. To bring
in GitHub's `main` alone, on `main`:

```sh
git pull --ff-only
```

Linked dotfiles change at once. Everything else, such as a tool or a package,
waits for the user's next `update`.

| What Git says | Why | What to do |
| --- | --- | --- |
| `cannot pull with rebase: You have unstaged changes` | Edits are waiting | [Save](#save-open-a-pull-request) them first, or ask the user what they are |
| `no such ref was fetched` | The checkout is on a save's branch that was merged and deleted on GitHub | Step 3 of [Land](#land-merge-a-save) |
