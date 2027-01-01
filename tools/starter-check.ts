// Proves the starter: makes the gallery app on this checkout, runs its own gate and draws its windows.
//   bun starter-check.ts    the pictures stay in .build/starter-snapshots
import { mkdtemp, readdir, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { componentsOf } from "./src/components";

const ROOT = join(import.meta.dir, "..");
const PICTURES = join(ROOT, ".build/starter-snapshots");

function run(cwd: string, ...command: string[]): void {
  console.log(`starter-check: ${command.join(" ")}`);
  const done = Bun.spawnSync(command, { cwd, stdout: "inherit", stderr: "inherit" });
  if (!done.success) throw new Error(`${command.slice(0, 2).join(" ")} failed`);
}

const folder = await mkdtemp(join(tmpdir(), "basalt-starter-"));
try {
  const app = join(folder, "Demo");
  await rm(PICTURES, { recursive: true, force: true });
  run(
    ROOT, process.execPath, join(import.meta.dir, "new.ts"), "Demo", "--mac", "--gallery",
    "--bundle-id", "com.example.demo", "--out", app, "--package", ROOT,
  );
  run(app, "make", "check");
  run(app, "make", "snapshots", `SNAPSHOTS=${PICTURES}`);

  // One light and one dark picture for each component, and none beside them.
  const drawn = (await readdir(PICTURES)).filter((file) => file.startsWith("gallery-") && file.endsWith(".png"));
  const components = await componentsOf(join(ROOT, "Sources/BasaltUI/Components"));
  const missing = components
    .flatMap((name) => ["light", "dark"].map((look) => ({ name, look })))
    .filter(({ name, look }) => !drawn.some((file) => new RegExp(`^gallery-${name}-\\d+-${look}\\.png$`).test(file)));
  if (missing.length > 0) throw new Error(`no picture of ${missing.map((m) => `${m.name} (${m.look})`).join(", ")}`);
  if (drawn.length !== components.length * 2) {
    throw new Error(`${drawn.length} gallery pictures for ${components.length} components, light and dark`);
  }
  console.log(`starter-check: ${components.length} components, ${drawn.length} pictures in ${PICTURES}`);
} catch (error) {
  console.error(`starter-check: ${(error as Error).message}`);
  process.exitCode = 1;
} finally {
  await rm(folder, { recursive: true, force: true });
}
