// Which components BasaltUI has, read from its source, and whether the starter's gallery shows each one.
import { readdir, readFile } from "node:fs/promises";
import { join } from "node:path";

/** A public type with only these is data that a component takes. Any other protocol makes it a component. */
const VALUE_PROTOCOLS = new Set([
  "Sendable", "Equatable", "Hashable", "Identifiable", "CaseIterable", "Codable", "Error",
]);

const ATTRIBUTES = String.raw`(?:@\w+(?:\([^)]*\))?\s+)*`;
const declaration = (kinds: string) => String.raw`${ATTRIBUTES}public\s+(?:final\s+)?(?:${kinds})\s+(\w+)`;
const TYPE = new RegExp(String.raw`^${declaration("struct|class|enum|actor")}(?:<[^{]*?>)?\s*(?::([^{]*))?\{`, "gm");
const NAMED_TYPE = new RegExp(String.raw`^\s*${declaration("struct|class|enum")}`, "gm");
const CONFORMANCE = /^extension\s+(\w+)\s*:([^{]*)\{/gm;
const VIEW_EXTENSION = /^(public\s+)?extension\s+View\b[^{]*\{\n([\s\S]*?)^\}/gm;

/** The public structs, classes and enums one file declares, nested ones too. */
export function publicTypesIn(source: string): string[] {
  return [...source.matchAll(NAMED_TYPE)].map((t) => t[1]!);
}

/** Every Swift file under a folder, as paths below it. */
export async function swiftFiles(folder: string): Promise<string[]> {
  return (await readdir(folder, { recursive: true })).filter((name) => name.endsWith(".swift")).sort();
}

/** The components one file declares: its public views, styles and layouts, and its public view modifiers. */
export function componentsIn(source: string): string[] {
  const conformances = [...source.matchAll(CONFORMANCE)];
  const isComponent = (name: string, own = "") =>
    [own, ...conformances.filter((c) => c[1] === name).map((c) => c[2]!)]
      .flatMap((list) => list.replace(/\bwhere\b[\s\S]*/, "").split(","))
      .map((protocol) => protocol.trim())
      .some((protocol) => protocol !== "" && !VALUE_PROTOCOLS.has(protocol));
  const types = [...source.matchAll(TYPE)].filter((t) => isComponent(t[1]!, t[2])).map((t) => t[1]!);
  const modifiers = [...source.matchAll(VIEW_EXTENSION)].flatMap(([, isPublic, body]) => {
    const member = new RegExp(String.raw`^  ${ATTRIBUTES}${isPublic ? "(?:public\\s+)?" : "public\\s+"}(?:func|var)\s+(\w+)`, "gm");
    return [...body!.matchAll(member)].map((m) => m[1]!);
  });
  return [...new Set([...types, ...modifiers])];
}

/** Where the package keeps its components, below its root. */
export const COMPONENT_FOLDERS = ["Sources/BasaltCore/Components", "Sources/BasaltUI/Components"];

export async function packageComponents(root: string, platform?: "mac" | "ios"): Promise<string[]> {
  return (await Promise.all(COMPONENT_FOLDERS.map((folder) => componentsOf(join(root, folder), platform)))).flat();
}

/** The inside of a file that stands in `#if os(macOS)` as a whole, without swift format's indent; else undefined. */
export function macOnlyBody(source: string): string | undefined {
  const body = /^#if os\(macOS\)\n([\s\S]*)\n#endif\n?$/.exec(source)?.[1];
  return body?.replace(/^ {2}/gm, "");
}

/**
 * Every component under a folder, without the Mac's own for the iPhone. Throws on a file in which none is found: this
 * reader would miss it silently.
 */
export async function componentsOf(folder: string, platform?: "mac" | "ios"): Promise<string[]> {
  const found: string[] = [];
  for (const file of await swiftFiles(folder)) {
    const source = await readFile(join(folder, file), "utf8");
    const macOnly = macOnlyBody(source);
    const names = componentsIn(macOnly ?? source);
    if (names.length === 0) throw new Error(`${file} declares no component that tools/src/components.ts can read`);
    if (platform !== "ios" || macOnly === undefined) found.push(...names);
  }
  return found;
}

/** What is wrong with the gallery, one line for each component without an entry and each entry without a component. */
export function galleryFaults(components: string[], gallery: string): string[] {
  const entries = [...gallery.matchAll(/\bGalleryEntry\(\s*"(\w+)"/g)].map((m) => m[1]!);
  return [
    ...components.filter((name) => !entries.includes(name)).map((name) => `${name} has no entry in the gallery`),
    ...entries.filter((name) => !components.includes(name)).map((name) => `the gallery shows ${name}, which is no component`),
    ...entries.filter((name, at) => entries.indexOf(name) !== at).map((name) => `the gallery shows ${name} twice`),
  ];
}
