# Update this machine

Read this for a direct machine-update request or after the user approves the
offer in [After a merge](PUSH-AND-PULL.md#after-a-merge).

1. For a direct request without a PR, require a clean `main` tracking
   `origin/main`. Fetch `origin main`, record the fetched `origin/main` commit
   ID, and verify that it contains `HEAD`. Stop on any failure. Then ask for
   approval as `SKILL.md` says. After an approved post-merge offer, use the
   checkout and commit IDs from [After a merge](PUSH-AND-PULL.md#after-a-merge).
2. Load the `multiplex` skill. Open a new fish shell in a pane to the right of
   your own pane and leave it open for review. If you cannot open it, report
   the blocker and give the manual commands. Let the user handle any password
   or sign-in prompt in that pane.
3. Run `update` in the new shell. Capture its output and exit status; a
   shell prompt alone does not verify success. This command expands the fish
   abbreviation and prints the status:

   ```fish
   mise -C ~ run update; printf 'update exit: %s\n' $status
   ```

   Verify in `~/.config/mise` that `main` still tracks and matches `origin/main`,
   the checkout is clean, and `HEAD` contains the fetched commit and the PR
   merge commit, if there is one. A zero exit status alone is not enough.
4. Run `doctor` in the same pane after `update` finishes, even if `update`
   failed, if the shell is still available:

   ```fish
   mise -C ~ run --skip-tools doctor; printf 'doctor exit: %s\n' $status
   ```

   Read the output. Require a zero exit status and a pass for every applicable
   check. Ignore checks for another OS, not checks skipped for other reasons.
5. Report the resulting commit and whether `update`, the Git verification,
   and `doctor` passed. For each failure, use the pane output and read-only
   checks to find the cause. Give the failing step or check, what was applied,
   and what the user should do next. State what you could not verify. Do not
   retry, repair, or reboot without separate approval.
