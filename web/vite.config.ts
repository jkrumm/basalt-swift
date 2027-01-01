import react from "@vitejs/plugin-react";
import { defineConfig, type Plugin } from "vite";

/**
 * The island serves flat files under its own scheme: the module script becomes a classic script at the end of <body>, so
 * `window.basalt` exists when the host first calls it, and `crossorigin` goes.
 */
function classicScript(): Plugin {
  return {
    name: "classic-script",
    enforce: "post",
    transformIndexHtml(html) {
      const script = /\s*<script type="module"[^>]*\ssrc="([^"]+)"[^>]*><\/script>/;
      const src = script.exec(html)?.[1];
      if (!src) throw new Error("no module script in index.html");
      return html
        .replace(script, "")
        .replace(/\scrossorigin(="[^"]*")?/g, "")
        .replace("</body>", `  <script src="${src}"></script>\n  </body>`);
    },
  };
}

export default defineConfig({
  base: "./",
  plugins: [react(), classicScript()],
  build: {
    outDir: process.env.WEB_OUT ?? "../Sources/BasaltUI/Resources/Chart",
    emptyOutDir: true,
    assetsDir: "",
    assetsInlineLimit: 0,
    sourcemap: false,
    cssCodeSplit: false,
    modulePreload: false,
    target: "es2022",
    reportCompressedSize: false,
    rolldownOptions: {
      output: {
        format: "iife",
        inlineDynamicImports: true,
        entryFileNames: "chart.js",
        assetFileNames: "chart[extname]",
      },
    },
  },
});
