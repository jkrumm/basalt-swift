/** Payload version 1. `ChartPayload` in Sources/BasaltUI/Chart is its Swift side; one fixture tests both. */
export type ChartPayload = {
  version: 1;
  kind: "line" | "bar";
  title: string;
  unit: string;
  series: { name: string; points: { x: string; y: number | null }[] }[];
};

type Fields = Record<string, unknown>;

const isObject = (value: unknown): value is Fields => typeof value === "object" && value !== null;

const isPoint = (value: unknown) =>
  isObject(value) && typeof value.x === "string" && (value.y === null || Number.isFinite(value.y));

const isSeries = (value: unknown) =>
  isObject(value) && typeof value.name === "string" && Array.isArray(value.points) && value.points.every(isPoint);

/** The payload, or `null` for anything that is not one. */
export function parsePayload(value: unknown): ChartPayload | null {
  if (!isObject(value) || value.version !== 1) return null;
  if (value.kind !== "line" && value.kind !== "bar") return null;
  if (typeof value.title !== "string" || typeof value.unit !== "string") return null;
  if (!Array.isArray(value.series) || value.series.length === 0 || !value.series.every(isSeries)) return null;
  return value as ChartPayload;
}

/** Every x once, each series' own order kept: a label new to a later series goes before that series' next known one. */
function labels(payload: ChartPayload): string[] {
  const order: string[] = [];
  for (const series of payload.series) {
    let pending = new Set<string>();
    for (const { x } of series.points) {
      const at = order.indexOf(x);
      if (at < 0) {
        pending.add(x);
        continue;
      }
      order.splice(at, 0, ...pending);
      pending = new Set();
    }
    order.push(...pending);
  }
  return order;
}

/** One row per x, with each series' value there; a series without that x has a gap. */
export function rows(payload: ChartPayload): { x: string; values: (number | null)[] }[] {
  const values = payload.series.map((series) => new Map(series.points.map((point) => [point.x, point.y])));
  return labels(payload).map((x) => ({ x, values: values.map((byX) => byX.get(x) ?? null) }));
}
