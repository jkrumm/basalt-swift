import "basalt-ui/tokens.css";
import "./styles.css";
import { flushSync } from "react-dom";
import { createRoot } from "react-dom/client";
import { Chart } from "./Chart";
import { parsePayload } from "./payload";

const root = createRoot(document.getElementById("root")!);

function Notice() {
  const german = navigator.language.startsWith("de");
  return <p className="notice">{german ? "Dieses Diagramm kann nicht angezeigt werden." : "This chart cannot be shown."}</p>;
}

function render(value: unknown) {
  const payload = parsePayload(value);
  // Drawn before this returns: the host measures the page right after.
  flushSync(() => root.render(payload ? <Chart payload={payload} /> : <Notice />));
}

declare global {
  interface Window {
    basalt: { render: typeof render };
  }
}

window.basalt = { render };
