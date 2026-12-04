// Execute our independently authored cases against the pinned reference's
// public API. This compares finding lines only, not edits or full equivalence.
import { createHash } from "node:crypto";
import { readFile, writeFile } from "node:fs/promises";
import { resolve, dirname } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const [referenceRoot, output] = process.argv.slice(2);
if (!referenceRoot || !output) {
  throw new Error("Usage: node Scripts/compare_recommended_reference.mjs REFERENCE_ROOT OUTPUT.json");
}
const revision = "92992da11c2da77f8c4261378563098f3dc77f80";
const root = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const fixturePath = resolve(root, "Tests/SetzerParserTests/LintFixtures/recommended-cases.json");
const fixtureBytes = await readFile(fixturePath);
const packageBytes = await readFile(resolve(referenceRoot, "package.json"));
const lockFile = "node_modules/.package-lock.json";
const lockBytes = await readFile(resolve(referenceRoot, lockFile));
const packageData = JSON.parse(packageBytes);
if (packageData.name !== "markdownlint" || packageData.version !== "0.42.2") {
  throw new Error("Expected markdownlint 0.42.2 from the declared revision");
}
const { lint } = await import(pathToFileURL(resolve(referenceRoot, "lib/exports-sync.mjs")));
const cases = [];
for (const fixture of JSON.parse(fixtureBytes)) {
  if (!fixture.reference) continue;
  const findings = lint({
    strings: { fixture: fixture.source },
    config: { default: false, [fixture.reference]: fixture.options ?? true },
  }).fixture;
  const lines = findings.map(finding => finding.lineNumber);
  cases.push({
    name: fixture.name, rule: fixture.rule, reference: fixture.reference,
    nativeExpectedLines: fixture.lines, referenceLines: lines,
    matches: JSON.stringify(lines) === JSON.stringify(fixture.lines),
    findings,
  });
}
const hash = bytes => createHash("sha256").update(bytes).digest("hex");
const result = {
  scope: "Own fixtures; finding-line comparison only. Native expectations are independently asserted by RecommendedRuleTests. No alias, message, range, option-profile or fix equivalence is certified.",
  reference: { repository: "https://github.com/DavidAnson/markdownlint", revision, version: packageData.version,
    packageSHA256: hash(packageBytes), lockFile, lockSHA256: hash(lockBytes) },
  runtime: { node: process.version, platform: process.platform, architecture: process.arch },
  fixturesSHA256: hash(fixtureBytes),
  compared: cases.length, matched: cases.filter(item => item.matches).length, cases,
};
await writeFile(output, JSON.stringify(result, null, 2) + "\n");
console.log(`${result.matched}/${result.compared} cases match at finding-line scope`);
for (const item of cases.filter(item => !item.matches)) {
  console.log(`${item.name}: native=${JSON.stringify(item.nativeExpectedLines)}, reference=${JSON.stringify(item.referenceLines)}`);
}
process.exitCode = result.matched === result.compared ? 0 : 1;
