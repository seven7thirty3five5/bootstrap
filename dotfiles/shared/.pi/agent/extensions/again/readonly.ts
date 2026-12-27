// Tells whether a shell command only reads. When in doubt it doesn't, and has
// to be in the plan.

// These only read, whatever their arguments.
const ANY_ARGS = new Set(
	`basename cat cd cmp comm cut df diff dirname du echo grep head id ls netstat
	od pgrep ps pwd readlink realpath stat tail tr true uname wc which
	whoami`.split(/\s+/),
);

// These only read, unless an argument is like this. `test -v` would run $(…) in
// the name of a variable.
const EXCEPT: Record<string, RegExp> = {
	find: /^-(delete|exec|execdir|ok|okdir|fls|fprint|fprint0|fprintf)$/,
	lsof: /^[-+]D/,
	rg: /^--(pre|hostname-bin|search-zip)|^-[a-zA-Z]*z/,
	sort: /^-\w*o|^--(o|co)/,
	test: /^-[vR]$/,
	uniq: /^[^-]/,
};

const GIT = [
	`(blame|count-objects|describe|diff|diff-tree|for-each-ref|fsck|log|
	ls-files|ls-tree|merge-base|rev-list|rev-parse|shortlog|show|show-ref|
	stash list|stash show|status|worktree list)
	(?!.* --(ou|ext|textc|lo))( .*)?`,
	"branch( -([arv]+|-all|-list|-remotes|-show-current))*",
	"cat-file( -[epst]| --batch(-check|-all-objects)?| [^-]\\S*)*",
	`config( --(local|global|list|show-origin|show-scope)| -l)*
	( --get(-all|-regexp)? .*| [\\w-]+\\.\\S+)?`,
	"ls-remote( --(heads|tags))*( \\w+)?",
	"reflog( -\\S+| \\d+| show( \\S+)*)*",
	"remote( -v)?",
	"tag( -n\\d*)*( (-l|--list)( [^-]\\S*)*)?",
	"--version",
];

// These only read with a subcommand and arguments that match.
const SUBCOMMANDS: Record<string, RegExp> = {
	brew: /^list( |$)/,
	docker: /^(images|inspect|logs|ps)( |$)/,
	git: new RegExp(`^(${GIT.join("|").replace(/\n\t*/g, "")})$`, "s"),
	npm: /^(ls|list)( -(g|a|l|-all|-global|-json|-long|-parseable|-depth(=\d+)?)| [^-]\S*)*$/,
	pip: /^(list|show|freeze)(?!.* --(lo|ca))( |$)/s,
	sed: /^-n (\d+(,(\d+|\$))?p;?)+( [^-]\S*)*$/,
	systemctl: /^(status|is-active|is-enabled|list-units)( |$)/,
};

// A redirection that does no harm, a word, a separator, or blanks.
const TOKEN =
	/2>(?:&1|[ \t]?\/dev\/null)(?=[ \t\n;|]|$)|((?:@\{\w+\}|[^\s'"$`\\<>(){}#!&|;\0]|'[^']*'|"[^"$`\\]*")+)|(&&|\|\|?|[;\n])|[ \t]+/y;
const QUOTED = /'([^']*)'|"([^"]*)"/g;
const WILDCARD = "\0";

// Sets a variable to a plain value, as in `D=/a/b`. Its name means nothing to
// any program.
const VARIABLE =
	/(^|&&|[;\n])[ \t]*([A-Z])=(?:(["'])([\w~./@:= -]+)\3|([\w~./@:=-]+))(?=[ \t]*(?:&&|[;\n]|$))/;

// Fills in such variables, since models like them for long paths.
function fillIn(line: string): string {
	const match = VARIABLE.exec(line);
	const [found = "", separator, name, , quoted, value = quoted ?? ""] =
		match ?? [];
	if (!match || line.split(`${name}=`).length > 2) return line;
	const rest = line.slice(match.index + found.length);
	const use = new RegExp(`\\$(${name}(?!\\w)|\\{${name}\\})`, "g");
	const filled = fillIn(rest.replace(use, value));
	return `${line.slice(0, match.index)}${separator} true${filled}`;
}

// Splits a line into commands, unless it has more than words, quotes, pipes and
// separators.
function parse(input: string): string[][] | undefined {
	const line = fillIn(input.replaceAll("$?", "0"));
	const commands: string[][] = [[]];
	TOKEN.lastIndex = 0;
	while (TOKEN.lastIndex < line.length) {
		const token = TOKEN.exec(line);
		if (!token) return undefined;
		const [, word, separator] = token;
		if (separator) commands.push([]);
		if (word === undefined) continue;

		// The shell can expand these to a flag.
		const mark = /^(-.*)?[*?[]/.test(word.replace(QUOTED, "")) ? WILDCARD : "";
		commands.at(-1)?.push(mark + word.replace(QUOTED, "$1$2"));
	}
	return commands.filter((words) => words.length > 0);
}

function readsOnly([name = "", ...args]: string[]): boolean {
	if (ANY_ARGS.has(name)) return true;
	if (args.some((arg) => arg.startsWith(WILDCARD))) return false;
	const except = EXCEPT[name];
	if (except) return !args.some((arg) => except.test(arg));
	while (name === "git" && /^(-C|--no-pager)$/.test(args[0] ?? ""))
		args.splice(0, args[0] === "-C" ? 2 : 1);
	return SUBCOMMANDS[name]?.test(args.join(" ")) ?? false;
}

// Finds the first command in a line that isn't sure to only read. That's all of
// it, if it's too complex.
export function findUnsure(line: string): string | undefined {
	const commands = parse(line);
	if (!commands) return line;
	const words = commands.find((words) => !readsOnly(words));
	return words?.join(" ").replaceAll(WILDCARD, "");
}
