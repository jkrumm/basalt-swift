// Writes BasaltTokens.generated.swift from the resolved export.
import { SET_IDS, type Export, type Paint, type Scalar } from "./read";

/** Points per rem. */
const REM = 16;

/** Export groups whose Swift name is not the group's own, capitalised. */
const GROUP_NAMES: Record<string, string> = { dur: "Duration", ease: "Easing" };

const GROUP_DOCS: Record<string, string> = {
  Accent: "The accents besides the default blue: each holds every role an accent may change.",
  Radius: "Corner radii in points.",
  Size: "Control sizes in points.",
  Weight: "Font weights on the CSS scale (400 is regular).",
  Tracking: "Letter spacing in em: multiply by the font size.",
  TextSize: "Type sizes in points.",
  LineHeight: "Line heights in points.",
  Duration: "Durations in seconds.",
  Rhythm: "Vertical rhythm in points.",
};

function capitalised(word: string): string {
  return word.charAt(0).toUpperCase() + word.slice(1);
}

/** `ink-muted` to `inkMuted`; a name that starts with a digit becomes `step1`. */
export function camel(name: string): string {
  const joined = name
    .split("-")
    .map((part, i) => (i === 0 ? part : capitalised(part)))
    .join("");
  return /^\d/.test(joined) ? `step${joined}` : joined;
}

function num(value: number): string {
  return Number(value.toFixed(6)).toString();
}

function rgba({ hex, alpha }: Paint): string {
  const digits = `0x${hex.slice(1).toUpperCase()}`;
  return alpha === 1 ? `RGBA(hex: ${digits})` : `RGBA(hex: ${digits}, alpha: ${num(alpha)})`;
}

/** Points for a length, seconds for a duration, the plain value for the rest. */
function scalar(value: Scalar): { type: string; literal: string } {
  switch (value.kind) {
    case "dimension":
      return { type: "Double", literal: num(value.unit === "rem" ? value.value * REM : value.value) };
    case "duration":
      return { type: "Double", literal: num(value.unit === "ms" ? value.value / 1000 : value.value) };
    case "number":
      return { type: "Double", literal: num(value.value) };
    case "fontWeight":
      return { type: "Int", literal: num(value.value) };
    case "cubicBezier": {
      const [x1, y1, x2, y2] = value.value.map(num);
      return { type: "CubicBezier", literal: `CubicBezier(x1: ${x1}, y1: ${y1}, x2: ${x2}, y2: ${y2})` };
    }
  }
}

/** One nested enum of the output: its members by Swift name, and the enums inside it. */
interface Group {
  members: Map<string, string>;
  groups: Map<string, Group>;
}

const emptyGroup = (): Group => ({ members: new Map(), groups: new Map() });

function groupAt(root: Group, path: string[]): Group {
  let node = root;
  for (const name of path) {
    let next = node.groups.get(name);
    if (!next) node.groups.set(name, (next = emptyGroup()));
    node = next;
  }
  return node;
}

function add(group: Group, name: string, declaration: string): void {
  if (group.members.has(name)) throw new Error(`swift: two tokens are named ${name}`);
  group.members.set(name, declaration);
}

