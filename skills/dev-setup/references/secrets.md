# Secrets

Nothing secret goes in this repository. It's on GitHub, every machine pulls
it, and CI's gitleaks fails on a secret. That means no API keys, tokens,
passwords or private keys, and no tailnet names, IP addresses or email
addresses.

## Where a secret goes instead

- **A sign-in** is a step in the guide, and the app keeps its own token: gh in
  the system's keyring, or on the VPS in `~/.config/gh/hosts.yml`, and the
  agents in their own config.
- **An API key** goes where its app reads it, outside this repository: the
  app's own config file or its sign-in, with a guide step saying where. For
  example, pi-web-access reads its keys from `web-search.json`, in Pi's config
  folder.
- **An environment variable every shell needs** goes in that machine's
  `~/.config/mise/config.local.toml`, under `[env]`: mise reads it, and Git
  ignores `*.local.toml`. A guide step says to create it.
- mise has two ways to handle secrets, neither used here yet: secret inputs,
  https://mise.jdx.dev/bootstrap/secrets.html, which write a key into a file
  from a prompt (`--prompt-secrets`) or the environment and never store it,
  and encrypted `[env]` secrets, https://mise.jdx.dev/environments/secrets/.
  Suggest one if a key has to reach every machine, and ask first.

## Handling one

- Don't ask the user to paste a secret into the chat or onto a command line,
  where atuin would keep it in fish's history. Point them at the file to
  edit, or the app's own prompt.
- If one reaches a commit, stop and tell the user. It has to be revoked and
  replaced: removing it from the history doesn't take it back from GitHub.
