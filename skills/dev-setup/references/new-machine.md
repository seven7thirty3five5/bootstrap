# A new machine

Ask the user first: the machine's name, what it is and runs, how it's
reached, and what it gets beyond what every machine does. Name it as the
others are, lowercase and hyphenated, for what it is: `mac-mini`,
`ubuntu-vps`.

## Add it

1. **`config.<machine>.toml`**, in the shape of the closest config:
   - A first comment: `# <machine>: <what it is>. mise reads this file on
     top of conf.d/shared.toml.`
   - Its system's packages: fish and git at least, since fish is the login
     shell and git clones this repository.
   - Apps its system lacks, from their install scripts, in a `pre-packages`
     hook.
   - Tailscale, and on Linux, a firewall rule that lets the tailnet in.
   - A `[tasks.update]`, in the order the others use.
2. **`docs/<machine>.md`**, in the shape of the closest guide, with the same
   sections: What it gets, Set it up (Run mise, Finish what mise can't, Sign
   in), Keep it up to date, Change it, Check on it, Rebuild or retire it, and
   Notes. Its bootstrap step runs:

   ```sh
   mise bootstrap --adopt seven7thirty3five5/bootstrap -E <machine> --save-env --force-dotfiles
   ```

   To try the machine before merging, the pull request says to adopt the
   branch instead: `--adopt 'seven7thirty3five5/bootstrap?ref=<branch>'`.

3. **A Tailscale tag**, such as `tag:<role>`. Its sign-in step says to add the
   tag to the tailnet policy in the Tailscale admin console if the sign-in
   refuses it.
4. **README.md:** a row in the machines table, its place in the setup order,
   a column in Where updates come from, and a line in the layout.
5. **Check it** with a dry run with `-E <machine>`. CI already checks every
   `config.*.toml`.

## Retire one

1. Delete its config and guide, its row, column and layout line in README.md,
   and anything else that names it: search for its name.
2. In the pull request, list what the user does by hand: `gh auth logout` on
   the machine, remove it from the Tailscale admin console's Machines page,
   and delete it at its provider, if it has one.
