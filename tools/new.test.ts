import { afterAll, beforeAll, describe, expect, test } from "bun:test";
import { cp, mkdir, mkdtemp, readdir, readFile, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";
import { componentsIn, galleryFaults, macOnlyBody, packageComponents } from "./src/components";

const ROOT = join(import.meta.dir, "..");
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

/** Every file of the app as text, by its path. */
async function read(app: string): Promise<Map<string, string>> {
  const files = git(app, "ls-files").split("\n");
  return new Map(await Promise.all(files.map(async (file) => [file, await readFile(join(app, file), "utf8")] as const)));
}

let root: string;
/** A basalt-swift checkout with an origin of its own, so a pin needs no network. */
let checkout: string;
let head: string;
let apps = 0;

beforeAll(async () => {
  root = await mkdtemp(join(tmpdir(), "new-test-"));
  const origin = join(root, "origin.git");
  checkout = join(root, "package");
  git(root, "init", "-q", "--bare", "-b", "master", origin);
  git(root, "clone", "-q", origin, checkout);
  for (const path of [
    "LICENSE", ".swiftlint.base.yml", ".swift-format", "Package.swift", "rules", "Sources/BasaltCore/Components", "Sources/BasaltUI/Components",
    "tools/new.ts", "tools/adopt.ts", "tools/src", "tools/templates", "tools/package.json",
  ]) {
    await mkdir(dirname(join(checkout, path)), { recursive: true });
    await cp(join(ROOT, path), join(checkout, path), { recursive: true });
  }
  git(checkout, "add", "-A");
  git(checkout, "commit", "-qm", "the package");
  git(checkout, "push", "-q", "origin", "HEAD:master");
  head = git(checkout, "rev-parse", "HEAD");
});

afterAll(() => rm(root, { recursive: true, force: true }));

type Platform = "--mac" | "--ios";

function make(platform: Platform, name: string, options: string[] = [], out = join(root, `app-${apps++}`)) {
  const script = join(checkout, "tools/new.ts");
  return { app: out, ...run(root, "bun", script, name, platform, "--bundle-id", "com.example.app", "--out", out, ...options) };
}

/** Files that only this kind of app has. */
const OWN = {
  "--mac": ["App/AppDelegate.swift", "NotebookKit/Sources/NotebookSnapshots/Pictures.swift"],
  "--ios": ["App/PrivacyInfo.xcprivacy", "Tests/UI/StartTests.swift", "Tests/Unit/Pictures.swift"],
};
const PLATFORMS: Platform[] = ["--mac", "--ios"];

describe.each(PLATFORMS)("a new %s app", (platform) => {
  test("is complete, pinned to the head of master, and names no team", async () => {
    const { app, code, out } = make(platform, "Notebook");
    expect(out).toContain("staged and not committed");
    expect(code).toBe(0);
    const files = await read(app);
    for (const file of [
      ".claude/rules/basalt-swift.md", ".github/workflows/ci.yml", ".gitignore", "AGENTS.md", "App/NotebookApp.swift",
      "LICENSE", "Makefile", "NotebookKit/Package.swift", "README.md", "project.yml", ...OWN[platform],
    ]) {
      expect([...files.keys()]).toContain(file);
    }
    for (const other of PLATFORMS.filter((p) => p !== platform)) {
      for (const file of OWN[other]) expect([...files.keys()]).not.toContain(file);
    }
    for (const [file, text] of files) {
      expect(`${file}\n${text}`).not.toMatch(/__[A-Z_]+__/);
      expect(text).not.toMatch(/\bDEVELOPMENT_TEAM["']?\s*[:=]\s*["']?[A-Z0-9]{10}\b/);
      expect(text).not.toContain(root);
    }
    expect(files.get("project.yml")).toContain(`revision: ${head}`);
    expect(files.get("project.yml")).toContain("PRODUCT_BUNDLE_IDENTIFIER: com.example.app");
    expect(files.get("NotebookKit/Package.swift")).toContain(`revision: "${head}"`);
    expect(run(app, "bun", join(checkout, "tools/adopt.ts"), app, "--check").code).toBe(0);
    expect(run(app, "make", "basalt-pin").code).toBe(0);
    expect([...files.values()].join("\n")).not.toContain("Gallery");
  });

  test("on a checkout takes the path in place of the pin, and the gallery on request", async () => {
    const { app, code } = make(platform, "Notebook", ["--gallery", "--package", checkout]);
    expect(code).toBe(0);
    const files = await read(app);
    expect(files.get("project.yml")).toContain(`path: "${checkout}"`);
    expect(files.get("NotebookKit/Package.swift")).toContain(`path: "${checkout}"`);
    expect([...files.keys()]).toContain("NotebookKit/Sources/NotebookUI/Gallery.swift");
    for (const [file, text] of files) {
      expect(`${file}\n${text}`).not.toMatch(/__[A-Z_]+__/);
      expect(text).not.toMatch(/basalt-pin|revision:/);
    }
  });

  test("goes into a repository that has only its .git", async () => {
    const app = join(root, `cloned${platform}`);
    git(root, "init", "-q", app);
    expect(make(platform, "Notebook", ["--package", checkout], app).code).toBe(0);
  });
});

test("both kinds of app are made from the same package files", async () => {
  const [mac, ios] = await Promise.all(PLATFORMS.map((platform) => read(make(platform, "Notebook").app)));
  for (const file of ["Item.swift", "ItemEditor.swift", "ItemStore.swift"]) {
    const path = `NotebookKit/Sources/NotebookKit/${file}`;
    expect(ios!.get(path)).toBe(mac!.get(path)!);
  }
  const templates = join(ROOT, "tools/templates");
  const files = async (kind: string) =>
    (await readdir(join(templates, kind), { recursive: true, withFileTypes: true }))
      .filter((entry) => entry.isFile())
      .map((entry) => join(entry.parentPath, entry.name).slice(join(templates, kind).length));
  const shared = await files("shared");
  for (const kind of ["mac", "ios"]) expect((await files(kind)).filter((file) => shared.includes(file))).toEqual([]);
});

describe.each(PLATFORMS)("%s refuses", (platform) => {
  test("a folder that is not empty, and leaves it as it was", async () => {
    const app = join(root, `full${platform}`);
    await mkdir(app);
    await writeFile(join(app, "mine.txt"), "mine");
    const { code, out } = make(platform, "Notebook", [], app);
    expect(code).toBe(1);
    expect(out).toContain("is not empty");
    expect(await readdir(app)).toEqual(["mine.txt"]);
  });

  test.each(["notebook", "My-App", "3D", "Über", "Self", "Map"])("the name %s", async (name) => {
    const { app, code, out } = make(platform, name);
    expect(code).toBe(1);
    expect(out).toContain(name);
    expect(await Bun.file(join(app, "Makefile")).exists()).toBe(false);
  });

  test("a bundle id without a dot, and a call that names no kind of app or both", () => {
    const script = join(checkout, "tools/new.ts");
    const out = join(root, "none");
    expect(run(root, "bun", script, "Notebook", platform, "--bundle-id", "app", "--out", out).code).toBe(1);
    const call = ["bun", script, "Notebook", "--bundle-id", "com.example.app", "--out", out];
    expect(run(root, ...call).code).toBe(2);
    expect(run(root, ...call, ...PLATFORMS).code).toBe(2);
  });

  test("a gallery with a missing entry", async () => {
    const component = join(checkout, "Sources/BasaltUI/Components/Extra.swift");
    await writeFile(component, "public struct Extra: View {\n}\n");
    const { code, out } = make(platform, "Notebook", ["--gallery", "--package", checkout]);
    await rm(component);
    expect(code).toBe(1);
    expect(out).toContain("Extra has no entry in the gallery");
  });

  test("and removes what it wrote when a later step fails", async () => {
    const rules = join(checkout, "rules/apple-ui.md");
    const origin = git(checkout, "remote", "get-url", "origin");
    git(checkout, "remote", "set-url", "origin", join(root, "gone.git"));
    const { app, code, out } = make(platform, "Notebook");
    git(checkout, "remote", "set-url", "origin", origin);
    expect(await Bun.file(rules).exists()).toBe(true);
    expect(code).toBe(1);
    expect(out).toContain("adopt.ts");
    await expect(readdir(app)).rejects.toThrow();
  });
});

describe("the gallery", () => {
  test("shows every component of BasaltUI", async () => {
    const gallery = await readFile(
      join(import.meta.dir, "templates/gallery/__NAME__Kit/Sources/__NAME__UI/Gallery.swift"), "utf8");
    expect(galleryFaults(await packageComponents(ROOT), gallery)).toEqual([]);
  });

  test("a component is a public view, style, layout or view modifier, and no value it takes", () => {
    const source = `
public enum Kind: CaseIterable, Sendable {
}
public struct Row: Identifiable, Equatable {
}
@MainActor public struct Strip<Actions: View>: View {
}
public struct Bold: ButtonStyle {
}
public struct Later {
}
extension Later: View {
}
struct Hidden: View {
}
extension View {
  public func card(_ inset: Kind = .a) -> some View {
  }
  func helper() -> some View {
  }
}
`;
    expect(componentsIn(source)).toEqual(["Strip", "Bold", "Later", "card"]);
  });

  test("a file that is Mac only as a whole is read, and left out for the iPhone", async () => {
    const source = "#if os(macOS)\n  public struct Tip: View {\n  }\n#endif\n";
    expect(componentsIn(macOnlyBody(source) ?? "")).toEqual(["Tip"]);
    expect(macOnlyBody("public struct Row: View {\n}\n")).toBeUndefined();
    const everywhere = await packageComponents(ROOT, "ios");
    expect(everywhere).not.toContain("macTooltip");
    expect(await packageComponents(ROOT, "mac")).toContain("macTooltip");
  });

  test("names what is missing, unknown and double", () => {
    expect(galleryFaults(["A", "B"], 'GalleryEntry("A") GalleryEntry("A") GalleryEntry("C")')).toEqual([
      "B has no entry in the gallery",
      "the gallery shows C, which is no component",
      "the gallery shows A twice",
    ]);
  });
});
