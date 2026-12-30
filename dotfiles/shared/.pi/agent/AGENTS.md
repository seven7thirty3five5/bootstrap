# Global AGENTS.md

- When I correct you on something that will come up again, offer to add it to the
  project's `AGENTS.md`, or to this file if it holds everywhere.
- Use `ask_user_question` when asking me to approve or choose, even for yes/no.
  Ask in chat only if the tool is unavailable.

## Skills after compaction

After compaction, check the first user message for an explicit `/skill:name`
invocation. Pi can store the invocation as a `<skill>` block. Use `recall` if
the first user message is not visible.

If the opening skill still applies and its full instructions are missing:

1. Read the skill's `SKILL.md`. Read any rules it requires for the current step.
2. Resume from the saved workflow state, if any. Do not rerun the slash command.

Skills loaded later do not trigger this recovery rule.
