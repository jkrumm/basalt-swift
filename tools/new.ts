// Makes a new Mac or iPhone app that passes its own `make check`. The app belongs to its repository and is never written
// again.
//   bun new.ts <Name> --mac|--ios --bundle-id <id> --out <dir> [--gallery] [--package <basalt-swift checkout>]
import { existsSync } from "node:fs";
import { copyFile, mkdir, readdir, readFile, rm, writeFile } from "node:fs/promises";
import { dirname, join, resolve } from "node:path";
import { packageComponents, galleryFaults } from "./src/components";
import tools from "./package.json";

const ROOT = join(import.meta.dir, "..");
const TEMPLATES = join(import.meta.dir, "templates");
const GALLERY = "__NAME__Kit/Sources/__NAME__UI/Gallery.swift";
/** Copied as they are: this repository uses the same ones. */
const SHARED = ["LICENSE", ".swiftlint.base.yml", ".swift-format"];
const RESERVED = new Set([
  "Any", "App", "AppDelegate", "AppWindow", "Basalt", "BasaltApp", "BasaltCore", "BasaltUI", "Item", "Protocol", "Self", "Session",
  "Swift", "Testing", "Type", "View", "Window",
]);
const USAGE =
  "usage: bun new.ts <Name> --mac|--ios --bundle-id <id> --out <dir> [--gallery] [--package <basalt-swift checkout>]";

class Refusal extends Error {}
class Usage extends Error {}

/** A name that one of these systems' frameworks has would hide the framework or the app's own module. */
const PLATFORMS = {
  mac: { system: "macOS", sdk: "macosx" },
  ios: { system: "iOS", sdk: "iphoneos" },
} as const;
type Platform = keyof typeof PLATFORMS;

type Options = { platform: Platform; name: string; bundleId: string; out: string; gallery: boolean; package?: string };

function parse(args: string[]): Options {
  const values = new Map<string, string>();
  const flags = new Set<string>();
  for (let i = 0; i < args.length; i++) {
    const arg = args[i]!;
    if (["--mac", "--ios", "--gallery"].includes(arg)) flags.add(arg);
    else if (["--bundle-id", "--out", "--package"].includes(arg)) {
      const value = args[++i];
      if (value === undefined || value.startsWith("--")) throw new Usage(`${arg} needs a value`);
      values.set(arg, value);
    } else if (!arg.startsWith("-") && !values.has("name")) values.set("name", arg);
    else throw new Usage(`unknown argument ${arg}`);
  }
  const name = values.get("name");
  const bundleId = values.get("--bundle-id");
  const out = values.get("--out");
  if (!name || !bundleId || !out) throw new Usage("a name, --bundle-id and --out are needed");
  if (flags.has("--mac") === flags.has("--ios")) throw new Usage("one of --mac and --ios is needed");
  const platform = flags.has("--mac") ? "mac" : "ios";
  const local = values.get("--package");
  return { platform, name, bundleId, out: resolve(out), gallery: flags.has("--gallery"), package: local && resolve(local) };
}

