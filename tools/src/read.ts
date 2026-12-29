// Reads basalt-ui's DTCG export (tools/dtcg) and resolves the four contexts of the resolver's modifier `theme`.
import { readFile } from "node:fs/promises";
import { join } from "node:path";

/** A color as exported: lowercase `#rrggbb` and its straight alpha, 1 when the export names none. */
export interface Paint {
  hex: string;
  alpha: number;
}

export type Scalar =
  | { kind: "dimension"; value: number; unit: "px" | "rem" }
  | { kind: "duration"; value: number; unit: "ms" | "s" }
  | { kind: "number"; value: number }
  | { kind: "fontWeight"; value: number }
  | { kind: "cubicBezier"; value: [number, number, number, number] };

export interface ThemeSet {
  /** Color roles by dotted id: `surface.canvas`, `accent.violet.brand`. */
  colors: Map<string, Paint>;
  scalars: Map<string, Scalar>;
}

/** The contexts a dynamic color needs, by their id in the export. */
export const SET_IDS = ["light", "dark", "light-contrast", "dark-contrast"] as const;
export type SetId = (typeof SET_IDS)[number];

export interface Export {
  /** The export's own provenance line, which names the basalt-ui version. */
  provenance: string;
  sets: Record<SetId, ThemeSet>;
}

interface Token {
  type: string;
  value: unknown;
}

type Json = Record<string, unknown>;
type Refs = { $ref: string }[];

const HEX = /^#[0-9a-f]{6}$/;

async function readJson(path: string): Promise<Json> {
  return JSON.parse(await readFile(path, "utf8")) as Json;
}

/** Every leaf of a DTCG file (an object with `$value`), keyed by its dotted path. */
function flatten(node: Json, path: string[], out: Map<string, Token>): void {
  for (const [key, child] of Object.entries(node)) {
    if (key.startsWith("$") || typeof child !== "object" || child === null) continue;
    const obj = child as Json;
    if (!("$value" in obj)) {
      flatten(obj, [...path, key], out);
      continue;
    }
    const id = [...path, key].join(".");
    if (typeof obj.$value === "string" && obj.$value.startsWith("{")) {
      throw new Error(`read: token ${id} is an alias (${obj.$value}); the export is expected to hold resolved values`);
    }
    out.set(id, { type: String(obj.$type), value: obj.$value });
  }
}

function refName(ref: string, kind: "sets" | "modifiers"): string {
  const prefix = `#/${kind}/`;
  if (!ref.startsWith(prefix)) throw new Error(`read: unsupported resolution ref ${ref}`);
  return ref.slice(prefix.length);
}

function finite(id: string, value: unknown): number {
  if (typeof value !== "number" || !Number.isFinite(value)) {
    throw new Error(`read: ${id} is ${JSON.stringify(value)}, not a number`);
  }
  return value;
}

function paintOf(id: string, token: Token): Paint {
  const { hex, alpha = 1 } = token.value as { hex?: string; alpha?: unknown };
  const lower = String(hex ?? "").toLowerCase();
  if (!HEX.test(lower)) throw new Error(`read: ${id} has no #rrggbb hex`);
  const share = finite(id, alpha);
  if (share < 0 || share > 1) throw new Error(`read: ${id} has the alpha ${share}, outside 0 to 1`);
  return { hex: lower, alpha: share };
}

function scalarOf(id: string, token: Token): Scalar {
  const v = token.value as { value?: unknown; unit?: unknown };
  switch (token.type) {
    case "dimension":
      if (v.unit !== "px" && v.unit !== "rem") throw new Error(`read: ${id} has the unit ${String(v.unit)}`);
      return { kind: "dimension", value: finite(id, v.value), unit: v.unit };
    case "duration":
      if (v.unit !== "ms" && v.unit !== "s") throw new Error(`read: ${id} has the unit ${String(v.unit)}`);
      return { kind: "duration", value: finite(id, v.value), unit: v.unit };
    case "number":
      return { kind: "number", value: finite(id, token.value) };
    case "fontWeight":
      return { kind: "fontWeight", value: finite(id, token.value) };
    case "cubicBezier": {
      const points = (token.value as unknown[]).map((p) => finite(id, p));
      if (points.length !== 4) throw new Error(`read: ${id} is not four numbers`);
      return { kind: "cubicBezier", value: points as [number, number, number, number] };
    }
    default:
      throw new Error(`read: ${id} has the unsupported type ${token.type}`);
  }
}

/** Reads the resolver in `dir` and resolves the four contexts; later sources override earlier ones. */
export async function readExport(dir: string): Promise<Export> {
  const resolver = await readJson(join(dir, "basalt.resolver.json"));
  const sets = (resolver.sets ?? {}) as Record<string, { sources: Refs }>;
  const modifiers = (resolver.modifiers ?? {}) as Record<string, { contexts: Record<string, Refs> }>;
  const order = (resolver.resolutionOrder ?? []) as Refs;

  const resolve = async (context: SetId): Promise<ThemeSet> => {
    const tokens = new Map<string, Token>();
    for (const { $ref } of order) {
      const sources = $ref.startsWith("#/sets/")
        ? sets[refName($ref, "sets")]?.sources
        : modifiers[refName($ref, "modifiers")]?.contexts[context];
      if (!sources) throw new Error(`read: the resolver defines no ${$ref} for the context ${context}`);
      for (const source of sources) flatten(await readJson(join(dir, source.$ref)), [], tokens);
    }
    const set: ThemeSet = { colors: new Map(), scalars: new Map() };
    for (const [id, token] of tokens) {
      if (token.type === "color") set.colors.set(id, paintOf(id, token));
      else set.scalars.set(id, scalarOf(id, token));
    }
    return set;
  };

  const light = await readJson(join(dir, "light.tokens.json"));
  const ext = (light.$extensions as Json | undefined)?.["com.basalt-ui"] as Json | undefined;
  if (typeof ext?.provenance !== "string") throw new Error("read: light.tokens.json names no provenance");
  return {
    provenance: ext.provenance,
    sets: {
      light: await resolve("light"),
      dark: await resolve("dark"),
      "light-contrast": await resolve("light-contrast"),
      "dark-contrast": await resolve("dark-contrast"),
    },
  };
}
