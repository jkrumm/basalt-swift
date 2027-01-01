// basalt-ui's platforms.json names the Swift part of each web part. A rename or removal here must show up there.
import { expect, test } from "bun:test";
import { readFile } from "node:fs/promises";
import { basename, join } from "node:path";
import { publicTypesIn, swiftFiles } from "./src/components";

const ROOT = join(import.meta.dir, "..");
const MAP = join(import.meta.dir, "node_modules/basalt-ui/platforms.json");
const COMPONENTS = /^Basalt(Core|UI)\/Components\//;

interface Part {
  name: string;
  targets: { swift: string };
}

/** The public types of each Swift file, keyed by its path under Sources/. */
async function publicTypes(): Promise<Map<string, string[]>> {
  const files = new Map<string, string[]>();
  for (const path of await swiftFiles(join(ROOT, "Sources"))) {
    files.set(path, publicTypesIn(await readFile(join(ROOT, "Sources", path), "utf8")));
  }
  return files;
}

/** One message per `twin:<Type>` entry whose type no source declares. */
function missingTwins(parts: Part[], files: Map<string, string[]>): string[] {
  const types = new Set([...files.values()].flat());
  return parts.flatMap(({ name, targets }) => {
    const type = targets.swift.startsWith("twin:") ? targets.swift.slice("twin:".length) : undefined;
    if (type === undefined || types.has(type)) return [];
    return [`platforms.json entry "${name}" names ${type}: no public struct, class or enum under Sources/`];
  });
}

const { parts } = JSON.parse(await readFile(MAP, "utf8")) as { parts: Part[] };
const files = await publicTypes();

test("every Swift twin in the platform map is a public type here", () => {
  expect(parts.some(({ targets }) => targets.swift.startsWith("twin:"))).toBe(true);
  expect(missingTwins(parts, files)).toEqual([]);
});

test("the check passes a real name and catches an invented one", () => {
  const entry = (name: string, swift: string): Part => ({ name, targets: { swift } });
  const map = [entry("status", "twin:StatusLabel"), entry("ghost", "twin:NoSuchView")];
  expect(missingTwins(map, files)).toEqual([
    'platforms.json entry "ghost" names NoSuchView: no public struct, class or enum under Sources/',
  ]);
});

// Some parts have no web twin, so this only reports.
test("lists the component files that no entry names", () => {
  const named = new Set(parts.map(({ targets }) => targets.swift.replace(/^twin:/, "")));
  const unnamed = [...files]
    .filter(([path, types]) => COMPONENTS.test(path) && !types.some((type) => named.has(type)))
    .map(([path]) => basename(path))
    .sort();
  console.log(`Components with no entry in platforms.json: ${unnamed.join(", ") || "none"}`);
});
