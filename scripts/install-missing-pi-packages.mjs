import { execFileSync } from 'node:child_process';
import { readFileSync } from 'node:fs';
import { homedir } from 'node:os';
import { join } from 'node:path';

// Pi identifies packages by npm name or Git repository, not by version or ref.
function identity(source) {
  if (source.startsWith('npm:')) {
    const spec = source.slice(4).trim();
    const version = spec.indexOf('@', 1);
    return version === -1 ? `npm:${spec}` : `npm:${spec.slice(0, version)}`;
  }

  if (!/^(git:|(?:https?|ssh):\/\/)/.test(source)) return;
  let repo = source.replace(/^git:(?!\/\/)/, '')
    .replace(/^git@([^:]+):/, 'ssh://$1/')
    .replace(/^github:/, 'https://github.com/');
  if (!repo.includes('://')) {
    const host = repo.split('/', 1)[0];
    repo = host.includes('.') || host === 'localhost'
      ? `https://${repo}`
      : `https://github.com/${repo}`;
  }
  const url = URL.parse(repo);
  if (!url) return;
  const path = url.pathname.split('@', 1)[0].replace(/\/$/, '').replace(/\.git$/, '');
  return `git:${url.hostname}${path}`;
}

const home = homedir();
const agentDir = (process.env.PI_CODING_AGENT_DIR || join(home, '.pi', 'agent'))
  .replace(/^~(?=\/|$)/, () => home);
const settingsPath = join(agentDir, 'settings.json');
let settings = {};
try {
  settings = JSON.parse(readFileSync(settingsPath, 'utf8').replace(/^\uFEFF/, ''));
} catch (error) {
  if (error.code !== 'ENOENT') {
    console.error(`Cannot read Pi package declarations in ${settingsPath}.`);
    process.exit(1);
  }
}

const configured = new Set((settings.packages ?? []).map((entry) =>
  identity(typeof entry === 'string' ? entry : entry.source)));
for (const source of process.argv.slice(2)) {
  const key = identity(source);
  if (!key) throw new Error(`Unsupported Pi package source: ${source}`);
  if (configured.has(key)) continue;
  execFileSync('pi', ['install', source], { stdio: 'inherit' });
  configured.add(key);
}
