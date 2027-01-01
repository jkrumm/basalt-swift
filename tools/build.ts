// Writes BasaltTokens.generated.swift from the committed export.
//   bun build.ts           write it
//   bun build.ts --check   fail when the committed file is not what the export builds
import { join } from "node:path";
import { readExport } from "./src/read";
import { swiftOutput } from "./src/swift";

const OUTPUT = "Sources/BasaltCore/Theme/BasaltTokens.generated.swift";
const path = join(import.meta.dir, "..", OUTPUT);
const built = swiftOutput(await readExport(join(import.meta.dir, "dtcg")));

if (Bun.argv.includes("--check")) {
  const file = Bun.file(path);
  if (!(await file.exists()) || (await file.text()) !== built) {
    console.error(`tokens: ${OUTPUT} is not what tools/dtcg builds; run 'make tokens' and commit the result`);
    process.exit(1);
  }
  console.log(`tokens: ${OUTPUT} is current`);
} else {
  await Bun.write(path, built);
  console.log(`tokens: wrote ${OUTPUT}`);
}
