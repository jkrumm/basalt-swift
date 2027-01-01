// Builds the chart page.
//   bun scripts/build.ts           write it to Sources/BasaltUI/Resources/Chart
//   bun scripts/build.ts --check   fail when the committed build is not what web/ builds, or is over budget
import { mkdtempSync, readdirSync, readFileSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { $ } from "bun";

const BUDGET_BYTES = 1_500_000;

const web = join(import.meta.dir, "..");
const committed = join(web, "../Sources/BasaltUI/Resources/Chart");
const check = Bun.argv.includes("--check");
const out = check ? mkdtempSync(join(tmpdir(), "basalt-web-")) : committed;

await $`bun run build`.cwd(web).env({ ...process.env, WEB_OUT: out }).quiet();

// The page's CSS carries basalt-ui's tokens, so it draws from the same version as the Swift theme.
const pin = async (file: string) => {
  const { dependencies, devDependencies } = await Bun.file(join(web, file)).json();
  return dependencies?.["basalt-ui"] ?? devDependencies?.["basalt-ui"];
};
if (check && (await pin("package.json")) !== (await pin("../tools/package.json"))) {
  console.error("web: basalt-ui is pinned differently in web/package.json and tools/package.json");
  process.exit(1);
}

const names = readdirSync(out).toSorted();
if (check) {
  const same =
    names.join() === readdirSync(committed).toSorted().join() &&
    names.every((name) => readFileSync(join(out, name)).equals(readFileSync(join(committed, name))));
  if (!same) {
    console.error("web: the committed chart page is not what web/ builds; run 'make web-build' and commit the result");
    process.exit(1);
  }
}

const total = names.reduce((sum, name) => sum + Bun.gzipSync(readFileSync(join(out, name)), { level: 9 }).length, 0);
if (check) rmSync(out, { recursive: true });
console.log(`web: ${names.join(", ")}, ${total} B gzip, budget ${BUDGET_BYTES}`);
if (total > BUDGET_BYTES) {
  console.error("web: the chart page is over its budget");
  process.exit(1);
}
