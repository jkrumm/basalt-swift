// Proves the starter: makes the gallery app on this checkout, runs its own gate and draws every component.
//   bun starter-check.ts --mac|--ios    the pictures stay in .build/starter-snapshots/<mac|ios>
import { copyFile, mkdtemp, readdir, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { packageComponents } from "./src/components";

const ROOT = join(import.meta.dir, "..");
/** What a picture's name says after the component and its width, and how often. */
const LOOKS = { mac: ["\\d+-light", "\\d+-dark"], ios: ["402-light", "402-dark", "375-light", "402-light-large"] };
/** The tests of BasaltUITesting's iPhone side: they need the simulator and an app, which only the new app has. */
const PHONE_TESTS = ["PhoneSnapshotTests.swift"];

const platform = process.argv[2]?.slice(2);
if ((platform !== "mac" && platform !== "ios") || process.argv.length !== 3) {
  console.error("usage: bun starter-check.ts --mac|--ios");
  process.exit(2);
}
const PICTURES = join(ROOT, ".build/starter-snapshots", platform);
// The app's own files are the same in every run, the package it is built on is not: a red run says nothing about the next.
const env = { ...process.env, BASALT_APPLE_RERUN: "1" };

function run(cwd: string, ...command: string[]): void {
  console.log(`starter-check: ${command.join(" ")}`);
  const done = Bun.spawnSync(command, { cwd, env, stdout: "inherit", stderr: "inherit" });
  if (!done.success) throw new Error(`${command.slice(0, 2).join(" ")} failed`);
}

const folder = await mkdtemp(join(tmpdir(), "basalt-starter-"));
try {
  const app = join(folder, "Demo");
  await rm(PICTURES, { recursive: true, force: true });
  run(
    ROOT, process.execPath, join(import.meta.dir, "new.ts"), "Demo", `--${platform}`, "--gallery",
    "--bundle-id", "com.example.demo", "--out", app, "--package", ROOT,
  );
  if (platform === "ios") {
    for (const file of PHONE_TESTS) {
      await copyFile(join(ROOT, "Tests/BasaltUITestingTests", file), join(app, "Tests/Unit", file));
    }
  }
  run(app, "make", "check", `SNAPSHOTS=${PICTURES}`);
  // The iPhone's pictures come from its tests, in the same simulator step.
  if (platform === "mac") run(app, "make", "snapshots", `SNAPSHOTS=${PICTURES}`);

  // One picture in each look for each component, and none beside them.
  const drawn = (await readdir(PICTURES)).filter((file) => file.startsWith("gallery-") && file.endsWith(".png"));
  const components = await packageComponents(ROOT, platform);
  const missing = components
    .flatMap((name) => LOOKS[platform].map((look) => ({ name, look })))
    .filter(({ name, look }) => !drawn.some((file) => new RegExp(`^gallery-${name}-${look}\\.png$`).test(file)));
  if (missing.length > 0) throw new Error(`no picture of ${missing.map((m) => `${m.name} (${m.look})`).join(", ")}`);
  if (drawn.length !== components.length * LOOKS[platform].length) {
    throw new Error(`${drawn.length} gallery pictures for ${components.length} components in ${LOOKS[platform].length} looks`);
  }
  console.log(`starter-check: ${components.length} components, ${drawn.length} pictures in ${PICTURES}`);
} catch (error) {
  console.error(`starter-check: ${(error as Error).message}`);
  process.exitCode = 1;
} finally {
  await rm(folder, { recursive: true, force: true });
}
