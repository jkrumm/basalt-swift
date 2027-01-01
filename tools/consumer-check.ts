// Proves an app can depend on this package: builds a small one with xcodebuild, which builds a remote dependency with
// -suppress-warnings. Xcode 26.6 refuses a package that sets its own warning flags beside that, a newer one takes both.
// A path dependency is not built that way, so the app takes a copy of this checkout by revision.
//   bun consumer-check.ts
import { copyFile, mkdir, mkdtemp, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";

const ROOT = join(import.meta.dir, "..");
const PRODUCTS = ["BasaltCore", "BasaltDocument", "BasaltUI", "BasaltApp", "BasaltUITesting"];
// The Makefile's CONSUMER_JOBS: an xcodebuild with no limit starts a compiler per core, and each takes about 0.5 GiB.
const JOBS = process.env.CONSUMER_JOBS ?? "2";

function run(cwd: string, ...command: string[]): string {
  const done = Bun.spawnSync(command, { cwd, stdout: "pipe", stderr: "pipe" });
  const output = done.stdout.toString() + done.stderr.toString();
  if (!done.success) throw new Error(`${command.slice(0, 2).join(" ")} failed\n${output.slice(-6000)}`);
  return output;
}

const folder = await mkdtemp(join(tmpdir(), "basalt-consumer-"));
try {
  // The files as they are now, committed or not, as a repository of their own.
  const copy = join(folder, "basalt-swift");
  for (const file of run(ROOT, "git", "ls-files", "-z", "-co", "--exclude-standard").split("\0").filter(Boolean)) {
    if (!(await Bun.file(join(ROOT, file)).exists())) continue;
    await mkdir(dirname(join(copy, file)), { recursive: true });
    await copyFile(join(ROOT, file), join(copy, file));
  }
  const git = ["git", "-c", "user.name=consumer", "-c", "user.email=consumer@example.com", "-c", "commit.gpgsign=false"];
  run(copy, ...git, "init", "--quiet");
  run(copy, ...git, "add", "--all");
  run(copy, ...git, "commit", "--quiet", "--no-verify", "--message", "copy");
  const revision = run(copy, "git", "rev-parse", "HEAD").trim();

  const app = join(folder, "Consumer");
  const products = PRODUCTS.map((name) => `.product(name: "${name}", package: "basalt-swift")`).join(", ");
  await Bun.write(
    join(app, "Package.swift"),
    `// swift-tools-version: 6.2
import PackageDescription

let package = Package(
  name: "Consumer",
  platforms: [.macOS(.v15)],
  dependencies: [.package(url: "file://${copy}", revision: "${revision}")],
  targets: [.executableTarget(name: "Consumer", dependencies: [${products}])]
)
`,
  );
  await Bun.write(join(app, "Sources/Consumer/main.swift"), PRODUCTS.map((name) => `import ${name}\n`).join(""));

  console.log("consumer-check: xcodebuild, an app that depends on this package");
  const log = run(
    app, "xcodebuild", "-scheme", "Consumer", "-destination", "platform=macOS",
    "-derivedDataPath", join(folder, "derived"), "-clonedSourcePackagesDirPath", join(folder, "packages"),
    "-disablePackageRepositoryCache", "-jobs", JOBS, "build",
  );
  // Without this the build proves nothing: a package built as a local one keeps its warnings.
  if (!log.includes("-suppress-warnings")) throw new Error("the package was not built as a remote dependency");
  console.log("consumer-check: the app builds");
} catch (error) {
  console.error(`consumer-check: ${(error as Error).message}`);
  process.exitCode = 1;
} finally {
  await rm(folder, { recursive: true, force: true });
}
