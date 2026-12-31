// Finds the revision that pins basalt-swift in an app's XcodeGen project.yml or Package.swift, without reparsing the file:
// a new pin replaces the revision's own characters and nothing else.

/** Where a revision's value stands in the file. */
export type Pin = { start: number; end: number; revision: string };

const URL = String.raw`github\.com[:/]jkrumm/basalt-swift(?:\.git)?/?(?![\w./-])`;

/** The pins of one manifest. Throws when it names basalt-swift but gives no literal revision. */
export function findPins(name: "project.yml" | "Package.swift", text: string): Pin[] {
  return name === "project.yml" ? yamlPins(text) : swiftPins(text);
}

/** The text with every pin set to `revision`. */
export function setPins(text: string, pins: Pin[], revision: string): string {
  return [...pins]
    .sort((a, b) => b.start - a.start)
    .reduce((out, pin) => out.slice(0, pin.start) + revision + out.slice(pin.end), text);
}

/** Comments turned into spaces, so every offset stays and a commented-out line matches nothing. */
function mask(text: string, comments: RegExp): string {
  return text.replace(comments, (match, string?: string) => string ?? match.replace(/[^\n]/g, " "));
}

function pin(match: RegExpExecArray, offset: number): Pin {
  const [start, end] = match.indices!.groups!.revision!;
  return { start: offset + start, end: offset + end, revision: match.groups!.revision! };
}

function yamlPins(text: string): Pin[] {
  const lines = mask(text, /("(?:\\.|[^"\\\n])*"|(?<![\w])'[^'\n]*')|(?<![^\s])#.*/g).split("\n");
  const offsets: number[] = [];
  lines.reduce((at, line) => (offsets.push(at), at + line.length + 1), 0);
  const names = new RegExp(String.raw`(?:\burl:\s*["']?[^\s"',}]*${URL}|\bgithub:\s*["']?jkrumm/basalt-swift(?![\w./-]))`);
  const value = String.raw`revision:\s*["']?(?<revision>[^\s"',}]+)`;
  const indent = (line: string) => line.length - line.trimStart().length;

  return lines.flatMap((line, at) => {
    if (!names.test(line)) return [];
    // A flow mapping: `{url: …, revision: …}`, where only the braces around the url belong to this package.
    const flow = braces(line, names.exec(line)!.index);
    if (flow) {
      const found = new RegExp(String.raw`\b${value}`, "d").exec(line.slice(...flow));
      if (found) return [pin(found, offsets[at]! + flow[0])];
    } else {
      const own = indent(line);
      const key = new RegExp(String.raw`^\s{${own}}${value}`, "d");
      // The package's other keys: the lines around the url that are not indented less than it.
      for (const step of [1, -1]) {
        for (let i = at + step; i >= 0 && i < lines.length; i += step) {
          const other = lines[i]!;
          if (other.trim() === "") continue;
          if (indent(other) < own) break;
          const found = key.exec(other);
          if (found) return [pin(found, offsets[i]!)];
        }
      }
    }
    throw new Error(`line ${at + 1} names basalt-swift without a revision`);
  });
}

/** The bounds of the innermost `{…}` of one line that holds the position. */
function braces(line: string, at: number): [number, number] | undefined {
  const open: number[] = [];
  for (let i = 0; i < line.length; i++) {
    if (line[i] === "{") open.push(i);
    else if (line[i] === "}") {
      const start = open.pop();
      if (start !== undefined && start < at && at < i) return [start, i + 1];
    }
  }
  return undefined;
}

function swiftPins(text: string): Pin[] {
  const code = mask(text, /("(?:\\.|[^"\\\n])*")|\/\/.*|\/\*[\s\S]*?\*\//g);
  const names = new RegExp(String.raw`"[^"\n]*${URL}"`, "g");
  return [...code.matchAll(names)].map((url) => {
    // The `.package(…)` call around the url.
    const open = code.lastIndexOf(".package(", url.index);
    let close = open + ".package(".length;
    for (let depth = 1; open >= 0 && close < code.length; close++) {
      if (code[close] === "(") depth++;
      else if (code[close] === ")" && --depth === 0) break;
    }
    const found =
      open < 0 || close < url.index // the last call before the url has already closed
        ? null
        : /(?:\brevision:\s*|\.revision\(\s*)"(?<revision>[^"\n]+)"/d.exec(code.slice(open, close));
    if (!found) {
      const line = code.slice(0, url.index).split("\n").length;
      throw new Error(`line ${line} names basalt-swift without a revision written as a string`);
    }
    return pin(found, open);
  });
}
