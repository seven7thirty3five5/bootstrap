// /redo undoes what Pi did since your last prompt, and /restart what it did in
// the whole session. Pi lists the steps, which run once you've said yes. Then a
// new session tries the prompt again, knowing what went wrong.
//
// Before each prompt, a line in the session's file notes the commit you're on,
// what `git status` says, and a commit that `git stash create` makes of your
// uncommitted edits. Git keeps that one in .git, on no branch, for at least two
// weeks. Nothing keeps the contents of files that Git doesn't track.
import type {
	ExtensionAPI,
	ExtensionCommandContext,
	SessionEntry,
} from "@earendil-works/pi-coding-agent";
import { type GitState, instructions, SAME } from "./instructions.ts";
import {
	createPlanTool,
	INSTEAD,
	isAgreed,
	LIST,
	PLAN,
	renderList,
	shorten,
} from "./plan.ts";
import { findUnsure } from "./readonly.ts";

type Entry<T extends SessionEntry["type"]> = Extract<SessionEntry, { type: T }>;
type ForkOptions = NonNullable<Parameters<ExtensionCommandContext["fork"]>[1]>;
type ForkContext = Parameters<NonNullable<ForkOptions["withSession"]>>[0];
type Command = "redo" | "restart";

// Comes before a prompt, and has what Git knew then.
const STATE = "pi-again-state";

// What the agent is told to do. Its details have the prompt it's about.
const UNDO = "pi-again";

// The extension in the newest session. It's loaded again for each.
const LATEST = Symbol.for("pi-again");
const shared = globalThis as { [LATEST]?: ExtensionAPI };

// Tools that only look or ask, or that only call other tools, each of which is
// checked by itself. The last three come with Pi's packages in shared.toml.
const HARMLESS = [
	"read",
	"grep",
	"find",
	"ls",
	"codemode",
	"tool_search",
	PLAN,
	"ask_user_question",
	"todo",
	"bg_status",
];

const isUndo = (entry: SessionEntry): entry is Entry<"custom_message"> =>
	entry.type === "custom_message" && entry.customType === UNDO;
const isState = (
	entry: SessionEntry,
): entry is Entry<"custom"> & { data?: GitState } =>
	entry.type === "custom" && entry.customType === STATE;
const contentOf = (entry: SessionEntry) =>
	entry.type === "message" && entry.message.role === "user"
		? entry.message.content
		: undefined;
const textOf = (content: string | { type: string; text?: string }[] = "") =>
	typeof content === "string"
		? content
		: content.map((part) => part.text ?? "").join("\n");

// Finds the prompts. What was sent while the agent worked comes right after a
// tool's result.
function findPrompts(branch: SessionEntry[]) {
	let isWorking = false;
	return branch.filter((entry) => {
		if (entry.type !== "message") return false;
		const { message } = entry;
		if (message.role === "toolResult") isWorking = true;
		if (message.role === "assistant")
			isWorking = message.stopReason === "toolUse";
		return message.role === "user" && !isWorking;
	});
}

// Picks the prompt to try again.
async function pickTarget(
	command: Command,
	branch: SessionEntry[],
	ctx: ExtensionCommandContext,
) {
	const prompts = findPrompts(branch);
	const last = prompts.at(-1);
	if (command === "restart" || !last) return prompts[0];
	const undo = branch.findLast(isUndo);
	if (!undo || branch.indexOf(undo) > branch.indexOf(last)) return last;

	// An earlier /redo wasn't finished, so the last prompt can be an answer to
	// the agent.
	const { target } = undo.details as { target: string };
	const choices = [prompts.find(({ id }) => id === target) ?? last, last];
	const texts = choices.map((entry) => shorten(textOf(contentOf(entry)), 80));
	const text = await ctx.ui.select("Try which prompt again?", texts);
	return text ? choices[texts.indexOf(text)] : null;
}

// Finds the new prompt in the agent's last reply, also after `7.`, unless that
// was cut off.
function findNewPrompt(branch: SessionEntry[]) {
	const last = branch.findLast((entry) => entry.type === "message")?.message;
	if (last?.role !== "assistant" || last.stopReason !== "stop")
		return undefined;
	return textOf(last.content)
		.match(
			/(?:^[^\p{L}\n]*<new-prompt>|<new-prompt>\s*\n)([\s\S]+)<\/new-prompt>/mu,
		)?.[1]
		?.trim();
}

