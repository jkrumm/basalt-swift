import { afterAll, beforeAll, expect, test } from "bun:test";
import { cp, mkdir, mkdtemp, readFile, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";

// The user's git config (signing, hooks, default branch) stays out of the temporary repositories.
const env = {
  ...process.env,
  GIT_CONFIG_GLOBAL: "/dev/null",
  GIT_AUTHOR_NAME: "t",
  GIT_AUTHOR_EMAIL: "t@example.com",
  GIT_COMMITTER_NAME: "t",
  GIT_COMMITTER_EMAIL: "t@example.com",
};

function run(cwd: string, ...cmd: string[]): { code: number; out: string } {
  const done = Bun.spawnSync(cmd, { cwd, env });
  return { code: done.exitCode ?? -1, out: done.stdout.toString() + done.stderr.toString() };
}

function git(cwd: string, ...args: string[]): string {
  const done = run(cwd, "git", ...args);
  if (done.code !== 0) throw new Error(done.out);
  return done.out.trim();
}

async function put(dir: string, file: string, text: string): Promise<void> {
  await mkdir(dirname(join(dir, file)), { recursive: true });
  await writeFile(join(dir, file), text);
}

async function commit(dir: string, message: string): Promise<string> {
  git(dir, "add", "-A");
  git(dir, "commit", "-qm", message);
  return git(dir, "rev-parse", "HEAD");
}

const URL = "https://github.com/jkrumm/basalt-swift";
const RULES = ".claude/rules/basalt-swift.md";
const OLD = "0".repeat(40);

const projectYml = (revision: string) => `name: App
# basalt-swift: pinned by commit
packages:
  Other:
    url: https://example.com/other
    revision: ${OLD}
  Basalt:
    url: ${URL} # the look
    revision: "${revision}" # moved by adopt
targets:
  App: { type: application }
`;

const packageSwift = (revision: string) => `// swift-tools-version: 6.2
import PackageDescription

let package = Package(
  name: "UI",
  dependencies: [
    // .package(url: "${URL}", revision: "gone"),
    .package(url: "https://example.com/other", revision: "${OLD}"),
    .package(
      url: "${URL}.git",
      revision: "${revision}"),
  ]
)
`;

let root: string;
let tool: string;
let first: string;
let head: string;
let unpushed: string;
let apps = 0;

beforeAll(async () => {
  root = await mkdtemp(join(tmpdir(), "adopt-test-"));
  const origin = join(root, "origin.git");
  const pkg = join(root, "package");
  git(root, "init", "-q", "--bare", "-b", "master", origin);
  git(root, "clone", "-q", origin, pkg);
  await cp(join(import.meta.dir, "adopt.ts"), join(pkg, "tools/adopt.ts"), { recursive: true });
  await cp(join(import.meta.dir, "src/pins.ts"), join(pkg, "tools/src/pins.ts"), { recursive: true });
  await put(pkg, "rules/apple-ui.md", "# Rules one\n");
  first = await commit(pkg, "first rules");
  await put(pkg, "rules/apple-ui.md", "# Rules two\n");
  head = await commit(pkg, "second rules");
  git(pkg, "push", "-q", "origin", "master");
  await put(pkg, "rules/apple-ui.md", "# Not pushed\n");
  unpushed = await commit(pkg, "local only");
  await put(pkg, "rules/apple-ui.md", "# Working tree\n");
  tool = join(pkg, "tools/adopt.ts");
});

afterAll(() => rm(root, { recursive: true, force: true }));

async function app(files: Record<string, string>): Promise<string> {
  const dir = join(root, `app-${++apps}`);
  git(root, "init", "-q", "-b", "master", dir);
  for (const [file, text] of Object.entries(files)) await put(dir, file, text);
  await commit(dir, "app");
  return dir;
}

const both = (yml: string, swift: string) =>
  app({ "App/project.yml": projectYml(yml), "apple/UI/Package.swift": packageSwift(swift) });

const adopt = (dir: string, ...args: string[]) => run(root, process.execPath, tool, dir, ...args);
const read = (dir: string, file: string) => readFile(join(dir, file), "utf8");

test("both file kinds move to the head of origin/master, and only the revision changes", async () => {
  const dir = await both(first, first);
  const done = adopt(dir);
  expect(done.code).toBe(0);
  expect(done.out).toContain("second rules");
  expect(done.out).not.toContain("first rules");
  expect(await read(dir, "App/project.yml")).toBe(projectYml(head));
  expect(await read(dir, "apple/UI/Package.swift")).toBe(packageSwift(head));
  const rules = await read(dir, RULES);
  expect(rules.startsWith(`---\npaths:\n  - "**/*.swift"\nbasalt-swift: ${head}\n---\n`)).toBe(true);
  expect(rules.endsWith("\n# Rules two\n")).toBe(true);
  expect(adopt(dir, "--check").code).toBe(0);
});

test("--rev pins an older commit with that commit's rules", async () => {
  const dir = await both(head, head);
  const done = adopt(dir, "--rev", first);
  expect(done.code).toBe(0);
  expect(done.out).toContain("removed:");
  expect(await read(dir, "App/project.yml")).toBe(projectYml(first));
  expect(await read(dir, RULES)).toContain("# Rules one");
});

test("a second run changes nothing", async () => {
  const dir = await both(first, first);
  adopt(dir);
  await commit(dir, "adopted");
  const done = adopt(dir);
  expect(done.code).toBe(0);
  expect(done.out).toContain("already at");
  expect(git(dir, "status", "--porcelain")).toBe("");
});

test("--check fails on two pins that differ and changes nothing", async () => {
  const dir = await both(first, head);
  const done = adopt(dir, "--check");
  expect(done.code).toBe(1);
  expect(done.out).toContain("the pins differ");
  expect(git(dir, "status", "--porcelain")).toBe("");
});

test("--check fails on a pin that the rules file does not name", async () => {
  const dir = await both(first, first);
  adopt(dir);
  await put(dir, "App/project.yml", projectYml(first));
  await put(dir, "apple/UI/Package.swift", packageSwift(first));
  const done = adopt(dir, "--check");
  expect(done.code).toBe(1);
  expect(done.out).toContain(`names ${head}`);
});

test("--check fails on a hand-edited rule", async () => {
  const dir = await both(first, first);
  adopt(dir);
  await put(dir, RULES, (await read(dir, RULES)).replace("Rules two", "My rules"));
  const done = adopt(dir, "--check");
  expect(done.code).toBe(1);
  expect(done.out).toContain("edited by hand");
});

test("a commit that is not on origin/master is refused and nothing is written", async () => {
  const dir = await both(first, first);
  const done = adopt(dir, "--rev", unpushed);
  expect(done.code).toBe(1);
  expect(done.out).toContain("not on origin/master");
  expect(git(dir, "status", "--porcelain", "--untracked-files=all")).toBe("");
});

test("a flow mapping and a revision above the url are pinned too", async () => {
  const yml = (revision: string) => `packages:
  A: { url: ${URL}, revision: ${revision} }
  B:
    revision: ${revision}
    url: ${URL}
`;
  const dir = await app({ "project.yml": yml(first) });
  expect(adopt(dir).code).toBe(0);
  expect(await read(dir, "project.yml")).toBe(yml(head));
});

test("another package's revision is never taken for basalt-swift's", async () => {
  const other = "https://example.com/other";
  const cases: Record<string, string>[] = [
    { "project.yml": `packages: { Other: { url: ${other}, revision: ${OLD} }, Basalt: { url: ${URL} } }\n` },
    { "Package.swift": `let a = [.package(url: "${other}", revision: "${OLD}")]\nlet basalt = "${URL}"\n` },
  ];
  for (const files of cases) {
    const dir = await app(files);
    const done = adopt(dir);
    expect(done.code).toBe(1);
    expect(done.out).toContain("without a revision");
    expect(git(dir, "status", "--porcelain", "--untracked-files=all")).toBe("");
  }
});

test("a basalt-swift package without a revision is an error", async () => {
  const dir = await app({
    "project.yml": `packages:\n  Basalt:\n    url: ${URL}\n    branch: master\n  Other:\n    revision: ${OLD}\n`,
  });
  const done = adopt(dir);
  expect(done.code).toBe(1);
  expect(done.out).toContain("without a revision");
});

test("no pin names the two files that were looked for", async () => {
  const done = adopt(await app({ "README.md": "app\n" }));
  expect(done.code).toBe(1);
  expect(done.out).toContain("project.yml or Package.swift");
});

test("an unknown argument exits 2", async () => {
  const dir = await both(first, first);
  expect(adopt(dir, "--force").code).toBe(2);
  expect(adopt(dir, "--rev").code).toBe(2);
  expect(adopt(dir, "--check", "--rev", head).code).toBe(2);
});

test("the README's shell check passes on adopted pins and catches a wrong line", async () => {
  const readme = await readFile(join(import.meta.dir, "..", "README.md"), "utf8");
  const recipe = /```make\n(basalt-pin:[\s\S]*?)```/.exec(readme)?.[1];
  expect(recipe).toBeDefined();
  const dir = await both(first, first);
  adopt(dir);
  await put(dir, "Makefile", recipe!);
  const make = () => run(dir, "make", "basalt-pin").code;
  expect(make()).toBe(0);

  await put(dir, "apple/UI/Package.swift", packageSwift(first));
  expect(make()).not.toBe(0);
  await put(dir, "apple/UI/Package.swift", packageSwift(head));

  const rules = await read(dir, RULES);
  await put(dir, RULES, rules.replace(head, first));
  expect(make()).not.toBe(0);
  await put(dir, RULES, rules.replace(/^basalt-swift: .*\n/m, ""));
  expect(make()).not.toBe(0);
});

test("the pin check of a new app is the README's", async () => {
  const readme = await readFile(join(import.meta.dir, "..", "README.md"), "utf8");
  const makefile = await readFile(join(import.meta.dir, "templates/shared/Makefile"), "utf8");
  const recipe = readme.match(/```make\nbasalt-pin:\n([\s\S]*?)```/)?.[1];
  expect(recipe).toStartWith("\t@");
  expect(makefile).toContain(`\nbasalt-pin: ## the basalt-swift pins and the agent rules name one commit\n${recipe}`);
});
