import { expect, test } from "bun:test";
import { cp, mkdtemp, readFile, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { readExport, type Export } from "./src/read";
import { camel, swiftOutput } from "./src/swift";

const DTCG = join(import.meta.dir, "dtcg");
const committed = await readExport(DTCG);

type Token = { $type?: string; $value: unknown };
type Tokens = Record<string, Record<string, Token>>;

/** The committed export with one file changed, read back. */
async function readWith(name: string, change: (tokens: Tokens) => void): Promise<Export> {
  const dir = await mkdtemp(join(tmpdir(), "tokens-test-"));
  try {
    await cp(DTCG, dir, { recursive: true });
    const path = join(dir, name);
    const tokens = JSON.parse(await readFile(path, "utf8")) as Tokens;
    change(tokens);
    await writeFile(path, JSON.stringify(tokens));
    return await readExport(dir);
  } finally {
    await rm(dir, { recursive: true });
  }
}

function set(tokens: Tokens, group: string, name: string, token: Token): void {
  (tokens[group] ??= {})[name] = token;
}

const paint = (hex: string, alpha?: number): Token => ({ $type: "color", $value: { hex, alpha } });

test("a color keeps its alpha and is opaque without one", () => {
  expect(committed.sets.light.colors.get("line.hairline")).toEqual({ hex: "#262629", alpha: 0.09 });
  expect(committed.sets.light.colors.get("surface.canvas")?.alpha).toBe(1);
});

test("an alpha outside 0 to 1 is refused", async () => {
  const read = readWith("light.tokens.json", (t) => set(t, "line", "hairline", paint("#262629", 9)));
  await expect(read).rejects.toThrow("line.hairline has the alpha 9");
});

test("a font weight is read as its number", () => {
  expect(committed.sets.light.scalars.get("weight.strong")).toEqual({ kind: "fontWeight", value: 600 });
});

test("a font weight by name is refused", async () => {
  const read = readWith("scalars.tokens.json", (t) => set(t, "weight", "body", { $type: "fontWeight", $value: "bold" }));
  await expect(read).rejects.toThrow('weight.body is "bold", not a number');
});

test("an unknown type is refused", async () => {
  const read = readWith("scalars.tokens.json", (t) => set(t, "weight", "body", { $type: "shadow", $value: {} }));
  await expect(read).rejects.toThrow("weight.body has the unsupported type shadow");
});

test("an alias is refused: the export holds resolved values", async () => {
  const read = readWith("dark.tokens.json", (t) => set(t, "surface", "canvas", { $type: "color", $value: "{surface.card}" }));
  await expect(read).rejects.toThrow("is an alias");
});

test("each set lands in its own slot, alpha included", () => {
  expect(swiftOutput(committed)).toContain(
    "public static let hairline = ColorPair(light: RGBA(hex: 0x262629, alpha: 0.09), dark: RGBA(hex: 0xE5E5E9, alpha: 0.09), " +
      "lightContrast: RGBA(hex: 0x262629, alpha: 0.35), darkContrast: RGBA(hex: 0xE5E5E9, alpha: 0.25))",
  );
});

test("an accent takes the base role wherever the export names no value of its own", () => {
  // Violet names on-brand in dark-contrast only.
  expect(swiftOutput(committed)).toContain(
    "public static let onBrand = ColorPair(light: RGBA(hex: 0xFFFFFF), dark: RGBA(hex: 0xFFFFFF), " +
      "lightContrast: RGBA(hex: 0xFFFFFF), darkContrast: RGBA(hex: 0x1E1A24))",
  );
});

test("a role that one set lacks is refused", async () => {
  const exp = await readWith("dark.tokens.json", (t) => delete t.surface?.canvas);
  expect(() => swiftOutput(exp)).toThrow("surface.canvas is missing in the set dark");
});

test("units convert: rem to points, ms to seconds, a unitless line height by its size", () => {
  const swift = swiftOutput(committed);
  const body = (name: string) => swift.split(`public enum ${name} {`)[1]?.split("}")[0];
  expect(body("TextSize")).toContain("md: Double = 15\n");
  expect(body("LineHeight")).toContain("display: Double = 30\n");
  expect(body("Duration")).toContain("fast: Double = 0.15\n");
  expect(body("Weight")).toContain("strong: Int = 600\n");
});

test("names become Swift identifiers", () => {
  expect(camel("ink-muted")).toBe("inkMuted");
  expect(camel("1")).toBe("step1");
});
