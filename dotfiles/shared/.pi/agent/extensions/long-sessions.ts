// Compacts a long session at the same size with any model, and keeps the
// skills it uses through every compaction.
import { readFileSync } from "node:fs";
import {
	type ExtensionAPI,
	parseSkillBlock,
} from "@earendil-works/pi-coding-agent";

// In tokens. Pi's own setting counts from the end of a model's window, so each
// new model would need an entry. One long run can still grow past this, up to
// Pi's own limit.
const COMPACT_ABOVE = 260_000;

const SKILLS_IN_USE = `These skills were in use before the last compaction. This
isn't a new request: keep following each one until its work is done.`;

export default function (pi: ExtensionAPI) {
	pi.on("agent_settled", (_event, ctx) => {
		if ((ctx.getContextUsage()?.tokens ?? 0) > COMPACT_ABOVE) ctx.compact();
	});

	// A compaction cuts a skill down to a few lines of summary. So each one used
	// before it, started by you or opened by Pi, is sent again in full.
	pi.on("session_compact", ({ compactionEntry }, ctx) => {
		const used = new Set<unknown>();
		for (const entry of ctx.sessionManager.getBranch()) {
			if (entry.id === compactionEntry.firstKeptEntryId) break;
			if (entry.type !== "message") continue;
			const { message } = entry;
			if (message.role === "user") {
				const text =
					typeof message.content === "string"
						? message.content
						: message.content
								.map((it) => ("text" in it ? it.text : ""))
								.join("");
				used.add(parseSkillBlock(text)?.location);
			} else if (message.role === "assistant")
				for (const it of message.content)
					if (it.type === "toolCall" && it.name === "read")
						used.add(it.arguments.path);
		}
		const skills = pi
			.getCommands()
			.filter((it) => it.source === "skill" && used.has(it.sourceInfo.path))
			.map(
				({ sourceInfo: { path } }) =>
					`${path}\n\n${readFileSync(path, "utf8")}`,
			);
		if (skills.length === 0) return;
		pi.sendMessage({
			customType: "skills-in-use",
			content: [SKILLS_IN_USE, ...skills].join("\n\n"),
			display: false,
		});
	});
}
