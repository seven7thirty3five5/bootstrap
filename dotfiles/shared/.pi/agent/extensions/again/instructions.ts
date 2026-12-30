// What the agent is told to do.
import { PLAN } from "./plan.ts";

const MAX_LENGTH = 2000;

// Stands for the whole prompt in the new one, so that a long one doesn't have
// to be repeated.
export const SAME = "<same-prompt/>";

// What Git knew before a prompt.
export interface GitState {
	head: string;
	status: string;

	// A commit with what wasn't committed, if anything.
	stash: string;
}

export interface Facts {
	command: "redo" | "restart";
	hint: string;
	prompt: string;
	hasImages: boolean;

	// Whether the agent still sees all it did since that prompt.
	seesAll: boolean;

	sessionFile?: string;
	before?: GitState;
	now?: GitState;
}

// Says where to find what was overwritten or deleted.
function describePlaces({ before, now, sessionFile }: Facts): string {
	const parts: string[] = [];
	if (before) {
		const head = before.head && `\`HEAD\` was ${before.head}, and `;
		parts.push(`Before that prompt, ${head}\`git status --short --branch\` said:
${before.status}`);
	}
	if (before?.stash)
		parts.push(`${before.stash} has the files that Git tracks as they were then, and
\`${before.stash}^2\` has what was staged. \`git restore --source=${before.stash} <path>\`
puts a whole file back, so use it only if every difference in it comes from you,
and edit the file otherwise.`);
	if (now?.stash)
		parts.push(
			`${now.stash} has the same from just now, in case you undo too much.`,
		);
	const file = sessionFile
		? `
\`${sessionFile}\` has all of it, also what you don't see anymore, with each
result on the line after its call.`
		: "";
	const other = before ? "other " : "";
	parts.push(`There's no ${other}copy of my files from before that prompt. What you
overwrote or deleted can still be in this session, from its very start: in what
you read, wrote or edited, or in what a command printed. Take the newest of
those.${file}
Or it's in Git: in a commit, another ref such as pi-rewind's
\`refs/pi-checkpoints\`, a remote, the staging area, the reflog, or what
\`git fsck --unreachable --no-reflogs\` lists. If it's nowhere, don't make it up,
since it's permanent then.`);
	return parts.join("\n\n");
}

export function instructions(facts: Facts): string {
	const { command, hint, prompt, hasImages, seesAll, sessionFile } = facts;
	const isRedo = command === "redo";
	const isLong = prompt.length > MAX_LENGTH;
	const failed = isRedo ? "Your last turn" : "This session";
	const lookUp = `
   You don't see all you did anymore, so look it up first:
   \`grep '"toolCall"' "${sessionFile}"\``;
	const others = ", but not the tasks of my other prompts";
	const long = `
     It's long, so write ${SAME} where all of it should be repeated.`;
	const attached = `
     My images are attached to it again.`;

	return `I ran /${command}. ${failed} went wrong, so undo it. Don't try again
yourself. A new agent does that, which gets the prompt you write in step 7 and
remembers nothing.

Nothing is changed before I've said yes to your plan, which is one call of
\`${PLAN}\` with the list of all steps. Outside of it, only plain commands run
that are sure to just read, such as \`git status && ls -la\`, without \`$(…)\`,
loops, scripts or redirections. So look around with those first.
${hint ? `\nMy remark: ${hint}\n` : ""}
<prompt>
${isLong ? `${prompt.slice(0, MAX_LENGTH)}…` : prompt}
</prompt>

1. Work out what went wrong and why.
2. List every lasting effect you had since that prompt, not only in files:
   commits, branches, stashes, pushes, deployments, messages, installs, running
   processes, and anything outside the project.${!seesAll && sessionFile ? lookUp : ""}
3. Compare that line by line with what's different now, and if you pushed, with
   what's on the remote. What doesn't come from one of your commands or edits is
   mine, even if it's in the same file or in one of your commits. It has to
   stay, so tell me about it.
4. Work out how to undo each of your effects, by the first of these tiers that's
   possible:
   - erased: as if it never happened. Remove a commit instead of reverting it,
     and delete what you created. What only Git's reflog still has can stay.
   - reversed: it's right again, but a trace stays. That's the best there is for
     what others may have seen, such as a pushed commit or a deployment. Remove
     such a commit there too, and only revert it if others have built on it.
   - manual: you have no way to undo it, but I do, such as a setting on a
     website.
   - permanent: nobody has, such as a mail that was sent.
5. Tell me briefly what went wrong. If you need a decision or a fact from me,
   ask, and end your turn. Otherwise call \`${PLAN}\` with every step that
   changes something, also a push, and with what's manual or permanent, so that
   I'm asked only once. I want to read that list at a glance, so keep it short,
   but say so if a step can't be taken back or reaches other people.
6. Check that nothing else is left, or still running. If something is manual,
   give me a checklist for it, end your turn without a new prompt, and go on once
   I've answered.
7. Then end with my prompt, rewritten for the new attempt, in <new-prompt> tags
   on lines of their own. It's sent in my name, and the new agent sees nothing
   but what's between the tags, so all of this has to be in there:
   - what the prompt above asks for, with ${hint ? "my remark and " : ""}what I said
     about it later worked in${isRedo ? "" : others}.${isLong ? long : ""}${hasImages ? attached : ""}
   - what you learned: what to avoid and why, and facts that save time, but no
     secrets.
   - what's still different from before.

I'm shown that prompt once a reply has it, so leave it out until nothing is left
to do, and write it again if I add something.

${describePlaces(facts)}`;
}
