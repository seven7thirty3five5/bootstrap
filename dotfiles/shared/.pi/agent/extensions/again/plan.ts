// The tool that undoes: the agent lists every step, and once you've said yes,
// exactly those run.
import {
	defineTool,
	type EntryRenderer,
	type ExtensionAPI,
	type ThemeColor,
} from "@earendil-works/pi-coding-agent";
import { Text } from "@earendil-works/pi-tui";
import { type Static, Type } from "typebox";

export const PLAN = "undo_plan";
export const INSTEAD = "Tell the agent what to do instead.";

// pi-background says this of a command that's still running: it moves one to
// the background after two minutes, and ends it with the session.
const LATER = "You will be notified when it exits";

// How well something can be undone, from best to worst.
const TIERS = {
	erased: { title: "Erased, as if it never happened:", color: "success" },
	reversed: { title: "Reversed, but a trace stays:", color: "warning" },
	manual: { title: "Only you can undo it:", color: "accent" },
	permanent: { title: "Can't be undone:", color: "error" },
} as const;

const Step = Type.Object({
	tier: Type.Unsafe<keyof typeof TIERS>({
		type: "string",
		enum: Object.keys(TIERS),
		description: "How well this can be undone",
	}),
	what: Type.String({
		description: "What this step does, in at most ten plain words",
	}),
	tool: Type.Optional(
		Type.String({
			description:
				"The tool that does it, such as bash, edit or write. Only if it's erased or reversed",
		}),
	),
	input: Type.Optional(
		Type.Unsafe<Record<string, unknown>>({
			type: "object",
			additionalProperties: true,
			description: "The arguments of that tool",
		}),
	),
});
type Step = Static<typeof Step>;

// The call whose steps are running. A step can make calls too, whose parent is
// then `<id>/1`.
let agreed: string | undefined;
export const isAgreed = (parentId = "") =>
	agreed !== undefined && `${parentId}/`.startsWith(`${agreed}/`);

export const shorten = (text: string, length: number) => {
	const line = text.replace(/\s+/g, " ");
	return line.length > length ? `${line.slice(0, length)}…` : line;
};

// Lists the steps with what they run.
function list(
	steps: Step[],
	isShort = false,
	paint = (_color: ThemeColor, text: string) => text,
) {
	const lines = steps.flatMap(({ tier, what, tool, input = {} }, i) => {
		const heading = tier === steps[i - 1]?.tier ? undefined : TIERS[tier];
		const gap = i > 0 ? "\n" : "";
		const isBash = tool === "bash";
		const { [isBash ? "command" : "path"]: main, ...rest } = input;
		const more = Object.keys(rest).length > 0 ? JSON.stringify(rest) : "";
		const call = [isBash ? "$" : tool, main, more].filter(Boolean).join(" ");
		return [
			heading && gap + paint(heading.color, heading.title),
			`${i + 1}. ${what}`,
			call && `   ${paint("muted", isShort ? shorten(call, 300) : call)}`,
		].filter(Boolean);
	});
	return lines.join("\n");
}

// In the terminal, the list is an entry of its own in the chat: a dialog that's
// too tall is cut, and pi-tidy folds the box of a tool.
export const LIST = "pi-again-plan";
export const renderList: EntryRenderer<Step[]> = (entry, options, theme) => {
	const paint = (color: ThemeColor, text: string) => theme.fg(color, text);
	return new Text(list(entry.data ?? [], !options.expanded, paint), 1, 0);
};

export const createPlanTool = (pi: ExtensionAPI) =>
	defineTool({
		name: PLAN,
		label: "Undo",
		description:
			"Undo your work. The user sees the list, and once they've said yes, the steps run in the project folder, one after the other, up to the first that fails.",
		parameters: Type.Object({ steps: Type.Array(Step, { minItems: 1 }) }),
		exposure: "model-only",
		executionMode: "sequential",

		async execute(id, { steps }, signal, _onUpdate, ctx) {
			const toRun = steps.filter(
				({ tier }) => tier === "erased" || tier === "reversed",
			);
			const broken = toRun.find(({ tool }) => !tool);
			if (broken)
				throw new Error(
					`Nothing ran, since this step has no tool: ${broken.what}`,
				);

			let title = "Undo it like this?";
			if (ctx.mode === "tui") pi.appendEntry(LIST, steps);
			else title += `\n\n${list(steps)}\n`;
			const answer = await ctx.ui.select(title, ["Yes", "No"], { signal });
			if (answer !== "Yes") {
				ctx.abort();
				ctx.ui.notify(INSTEAD);
				return {
					content: [{ type: "text", text: "Not agreed, so nothing ran." }],
					details: undefined,
				};
			}

			const report: string[] = [];
			let hasFailed = false;
			agreed = id;
			for (const { what, tool = "", input = {} } of toRun) {
				const { result, isError } = await ctx.executeTool(tool, input);
				const output = result.content
					.map((part) => (part.type === "text" ? part.text : ""))
					.join("\n");
				const isRunning = output.includes(LATER);
				const state = isError ? "Failed" : isRunning ? "Still running" : "Done";
				report.push(`${state}: ${what}\n${output}`);
				hasFailed = isError;
				if (isError || isRunning) break;
			}
			agreed = undefined;
			const left = toRun.length - report.length;
			if (left > 0) report.push(`The other ${left} didn't run.`);
			return {
				content: [{ type: "text", text: ["Agreed.", ...report].join("\n\n") }],
				details: undefined,
				isError: hasFailed,
			};
		},

		renderCall: (_input, theme) =>
			new Text(theme.fg("toolTitle", theme.bold("Undo")), 0, 0),
	});
