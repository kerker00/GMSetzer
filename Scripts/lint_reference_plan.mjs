// Inventory the frozen WP24 work without executing foreign implementations.
// This is preparation, never a successful differential-acceptance receipt.
import { readFile, readdir, writeFile } from "node:fs/promises";
import { pinnedCheckout } from './lint-reference/provenance.mjs';
import { createHash } from "node:crypto";
import { execFileSync } from "node:child_process";
import { fileURLToPath } from "node:url";
import { resolve, dirname } from "node:path";

const root = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const args = process.argv.slice(2);
const parsed = {};
for (let index = 0; index < args.length; index += 2) {
  const key = args[index];
  if (!["--probe", "--sources", "--output"].includes(key) || !args[index + 1] || parsed[key]) {
    throw new Error("Usage: node Scripts/lint_reference_plan.mjs --probe EXECUTABLE --sources SOURCES.json --output REPORT.json");
  }
  parsed[key] = args[index + 1];
}
for (const key of ["--probe", "--sources", "--output"]) if (!parsed[key]) throw new Error(`Missing ${key}`);
const hash = data => createHash("sha256").update(data).digest("hex");
const load = async path => JSON.parse(await readFile(path, "utf8"));
const ledgerPath = "Docs/Validation/L11/reference-ledger.json";
const ledgerBytes = await readFile(resolve(root, ledgerPath));
const ledger = JSON.parse(ledgerBytes);
const sources = await load(resolve(parsed["--sources"]));
const inventory = JSON.parse(execFileSync(resolve(parsed["--probe"]), ["--catalogue"], { maxBuffer: 8 << 20 }));
if (inventory.schemaVersion !== 1 || !Array.isArray(inventory.rules)) throw new Error("Invalid native probe catalogue");
const rules = new Map(inventory.rules.map(rule => [rule.id, rule]));
if (rules.size !== inventory.rules.length) throw new Error("Duplicate native rule ID");
for (const rule of ledger.rules) if (!rules.has(rule.id)) throw new Error(`Native implementation missing: ${rule.id}`);

const fixtures = {}, ownCases = new Map(), foreignCases = new Map();
const fixtureDirectory = resolve(root, "Tests/SetzerParserTests/LintFixtures");
for (const file of (await readdir(fixtureDirectory)).filter(file => file.endsWith(".json")).sort()) {
  const bytes = await readFile(resolve(fixtureDirectory, file));
  fixtures[file] = hash(bytes);
  const items = JSON.parse(bytes);
  if (!Array.isArray(items)) continue;
  for (const item of items) {
    if (typeof item.rule !== "string") continue;
    const rule = item.rule.startsWith("gmsetzer.") ? item.rule : "gmsetzer.lint." + item.rule;
    if (!rules.has(rule)) throw new Error(`${file}/${item.name}: fixture references missing native rule ${rule}`);
    ownCases.set(rule, (ownCases.get(rule) ?? 0) + 1);
    if (item.reference) foreignCases.set("markdownlint/" + item.reference, (foreignCases.get("markdownlint/" + item.reference) ?? 0) + 1);
  }
}
const references = [];
for (const ref of ledger.references) {
  const checkout = sources[ref.key];
  if (typeof checkout !== "string") throw new Error(`Missing source directory for ${ref.key}`);
  const actual = pinnedCheckout(resolve(checkout), ref.revision);
  references.push({ key: ref.key, repository: ref.repository, revision: actual, entries: ref.entries });
}
const entries = ledger.entries.map(entry => ({
  reference: entry.reference, entry: entry.entry, class: entry.class,
  nativeRules: entry.rules,
  ledgerEquivalence: entry.equivalence,
  ...(entry.note ? { boundaryOrDifference: entry.note } : {}),
  nativeFixtureCases: entry.rules.map(id => ({ id, cases: ownCases.get(id) ?? 0 })),
  existingMarkdownlintCases: foreignCases.get(entry.reference + "/" + entry.entry) ?? 0,
  // Native fixtures do not establish foreign option/default/finding parity.
  needsExecutedComparison: entry.equivalence === "unverified",
  needsOptionAudit: ["native", "alias", "host-input"].includes(entry.class),
}));
const files = {};
async function fingerprint(directory) {
  for (const entry of (await readdir(resolve(root, directory), { withFileTypes: true })).sort((a, b) => a.name < b.name ? -1 : a.name > b.name ? 1 : 0)) {
    const path = `${directory}/${entry.name}`;
    if (entry.isDirectory()) await fingerprint(path);
    else if (entry.isFile() && entry.name.endsWith(".swift")) files[path] = hash(await readFile(resolve(root, path)));
  }
}
await fingerprint("Sources");
files["Package.swift"] = hash(await readFile(resolve(root, "Package.swift")));
const counts = {};
for (const entry of entries) counts[entry.ledgerEquivalence] = (counts[entry.ledgerEquivalence] ?? 0) + 1;
const report = {
  schemaVersion: 1,
  status: "preparation-only",
  accepted: false,
  description: "Frozen reference and native-fixture inventory; no new foreign execution or option-parity claim.",
  sourceRevision: execFileSync("git", ["-C", root, "rev-parse", "HEAD"], { encoding: "utf8" }).trim(),
  sourceFiles: files,
  ledger: { path: ledgerPath, sha256: hash(ledgerBytes) },
  nativeCatalogueSHA256: hash(JSON.stringify(inventory)),
  nativeRules: inventory.rules.length,
  plannedNativeRules: ledger.rules.length,
  fixtureFiles: fixtures,
  references,
  priorLedgerStates: counts,
  pendingComparisons: entries.filter(entry => entry.needsExecutedComparison).length,
  entries,
};
await writeFile(resolve(parsed["--output"]), JSON.stringify(report, null, 2) + "\n");
console.log(`Preparation: ${entries.length} entries / ${references.length} pinned references / ${ledger.rules.length} implemented planned native IDs.`);
console.log(`${report.pendingComparisons} mappings still need executed comparison. This inventory does not establish acceptance.`);