export default function (pi: ExtensionAPI) {
	shared[LATEST] = pi;
	const planTool = createPlanTool(pi);
	pi.registerEntryRenderer(LIST, renderList);

	// Waits until the agent is done, and tries again if it wrote a new prompt.
	let retry: (() => Promise<void>) | undefined;
	let retrying: Promise<void> | undefined;

	async function readGit(cwd: string): Promise<GitState | undefined> {
		const git = (...args: string[]) => pi.exec("git", args, { cwd });
		const status = await git(
			"--no-optional-locks",
			"status",
			"--short",
			"--branch",
		);
		if (status.code !== 0) return undefined;
		const head = await git("rev-parse", "--short=12", "--verify", "HEAD");

		// Puts what isn't committed in a commit of no branch, and touches nothing
		// else. Fails in a conflict.
		const stash = await git("stash", "create");
		return {
			head: head.stdout.trim(),
			status: status.stdout.trimEnd().slice(0, 2000),
			stash: stash.code === 0 ? stash.stdout.slice(0, 12) : "",
		};
	}

	pi.on("before_agent_start", async (event, ctx) => {
		// Fails if you've left that session.
		retrying = retry?.().catch(() => {});

		if (event.messageType === "user")
			pi.appendEntry(STATE, await readGit(ctx.cwd));
	});

	pi.on("session_start", (_event, ctx) => {
		if (ctx.sessionManager.getEntries().some(isUndo)) pi.registerTool(planTool);
	});

	// Once the undoing has started, nothing is changed but by a plan that you've
	// agreed to.
	pi.on("tool_call", ({ toolName, input, parentToolCallId }, ctx) => {
		if (!ctx.sessionManager.getBranch().some(isUndo)) return;
		if (isAgreed(parentToolCallId) || HARMLESS.includes(toolName)) return;
		const tool = pi.getAllTools().find(({ name }) => name === toolName);
		if (tool?.annotations?.readOnlyHint) return;
		const unsure =
			toolName === "bash" ? findUnsure(String(input.command)) : toolName;
		if (unsure === undefined) return;
		return {
			block: true,
			reason: `Nothing ran, since \`${shorten(unsure, 200)}\` isn't sure to only read.
Look around with plainer commands, or put it in ${PLAN}.`,
		};
	});

	async function start(
		command: Command,
		hint: string,
		ctx: ExtensionCommandContext,
	) {
		if (!ctx.hasUI)
			return console.error(
				`/${command} doesn't work here, since it has to ask you.`,
			);
		pi.registerTool(planTool);
		if (!pi.getActiveTools().includes(PLAN))
			return ctx.ui.notify(
				`/${command} needs the tool ${PLAN}, so add it to --tools.`,
				"warning",
			);
		if (!ctx.isIdle()) ctx.abort();
		await ctx.waitForIdle();
		const branch = ctx.sessionManager.getBranch();
		const target = await pickTarget(command, branch, ctx);
		if (target === null) return;
		if (!target)
			return ctx.ui.notify("There's nothing to try again yet.", "warning");

		const prompt = textOf(contentOf(target));
		const images = branch
			.slice(branch.indexOf(target))
			.map(contentOf)
			.flatMap((content) => (typeof content === "object" ? content : []))
			.filter((part) => part.type === "image");

		// This also has what happened on branches that were left with /tree.
		const entries = ctx.sessionManager.getEntries();
		const since = entries.slice(
			entries.findIndex(({ id }) => id === target.id),
		);
		const seesAll = since.every(
			(entry) => entry.type !== "compaction" && branch.includes(entry),
		);

		const mark = branch
			.slice(0, branch.indexOf(target))
			.findLast((entry) => contentOf(entry) !== undefined || isState(entry));
		const content = instructions({
			command,
			hint: hint.trim(),
			prompt,
			hasImages: images.length > 0,
			seesAll,
			sessionFile: ctx.sessionManager.getSessionFile(),
			before: mark && isState(mark) ? mark.data : undefined,
			now: await readGit(ctx.cwd),
		});

		const tryAgain = async () => {
			await ctx.waitForIdle();
			const found = findNewPrompt(ctx.sessionManager.getBranch());
			if (!found || retry !== tryAgain) return;
			const text = (
				await ctx.ui.editor(
					"Try again with this prompt?",
					found.replaceAll(SAME, () => prompt),
				)
			)?.trim();
			if (!text) return ctx.ui.notify(INSTEAD);
			if (retry !== tryAgain) return;
			retry = undefined;
			const { model } = ctx;
			const thinkingLevel = pi.getThinkingLevel();
			const draft = ctx.ui.getEditorText();
			let next: ForkContext | undefined;
			try {
				await ctx.fork(target.id, {
					withSession: async (fresh) => {
						next = fresh;
					},
				});
				if (!next) throw new Error("another extension stopped the fork");

				// The fork would go back to the model from before the prompt.
				if (model) await shared[LATEST]?.setModel(model);
				shared[LATEST]?.setThinkingLevel(thinkingLevel);

				// Pi put the old prompt in the editor.
				next.ui.setEditorText(draft);

				await next.sendUserMessage([{ type: "text", text }, ...images], {
					deliverAs: "followUp",
				});
			} catch (error) {
				const { ui } = next ?? ctx;
				ui.setEditorText(text);
				const why = error instanceof Error ? error.message : error;
				ui.notify(
					`The new prompt is in the editor, since it couldn't be sent: ${why}`,
					"error",
				);
			}
		};
		retry = tryAgain;

		const what = command === "redo" ? "that turn" : "this session";
		ctx.ui.notify(
			`The agent looks at how to undo ${what}. You'll get one list of steps to agree to.`,
		);
		pi.sendMessage(
			{
				customType: UNDO,
				content,
				display: false,
				details: { target: target.id },
			},
			{ triggerTurn: true },
		);
		await ctx.waitForIdle();
		await retrying;
	}

	pi.registerCommand("redo", {
		description: "Undo the last turn, and try it again knowing what went wrong",
		handler: (hint, ctx) => start("redo", hint, ctx),
	});
	pi.registerCommand("restart", {
		description: "Undo the whole session, and try again from your first prompt",
		handler: (hint, ctx) => start("restart", hint, ctx),
	});
}
