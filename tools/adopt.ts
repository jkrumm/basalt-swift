// Moves an app to a new basalt-swift commit and writes that commit's agent rules into the app. No commit, no build.
//   bun adopt.ts <app repo> [--rev <commit>]   default: the head of origin/master, fetched first
//   bun adopt.ts <app repo> --check            change nothing; fail when pins and rules disagree
import { mkdir, readFile, writeFile } from "node:fs/promises";
import { basename, dirname, join } from "node:path";
import { findPins, setPins, type Pin } from "./src/pins";

const PACKAGE = join(import.meta.dir, "..");
const RULES_SOURCE = "rules/apple-ui.md";
const RULES_TARGET = ".claude/rules/basalt-swift.md";
const MANIFESTS = ["project.yml", "Package.swift"] as const;
const USAGE = "usage: bun adopt.ts <app repo> [--rev <commit> | --check]";

function git(dir: string, ...args: string[]): { ok: boolean; out: string; err: string } {
  const run = Bun.spawnSync(["git", "-C", dir, ...args]);
  return { ok: run.success, out: run.stdout.toString(), err: run.stderr.toString().trim() };
}

function gitOut(dir: string, ...args: string[]): string {
  const run = git(dir, ...args);
  if (!run.ok) throw new Error(run.err || `git ${args.join(" ")} failed in ${dir}`);
  return run.out;
}

function fail(message: string, code = 1): never {
  console.error(`adopt: ${message}`);
  process.exit(code);
}

/** The rules file for a commit, from the commit itself and never from the working tree. */
function rulesAt(commit: string): string {
  const run = git(PACKAGE, "show", `${commit}:${RULES_SOURCE}`);
  if (!run.ok) throw new Error(`this basalt-swift checkout has no ${RULES_SOURCE} at ${commit} (try git fetch)`);
  return `---
paths:
  - "**/*.swift"
basalt-swift: ${commit}
---
<!-- Written by basalt-swift's tools/adopt.ts. Do not edit: the next run overwrites it. -->

${run.out}`;
}

type Manifest = { file: string; text: string; pins: Pin[] };

async function manifests(app: string): Promise<Manifest[]> {
  const tracked = gitOut(app, "ls-files", "-z", "--", ...MANIFESTS.map((name) => `*${name}`)).split("\0");
  const found: Manifest[] = [];
  for (const file of tracked) {
    const name = MANIFESTS.find((n) => n === basename(file));
    if (!name || !(await Bun.file(join(app, file)).exists())) continue;
    const text = await readFile(join(app, file), "utf8");
    try {
      const pins = findPins(name, text);
      if (pins.length > 0) found.push({ file, text, pins });
    } catch (error) {
      throw new Error(`${file}: ${(error as Error).message}`);
    }
  }
  if (found.length === 0) {
    throw new Error(`no basalt-swift pin in any tracked ${MANIFESTS.join(" or ")} of ${app}`);
  }
  return found;
}

async function check(app: string): Promise<void> {
  const found = await manifests(app);
  const pins = found.flatMap((m) => m.pins.map((p) => ({ file: m.file, revision: p.revision })));
  const revision = pins[0]!.revision;
  if (pins.some((p) => p.revision !== revision)) {
    fail(`the pins differ:\n${pins.map((p) => `  ${p.file}: ${p.revision}`).join("\n")}`);
  }
  const path = join(app, RULES_TARGET);
  if (!(await Bun.file(path).exists())) fail(`${RULES_TARGET} is missing`);
  const rules = await readFile(path, "utf8");
  const named = /^basalt-swift: (.*)$/m.exec(rules)?.[1];
  if (named !== revision) fail(`the pin is ${revision}, ${RULES_TARGET} names ${named ?? "no commit"}`);
  if (rules !== rulesAt(revision)) fail(`${RULES_TARGET} was edited by hand: it is not the rules of ${revision}`);
  console.log(`adopt: pins and rules are at ${revision}`);
}

/** The commit to pin, refused unless it is on origin/master: an app must not depend on a commit that can vanish. */
function target(rev: string | undefined): string {
  gitOut(PACKAGE, "fetch", "--quiet", "origin", "master");
  const run = git(PACKAGE, "rev-parse", "--verify", "--quiet", `${rev ?? "origin/master"}^{commit}`);
  if (!run.ok) fail(`${rev} is no commit of basalt-swift`);
  const commit = run.out.trim();
  if (!git(PACKAGE, "merge-base", "--is-ancestor", commit, "origin/master").ok) {
    fail(`${commit} is not on origin/master`);
  }
  return commit;
}

/** What lies between an old pin and the new one, in whichever direction the app moves. */
function changes(from: string, to: string): string {
  const log = (range: string) => git(PACKAGE, "log", "--oneline", "--no-decorate", range);
  const added = log(`${from}..${to}`);
  if (!added.ok) return `${from} -> ${to}: the old commit is unknown here, no list`;
  const removed = log(`${to}..${from}`).out;
  return [
    `${from} -> ${to}`,
    added.out && `added:\n${added.out.trimEnd()}`,
    removed && `removed:\n${removed.trimEnd()}`,
  ]
    .filter(Boolean)
    .join("\n");
}

async function adopt(app: string, rev: string | undefined): Promise<void> {
  // Everything that can refuse runs before the first write.
  const found = await manifests(app);
  const commit = target(rev);
  const rules = rulesAt(commit);
  const old = new Set(found.flatMap((m) => m.pins.map((p) => p.revision)));

  const path = join(app, RULES_TARGET);
  const before = (await Bun.file(path).exists()) ? await readFile(path, "utf8") : undefined;
  let written = 0;
  for (const { file, text, pins } of found) {
    const next = setPins(text, pins, commit);
    if (next === text) continue;
    await writeFile(join(app, file), next);
    console.log(`adopt: pinned ${file}`);
    written++;
  }
  if (before !== rules) {
    await mkdir(dirname(path), { recursive: true });
    await writeFile(path, rules);
    console.log(`adopt: wrote ${RULES_TARGET}`);
    written++;
  }
  if (git(app, "check-ignore", "--quiet", RULES_TARGET).ok) {
    console.warn(`adopt: git ignores ${RULES_TARGET} here; un-ignore it and commit it with the pin`);
  }
  if (written === 0) console.log(`adopt: already at ${commit}`);
  for (const from of old) if (from !== commit) console.log(changes(from, commit));
}

const args = Bun.argv.slice(2);
let app: string | undefined;
let rev: string | undefined;
let checking = false;
for (let i = 0; i < args.length; i++) {
  const arg = args[i]!;
  if (arg === "--check") checking = true;
  else if (arg === "--rev" && rev === undefined && args[i + 1] && !args[i + 1]!.startsWith("-")) rev = args[++i];
  else if (!arg.startsWith("-") && app === undefined) app = arg;
  else fail(`unknown argument ${arg}\n${USAGE}`, 2);
}
if (app === undefined || (checking && rev !== undefined)) fail(USAGE, 2);

try {
  const root = gitOut(app, "rev-parse", "--show-toplevel").trim();
  if (checking) await check(root);
  else await adopt(root, rev);
} catch (error) {
  fail((error as Error).message);
}
