// Compacts a long session at the same size with any model, and keeps the
// skills it uses through every compaction.
import { existsSync, readFileSync } from "node:fs";
import { homedir } from "node:os";
import { dirname, resolve } from "node:path";
import {
	type ExtensionAPI,
	parseSkillBlock,
} from "@earendil-works/pi-coding-agent";

// In tokens. Pi's own setting counts from the end of a model's window, so each
// new model would need an entry. One long run can still grow past this, up to
// Pi's own limit.
const COMPACT_ABOVE = 260_000;

const SKILLS_IN_USE = `These skill files were in use before the last compaction.
This isn't a new request: keep following each skill until its work is done.`;

export default function (pi: ExtensionAPI) {
	// Something can wake Pi during a compaction, such as a background command that
	// ends. A second compaction would then cancel the first and start over.
	let compacting = false;
	const done = () => {
		compacting = false;
	};
	pi.on("agent_settled", (_event, ctx) => {
		if (compacting) return;
		if ((ctx.getContextUsage()?.tokens ?? 0) <= COMPACT_ABOVE) return;
		compacting = true;
		ctx.compact({ onComplete: done, onError: done });
	});

	// A compaction cuts a skill down to a few lines of summary. So right after the
	// summary, every request has the full text of each skill used before it,
	// started by you or opened by Pi, and of the pages Pi read from its folder.
	pi.on("context", ({ messages }, ctx) => {
		const summary = messages.findLastIndex(
			(it) => it.role === "compactionSummary",
		);
		if (summary === -1) return;
		const branch = ctx.sessionManager.getBranch();
		const compaction = branch.findLast((it) => it.type === "compaction");
		const used = new Set<string>();
		for (const entry of branch) {
			if (entry.id === compaction?.firstKeptEntryId) break;
			if (entry.type !== "message") continue;
			const { message } = entry;
			if (message.role === "user") {
				const text =
					typeof message.content === "string"
						? message.content
						: message.content
								.map((it) => ("text" in it ? it.text : ""))
								.join("");
				used.add(parseSkillBlock(text)?.location ?? "");
			} else if (message.role === "assistant")
				for (const it of message.content)
					if (it.type === "toolCall" && it.name === "read") {
						const path = String(it.arguments.path);
						used.add(resolve(ctx.cwd, path.replace(/^~(?=\/)/, homedir())));
					}
		}
		const folders = pi
			.getCommands()
			.filter((it) => it.source === "skill")
			.map((it) => `${dirname(it.sourceInfo.path)}/`);
		const files = [...used].filter(
			(path) =>
				path.endsWith(".md") &&
				folders.some((folder) => path.startsWith(folder)) &&
				existsSync(path),
		);
		if (files.length === 0) return;
		messages.splice(summary + 1, 0, {
			role: "custom",
			customType: "skills-in-use",
			content: [
				SKILLS_IN_USE,
				...files.map((path) => `${path}\n\n${readFileSync(path, "utf8")}`),
			].join("\n\n"),
			display: false,
			timestamp: messages[summary].timestamp,
		});
		return { messages };
	});
}
