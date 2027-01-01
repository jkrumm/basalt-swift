import { expect, test } from "bun:test";
import { join } from "node:path";
import { parsePayload, rows } from "./payload";

// The Swift test decodes the same file.
const fixture = Bun.file(join(import.meta.dir, "../../Tests/BasaltUITests/Fixtures/Chart/chart.json"));

test("the shared fixture is a payload, with its gap", async () => {
  const payload = parsePayload(await fixture.json());
  expect(payload?.kind).toBe("line");
  expect(payload?.series.map((series) => series.name)).toEqual(["Done", "Failed"]);
  expect(rows(payload!)).toEqual([
    { x: "Mon", values: [4, 1] },
    { x: "Tue", values: [7, null] },
    { x: "Wed", values: [5, 2] },
    { x: "Thu", values: [9, 0] },
  ]);
});

test("a label only a later series has keeps its place on the axis", () => {
  const points = (...xs: string[]) => xs.map((x) => ({ x, y: 1 }));
  const payload = parsePayload({
    version: 1,
    kind: "line",
    title: "",
    unit: "",
    series: [
      { name: "a", points: points("Tue", "Thu") },
      { name: "b", points: points("Mon", "Tue", "Wed", "Thu", "Fri") },
    ],
  });
  expect(rows(payload!).map((row) => row.x)).toEqual(["Mon", "Tue", "Wed", "Thu", "Fri"]);
});

test("anything else is refused and nothing throws", () => {
  const good = { version: 1, kind: "bar", title: "", unit: "", series: [{ name: "a", points: [] }] };
  expect(parsePayload(good)).not.toBeNull();
  const bad = [
    null,
    "chart",
    [],
    { ...good, version: 2 },
    { ...good, kind: "pie" },
    { ...good, title: 1 },
    { ...good, unit: undefined },
    { ...good, series: [] },
    { ...good, series: [null] },
    { ...good, series: [{ name: "a", points: [{ x: 1, y: 1 }] }] },
    { ...good, series: [{ name: "a", points: [{ x: "1" }] }] },
    { ...good, series: [{ name: "a", points: [{ x: "1", y: "1" }] }] },
  ];
  for (const value of bad) expect(parsePayload(value)).toBeNull();
});
