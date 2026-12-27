// Shows the other agents' status line in place of Pi's own footer.
// agent-statusline draws it from what this passes on.
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { truncateToWidth } from "@earendil-works/pi-tui";

export default function (pi: ExtensionAPI) {
	let limits: unknown;
	let update = () => {};

	// ChatGPT sends your plan's limits with each reply: in an event over
	// WebSocket, or in headers over HTTP, which Pi falls back to. A model with
	// limits of its own sends those under another name.
	pi.on("provider_stream_event", ({ data }) => {
		const event = data as Record<string, unknown>;
		const pool = event.metered_limit_name ?? event.limit_name ?? "codex";
		if (event.type === "codex.rate_limits" && pool === "codex")
			limits = event.rate_limits;
	});
	pi.on("after_provider_response", ({ headers }) => {
		const read = (name: string) => ({
			used_percent: Number(headers[`x-codex-${name}-used-percent`]),
			window_minutes: Number(headers[`x-codex-${name}-window-minutes`]),
			reset_at: Number(headers[`x-codex-${name}-reset-at`]),
		});
		if (headers["x-codex-primary-used-percent"])
			limits = { primary: read("primary"), secondary: read("secondary") };
	});

	pi.on("turn_end", () => update());
	pi.on("model_select", () => update());
	pi.on("thinking_level_select", () => update());
	pi.on("session_compact", () => update());
	pi.on("session_tree", () => update());

	pi.on("session_start", (_event, ctx) => {
		ctx.ui.setFooter((tui, _theme, footer) => {
			let lines = [""];
			let width = 0;
			let latest = 0;

			update = () => {
				const run = ++latest;
				const { model } = ctx;
				const state = {
					model: model?.name,
					effort: model?.reasoning ? ctx.thinkingLevel : undefined,
					cwd: ctx.cwd,
					context: ctx.getContextUsage()?.percent,
					limits: model?.provider === "openai-codex" ? limits : undefined,
					width,
				};
				pi.exec("agent-statusline", ["pi", JSON.stringify(state)]).then(
					({ stdout, stderr }) => {
						if (run !== latest) return;
						lines = (stdout || stderr).trimEnd().split("\n");
						tui.requestRender();
					},
				);
			};

			// Pi reports a change of branch only once it was asked for the branch.
			footer.getGitBranch();

			return {
				render(columns) {
					if (columns !== width) {
						width = columns;
						update();
					}

					// Pi's own footer also shows what extensions have to say.
					const statuses = [...footer.getExtensionStatuses().values()];
					const said = statuses.join(" ").replace(/\s+/g, " ");
					return [...lines, ...(said ? [said] : [])].map((line) =>
						truncateToWidth(line, width),
					);
				},
				invalidate() {},
				dispose: footer.onBranchChange(() => update()),
			};
		});
	});
}
