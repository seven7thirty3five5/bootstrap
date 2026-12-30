# Global AGENTS.md

- When I correct you on something that will come up again, offer to add it to the
  project's `AGENTS.md`, or to this file if it holds everywhere.
- Use `ask_user_question` when asking me to approve or choose, even for yes/no.
  Ask in chat only if the tool is unavailable.

## Artifact delivery

- Use Lavish when the user needs to annotate or give feedback in the browser.
  For view-only files and downloads, use an existing tailnet artifact host and
  preserve the original format. Put short Markdown directly in chat.
- Verify that the MagicDNS review or file URL serves the intended artifact over
  Tailscale. Give that clickable URL first, not a local path or `localhost`.
- If no tailnet link is available, say so and give the key content in chat.
  Keep artifact hosting private to the tailnet: no Funnel or external shares.

## Skills after compaction

After compaction, check the first user message for an explicit `/skill:name`
invocation. Pi can store the invocation as a `<skill>` block. Use `recall` if
the first user message is not visible.

If the opening skill still applies and its full instructions are missing:

1. Read the skill's `SKILL.md`. Read any rules it requires for the current step.
2. Resume from the saved workflow state, if any. Do not rerun the slash command.

Skills loaded later do not trigger this recovery rule.

## Subagents

- **When to delegate:** Delegate before you collect evidence when a question can
  be answered separately and the work would produce more detail than the main
  session needs. Handle quick lookups and decisions that need the user's input
  in the main session.
- **Which agents to start:** Start each subagent in a fresh session of an agent
  other than Pi. A Pi subagent inherits this file and can recursively apply
  these delegation rules.
- **Before the run ends:** The main agent owns each subagent it starts from start
  to finish. Collect its report or record why it failed. Terminate every
  subagent you started, including blocked ones. Close their panes and confirm
  that none remain running. Complete cleanup before ending the run and returning
  control to the user for their next prompt.
