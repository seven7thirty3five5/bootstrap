// Draws each tool call as one line, and nothing where thinking is hidden, so
// the replies stand out. ctrl-o opens every call, and a click opens one. A call
// that fails stays open.
import {
	type ExtensionAPI,
	getMarkdownTheme,
	type Theme,
} from "@earendil-works/pi-coding-agent";
import {
	Box,
	type Component,
	Container,
	Markdown,
	stripTerminalSequences,
	Text,
	TruncatedText,
} from "@earendil-works/pi-tui";

export default function (pi: ExtensionAPI) {
	// Instead of "Thinking...".
	pi.on("session_start", (_event, ctx) => ctx.ui.setHiddenThinkingLabel(""));

	pi.registerToolRenderer((name, next) => {
		const usual = next();
		// What you answer to Pi's questions stays on screen too.
		if (name === "ask_user_question") return usual;

		// Most tools draw their own calls. These two are for the others.
		const drawCall =
			usual?.renderCall ??
			((args) => new Text(`${name} ${JSON.stringify(args)}`, 0, 0));
		const drawResult =
			usual?.renderResult ??
			(({ content }) =>
				new Text(
					content
						.map((part) => (part.type === "text" ? part.text : ""))
						.join("\n"),
					0,
					0,
				));

		// Pi's colored block, which a renderer without Pi's shell draws itself.
		const block = (
			part: Component,
			theme: Theme,
			call: { isPartial: boolean; isError: boolean; outputPad: number },
		) => {
			if (usual?.renderShell === "self") return part;
			const color = call.isPartial
				? "toolPendingBg"
				: call.isError
					? "toolErrorBg"
					: "toolSuccessBg";
			const box = new Box(call.outputPad, 0, (text) => theme.bg(color, text));
			box.addChild(part);
			return box;
		};

		return {
			renderShell: "self",
			renderCall(args, theme, context) {
				const { state } = context;
				state.quietCall = drawCall(args, theme, {
					...context,
					lastComponent: state.quietCall,
				});
				if (context.expanded || context.isError)
					return block(state.quietCall, theme, context);
				// At 1,000 columns, only the tool's own line breaks count.
				const [line = name, ...more] = state.quietCall
					.render(1000)
					.map((text: string) => stripTerminalSequences(text).trim())
					.filter(Boolean);
				return new TruncatedText(
					theme.fg("muted", more.length > 0 ? `${line} ...` : line),
					context.outputPad,
				);
			},
			renderResult(result, options, theme, context) {
				const { state } = context;
				// Closed calls need this too: bash stops its timer here.
				state.quietResult = drawResult(result, options, theme, {
					...context,
					lastComponent: state.quietResult,
				});
				if (options.expanded || context.isError)
					return block(state.quietResult, theme, context);
				// The link to a page Lavish opens, for opening it on your phone.
				const link =
					/lavish-axi/.test(context.args?.command) &&
					JSON.stringify(result.content).match(/http:[^\s"\\]+\/session\/\w+/);
				return link
					? new Markdown(link[0], context.outputPad, 0, getMarkdownTheme())
					: new Container();
			},
		};
	});
}
