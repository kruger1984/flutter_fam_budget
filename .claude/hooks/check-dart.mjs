// Stop hook: when Dart files differ from HEAD, runs `dart analyze` and the
// affected tests in parallel. Exit code 2 sends the failures back to Claude.
// A result is remembered per working-tree state, so an unchanged tree is not rechecked.
import { execFileSync, spawn } from 'node:child_process';
import { createHash } from 'node:crypto';
import { existsSync, mkdirSync, readFileSync, readdirSync, statSync, writeFileSync } from 'node:fs';

process.chdir(process.env.CLAUDE_PROJECT_DIR ?? process.cwd());

let input = {};
try {
  input = JSON.parse(readFileSync(0, 'utf8'));
} catch {}
// Claude already got one report in this turn: do not loop.
if (input.stop_hook_active) process.exit(0);

const git = (...args) => execFileSync('git', args, { encoding: 'utf8' }).split('\0').filter(Boolean);
const changed = [
  ...new Set([
    ...git('diff', 'HEAD', '--name-only', '--no-renames', '-z'),
    ...git('ls-files', '--others', '--exclude-standard', '-z'),
  ]),
]
  .filter((f) => /^(lib|test)\/.*\.dart$/.test(f) || f === 'pubspec.yaml' || f === 'analysis_options.yaml')
  .sort();
if (changed.length === 0) process.exit(0);

// Generated files are gitignored, so their timestamps are part of the state too.
const hash = createHash('sha1');
for (const f of changed) hash.update(f).update(existsSync(f) ? readFileSync(f) : 'deleted');
for (const f of readdirSync('lib', { recursive: true })) {
  if (/\.(g|freezed)\.dart$/.test(f)) hash.update(`${f}${statSync(`lib/${f}`).mtimeMs}`);
}
const state = hash.digest('hex');
const stateFile = '.dart_tool/claude-check-state';
if (existsSync(stateFile) && readFileSync(stateFile, 'utf8') === state) process.exit(0);

// A feature change runs that feature's tests; anything shared runs the whole suite.
const targets = new Set();
for (const f of changed) {
  const feature = f.match(/^(?:lib|test)\/features\/([^/]+)\//)?.[1];
  if (!feature) targets.add('test');
  else if (existsSync(`test/features/${feature}`)) targets.add(`test/features/${feature}`);
}
const testArgs = targets.has('test') ? ['test'] : [...targets];

const run = (name, args) =>
  new Promise((resolve) => {
    // The Flutter tools are .bat files on Windows, which need a shell.
    const child = spawn([name, ...args.map((a) => `"${a}"`)].join(' '), { shell: true });
    let output = '';
    child.stdout.on('data', (d) => (output += d));
    child.stderr.on('data', (d) => (output += d));
    child.on('close', (code) => resolve({ label: `${name} ${args.join(' ')}`, code, output }));
  });

const jobs = [run('dart', ['analyze', '--no-fatal-warnings', 'lib', 'test'])];
if (testArgs.length) jobs.push(run('flutter', ['test', '--reporter', 'failures-only', ...testArgs]));
const failed = (await Promise.all(jobs)).filter((r) => r.code !== 0);

mkdirSync('.dart_tool', { recursive: true });
writeFileSync(stateFile, state);

if (failed.length) {
  console.error(failed.map((r) => `FAILED: ${r.label}\n${r.output.trim().slice(-4000)}`).join('\n\n'));
  console.error('\nFix this if your changes caused it; otherwise tell the user. If generated code is missing or stale, run: dart run build_runner build -d');
  process.exit(2);
}