function render(group: Group, depth: number): string {
  const pad = "  ".repeat(depth);
  const parts: string[] = [];
  if (group.members.size > 0) parts.push([...group.members.values()].map((line) => pad + line).join("\n"));
  for (const [name, child] of group.groups) {
    const doc = depth === 1 ? GROUP_DOCS[name] : undefined;
    parts.push(`${doc ? `${pad}/// ${doc}\n` : ""}${pad}public enum ${name} {\n${render(child, depth + 1)}\n${pad}}`);
  }
  return parts.join("\n\n");
}

function addColors(root: Group, { sets }: Export): void {
  const declare = (id: string, paint: (set: (typeof SET_IDS)[number]) => Paint | undefined) => {
    const [light, dark, lightContrast, darkContrast] = SET_IDS.map((set) => {
      const found = paint(set);
      if (!found) throw new Error(`swift: ${id} is missing in the set ${set}`);
      return rgba(found);
    });
    return ` = ColorPair(light: ${light}, dark: ${dark}, lightContrast: ${lightContrast}, darkContrast: ${darkContrast})`;
  };

  const ids = new Set(SET_IDS.flatMap((set) => [...sets[set].colors.keys()]));
  const baseIds = [...ids].filter((id) => !id.startsWith("accent."));
  const baseByName = new Map(baseIds.map((id) => [id.slice(id.indexOf(".") + 1), id]));
  if (baseByName.size !== baseIds.length) throw new Error("swift: two base roles share a name");

  for (const id of baseIds) {
    const [group = "", name = ""] = id.split(".");
    add(
      groupAt(root, [capitalised(camel(group))]),
      camel(name),
      `public static let ${camel(name)}${declare(id, (set) => sets[set].colors.get(id))}`,
    );
  }

  // The export lists an accent role only where it differs from the base, per set, so an absent one is the base role's value.
  const accents = [...ids].filter((id) => id.startsWith("accent.")).map((id) => id.split(".") as [string, string, string]);
  const presets = [...new Set(accents.map(([, preset]) => preset))];
  const names = new Set(accents.map(([, , name]) => name));
  for (const preset of presets) {
    for (const [name, base] of baseByName) {
      if (!names.has(name)) continue;
      const id = `accent.${preset}.${name}`;
      const paint = (set: (typeof SET_IDS)[number]) => sets[set].colors.get(id) ?? sets[set].colors.get(base);
      add(
        groupAt(root, ["Accent", capitalised(camel(preset))]),
        camel(name),
        `public static let ${camel(name)}${declare(id, paint)}`,
      );
    }
  }
  for (const name of names) if (!baseByName.has(name)) throw new Error(`swift: the accent role ${name} has no base role`);
}

function addScalars(root: Group, { sets }: Export): void {
  const scalars = sets.light.scalars;
  for (const [id, value] of scalars) {
    const [group = "", ...rest] = id.split(".");
    if (rest.length === 0) {
      const { type, literal } = scalar(value);
      add(root, camel(group), `public static let ${camel(group)}: ${type} = ${literal}`);
      continue;
    }
    if (group !== "text") {
      const name = camel(rest.join("-"));
      const { type, literal } = scalar(value);
      add(
        groupAt(root, [GROUP_NAMES[group] ?? capitalised(camel(group))]),
        name,
        `public static let ${name}: ${type} = ${literal}`,
      );
      continue;
    }
    const [rung = "", part = ""] = rest;
    const points = part === "line-height" ? lineHeight(rung, value, scalars) : value;
    const { literal } = scalar(points);
    if (part !== "size" && part !== "line-height") throw new Error(`swift: ${id} is neither a size nor a line height`);
    add(
      groupAt(root, [part === "size" ? "TextSize" : "LineHeight"]),
      camel(rung),
      `public static let ${camel(rung)}: Double = ${literal}`,
    );
  }
}

/** A unitless line height is a multiple of its rung's size; the output holds points for every rung. */
function lineHeight(rung: string, value: Scalar, scalars: Map<string, Scalar>): Scalar {
  if (value.kind !== "number") return value;
  const size = scalars.get(`text.${rung}.size`);
  if (size?.kind !== "dimension") throw new Error(`swift: text.${rung} has a line height and no size`);
  return { ...size, value: size.value * value.value };
}

export function swiftOutput(exp: Export): string {
  const root = emptyGroup();
  addColors(root, exp);
  addScalars(root, exp);
  return `// GENERATED FILE. DO NOT EDIT: \`make tokens\` writes it, \`make check\` fails when it is stale.
// Source: ${exp.provenance}
// swift-format-ignore-file

/// The basalt-ui tokens. One rem is ${REM} points; colors are sRGB in light, dark and both with increased contrast.
public enum BasaltTokens {
${render(root, 1)}
}
`;
}
