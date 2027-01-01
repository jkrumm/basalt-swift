import { Bars, Lines } from "basalt-ui/charts";
import { type ChartPayload, rows } from "./payload";

type Row = ReturnType<typeof rows>[number];

export function Chart({ payload }: { payload: ChartPayload }) {
  const number = new Intl.NumberFormat(navigator.language, { maximumFractionDigits: 2 });
  const unit = payload.unit ? ` ${payload.unit}` : "";
  const series = payload.series.map((one, index) => ({
    key: String(index),
    label: one.name,
    y: (row: Row) => row.values[index] ?? null,
    format: (value: number) => `${number.format(value)}${unit}`,
  }));
  const shared = {
    label: payload.title,
    data: rows(payload),
    x: { value: (row: Row) => row.x },
    y: payload.unit ? { title: payload.unit } : {},
    renderer: "svg" as const,
  };
  return (
    <figure className="chart">
      {payload.title ? <figcaption>{payload.title}</figcaption> : null}
      {payload.kind === "bar" ? (
        <Bars {...shared} layout="grouped" series={series.map((one) => ({ ...one, mark: "bar" as const }))} />
      ) : (
        <Lines {...shared} series={series.map((one) => ({ ...one, mark: "line" as const }))} />
      )}
    </figure>
  );
}