/** Everything that can refuse, before the first write. */
async function validate(options: Options): Promise<void> {
  const { name, bundleId, out } = options;
  if (!/^[A-Z][A-Za-z0-9]*$/.test(name)) {
    throw new Refusal(`"${name}" is no Swift type name: a capital letter, then letters and digits`);
  }
  if (RESERVED.has(name)) throw new Refusal(`${name} is already a type or module that the app uses`);
  const { system, sdk } = PLATFORMS[options.platform];
  const frameworks = join(run(ROOT, "xcrun", "--sdk", sdk, "--show-sdk-path").trim(), "System/Library/Frameworks");
  const module = [name, `${name}Kit`, `${name}UI`].find((m) => existsSync(join(frameworks, `${m}.framework`)));
  if (module) throw new Refusal(`${name} makes a module ${module}, which ${system} already has`);
  if (!/^[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$/.test(bundleId)) {
    throw new Refusal(`"${bundleId}" is no bundle id: use letters, digits and hyphens, separated by dots`);
  }
  if (options.package) {
    if (/["\\\n]/.test(options.package)) throw new Refusal("the path of --package holds a quote or a backslash");
    if (!existsSync(join(options.package, "Package.swift"))) {
      throw new Refusal(`${options.package} is no Swift package`);
    }
  }
  if (existsSync(out) && (await readdir(out)).some((entry) => entry !== ".git")) {
    throw new Refusal(`${out} is not empty`);
  }
  if (options.gallery) {
    const components = await packageComponents(ROOT);
    const faults = galleryFaults(components, await readFile(join(TEMPLATES, "gallery", GALLERY), "utf8"));
    if (faults.length > 0) throw new Refusal(`the gallery and Sources/BasaltUI/Components differ:\n  ${faults.join("\n  ")}`);
  }
}

/** Keeps the lines under a true `__IF_…__` marker, up to the next marker, and drops the markers. */
function applyConditions(text: string, conditions: Record<string, boolean>): string {
  let keeps = true;
  return text
    .split("\n")
    .filter((line) => {
      const marker = /^\s*(?:#|\/\/) __(IF_[A-Z]+|END)__$/.exec(line)?.[1];
      if (marker === undefined) return keeps;
      if (marker !== "END" && !(marker in conditions)) throw new Error(`unknown marker ${marker}`);
      keeps = marker === "END" || conditions[marker]!;
      return false;
    })
    .join("\n");
}

function run(cwd: string, ...command: string[]): string {
  const done = Bun.spawnSync(command, { cwd });
  if (!done.success) throw new Error(`${command.join(" ")} failed:\n${done.stdout}${done.stderr}`.trimEnd());
  return done.stdout.toString();
}

async function generate(options: Options): Promise<void> {
  const { platform, name, out } = options;
  const conditions = {
    IF_MAC: platform === "mac",
    IF_IOS: platform === "ios",
    IF_PIN: !options.package,
    IF_LOCAL: !!options.package,
    IF_GALLERY: options.gallery,
  };
  const values: Record<string, string> = {
    __NAME__: name,
    __BUNDLE_ID__: options.bundleId,
    __SCHEME__: name.toLowerCase(),
    __PACKAGE__: options.package ?? "",
    // Only until adopt.ts writes the real one.
    __REVISION__: "0".repeat(40),
    __BASALT_CONFIG__: tools.devDependencies["basalt-config"],
    __BUN__: tools.packageManager.replace("bun@", ""),
  };
  const fill = (text: string) => text.replace(/__[A-Z_]+?__/g, (key) => values[key] ?? key);

  for (const template of ["shared", platform, ...(options.gallery ? ["gallery"] : [])]) {
    const from = join(TEMPLATES, template);
    for (const entry of await readdir(from, { recursive: true, withFileTypes: true })) {
      if (!entry.isFile() || entry.name === ".DS_Store") continue;
      const source = join(entry.parentPath, entry.name);
      // Under its real name the template's own ignore file would hide templates from git.
      const target = join(out, fill(source.slice(from.length + 1)).replace(/^gitignore$/, ".gitignore"));
      await mkdir(dirname(target), { recursive: true });
      await writeFile(target, fill(applyConditions(await readFile(source, "utf8"), conditions)));
    }
  }
  for (const file of SHARED) await copyFile(join(ROOT, file), join(out, file));

  // The order of the imports depends on the app's name.
  const sources = ["App", "Tests", `${name}Kit`].filter((folder) => existsSync(join(out, folder)));
  run(out, "swift", "format", "--in-place", "-r", ...sources);
  if (!existsSync(join(out, ".git"))) run(out, "git", "init", "--quiet");
  // The pin and the shared checks read what git tracks.
  run(out, "git", "add", "-A");
  if (!options.package) {
    run(out, process.execPath, join(import.meta.dir, "adopt.ts"), out);
    run(out, "git", "add", "-A");
  }
}

/** Takes a half-written app away again, so the next try finds the folder as this one did. */
async function clear(out: string, before: string[] | undefined): Promise<void> {
  if (before === undefined) return rm(out, { recursive: true, force: true });
  for (const entry of await readdir(out)) {
    if (!before.includes(entry)) await rm(join(out, entry), { recursive: true, force: true });
  }
}

try {
  const options = parse(Bun.argv.slice(2));
  await validate(options);
  const before = existsSync(options.out) ? await readdir(options.out) : undefined;
  try {
    await generate(options);
  } catch (error) {
    await clear(options.out, before);
    throw error;
  }
  console.log(`new: ${options.name} is in ${options.out}, staged and not committed`);
  console.log("new: next, run make check there");
} catch (error) {
  console.error(`new: ${(error as Error).message}`);
  if (error instanceof Usage) console.error(USAGE);
  process.exit(error instanceof Usage ? 2 : 1);
}
