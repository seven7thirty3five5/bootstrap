// Compacts a long session at the same size with any model, and keeps the
// skills you start in it through every compaction.
import {
	type ExtensionAPI,
	parseSkillBlock,
} from "@earendil-works/pi-coding-agent";

// In tokens. Pi's own setting counts from the end of a model's window, so each
// new model would need an entry. One long run can still grow past this, up to
// Pi's own limit.
const COMPACT_ABOVE = 260_000;

const STARTED_SKILLS = `The user started these skills in this session. Follow
each one until its work is done. When one leads you to another skill, reread
that one's SKILL.md after a compaction.`;

export default function (pi: ExtensionAPI) {
	pi.on("agent_settled", (_event, ctx) => {
		if ((ctx.getContextUsage()?.tokens ?? 0) > COMPACT_ABOVE) ctx.compact();
	});

	// A compaction cuts a skill down to a few lines of summary, but keeps the
	// system prompt. So the skills you start go there too, and right away, since
	// Pi can also compact in the middle of a run.
	pi.on("before_agent_start", (event, ctx) => {
		const skills = new Map<string, string>();
		const keep = (prompt: string) => {
			const skill = parseSkillBlock(prompt);
			if (skill) skills.set(skill.location, skill.content);
		};
		for (const entry of ctx.sessionManager.getBranch()) {
			if (entry.type !== "message" || entry.message.role !== "user") continue;
			const { content } = entry.message;
			if (typeof content === "string") keep(content);
			else
				for (const part of content) if (part.type === "text") keep(part.text);
		}
		if (event.messageType === "user") keep(event.prompt);
		if (skills.size === 0) return;
		event.systemPromptOptions.sections.started_skills = [
			STARTED_SKILLS,
			...[...skills].map(([location, content]) => `${location}\n\n${content}`),
		].join("\n\n");
	});
}
