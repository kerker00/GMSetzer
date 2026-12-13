// Run our independently authored fixture cases through the pinned markdownlint
// release and record its normalised findings, option schema, rule names and
// tags, and the findings of whole configurations with inline comments. The Swift
// alias acceptance tests compare native findings with this file; the reference
// code is executed as a black box and nothing of it is copied.
//
// Usage: node Scripts/compare_markdownlint_aliases.mjs REFERENCE_ROOT [--check]
//   REFERENCE_ROOT  markdownlint checkout at the pinned revision with its
//                   production dependencies installed
//   --check         fail instead of writing when the committed findings differ
import { createHash } from "node:crypto";
import { readFile, writeFile, mkdir } from "node:fs/promises";
import { resolve, dirname } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const args = process.argv.slice(2);
const check = args.includes("--check");
const referenceRoot = args.find(argument => !argument.startsWith("--"));
if (!referenceRoot) {
  throw new Error("Usage: node Scripts/compare_markdownlint_aliases.mjs REFERENCE_ROOT [--check]");
}
const revision = "92992da11c2da77f8c4261378563098f3dc77f80";
// Accepted aliases; whole configurations are compared for these only.
const accepted = ["MD001", "MD003", "MD004", "MD009", "MD010", "MD012", "MD014", "MD019", "MD021", "MD022", "MD023", "MD024", "MD025", "MD026",
  "MD029", "MD031", "MD032", "MD034", "MD035", "MD036", "MD038", "MD039", "MD041", "MD042", "MD045", "MD046", "MD047", "MD048", "MD051", "MD052", "MD053",
  "MD054", "MD055", "MD056", "MD058", "MD059", "MD060"];
// Compared but blocked: length units, malformed headings, tab geometry and
// conservative quote/emphasis detection with Unicode word boundaries, raw-text
// HTML protection, the native default-language option and resolved shortcut
// references before parenthesised text.
const rules = [...accepted, "MD013", "MD018", "MD020", "MD005", "MD007", "MD030", "MD027", "MD028", "MD037", "MD049", "MD050", "MD033", "MD040", "MD011"];
const fixtureFiles = ["recommended-cases", "whitespace-cases", "alias-cases", "length-cases", "heading-spacing-cases",
  "heading-style-cases", "list-cases", "inline-style-cases", "code-html-cases", "link-detail-cases", "table-footnote-cases"];
const root = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const fixtureDirectory = resolve(root, "Tests/SetzerParserTests/LintFixtures");
const findingsPath = resolve(fixtureDirectory, "markdownlint-reference.json");
const receiptPath = resolve(root, ".artifacts/lint-reference/alias-acceptance.json");

const hash = bytes => createHash("sha256").update(bytes).digest("hex");
const packageBytes = await readFile(resolve(referenceRoot, "package.json"));
const packageData = JSON.parse(packageBytes);
if (packageData.name !== "markdownlint" || packageData.version !== "0.42.2") {
  throw new Error("Expected markdownlint 0.42.2 from the declared revision");
}
const lockData = JSON.parse(await readFile(resolve(referenceRoot, "node_modules/.package-lock.json")));
const dependencies = Object.entries(lockData.packages)
  .map(([path, entry]) => `${path}@${entry.version}`).sort();
const { lint } = await import(pathToFileURL(resolve(referenceRoot, "lib/exports-sync.mjs")));

// Option profiles from the published configuration schema.
const schema = JSON.parse(await readFile(resolve(referenceRoot, "schema/markdownlint-config-schema.json")));
const options = {};
for (const rule of rules) {
  const entry = schema.properties[rule];
  const properties = {};
  for (const alternative of entry.oneOf ?? [entry]) Object.assign(properties, alternative.properties ?? {});
  options[rule] = {};
  for (const [name, property] of Object.entries(properties)) {
    if (name === "enabled" || name === "severity") continue;
    const profile = { type: property.type, default: property.default };
    if (property.minimum !== undefined) profile.minimum = property.minimum;
    if (property.maximum !== undefined) profile.maximum = property.maximum;
    if (property.items?.type) profile.items = property.items.type;
    if (property.enum) profile.enum = property.enum;
    options[rule][name] = profile;
  }
}

// Rule names and tag memberships, from the schema's descriptions such as
// "MD025/single-title/single-h1 : …" and "headings : MD001, MD003, …".
const catalogue = {};
for (const [key, property] of Object.entries(schema.properties)) {
  const rule = /^(MD\d{3})((?:\/[a-z0-9_-]+)+) : /.exec(property.description ?? "");
  if (rule && rule[1] === key) catalogue[key] = { names: rule[2].slice(1).split("/"), tags: [] };
}
for (const [key, property] of Object.entries(schema.properties)) {
  const tag = /^([a-z_]+) : (MD\d{3}(?:, MD\d{3})*)$/.exec(property.description ?? "");
  if (tag && tag[1] === key) for (const rule of tag[2].split(", ")) catalogue[rule].tags.push(key);
}

// markdownlint 0.42.2 skips the reference cache when MD052/MD053 run with no
// other rule, so one unrelated companion rule is always enabled and filtered out.
const lintCase = (source, rule, ruleOptions) => {
  const companion = rule === "MD009" ? "MD001" : "MD009";
  const config = { default: false, [companion]: true, [rule]: ruleOptions ?? true };
  return lint({ strings: { fixture: source }, config }).fixture
    .filter(finding => finding.ruleNames[0] === rule)
    .map(finding => finding.errorRange ? [finding.lineNumber, ...finding.errorRange] : [finding.lineNumber]);
};

const fixtures = {};
const cases = [];
const exercised = Object.fromEntries(rules.map(rule => [rule, new Set()]));
const divergences = [];
for (const file of fixtureFiles) {
  const bytes = await readFile(resolve(fixtureDirectory, `${file}.json`));
  fixtures[file] = hash(bytes);
  for (const fixture of JSON.parse(bytes)) {
    if (!fixture.reference) continue;
    if (!rules.includes(fixture.reference)) throw new Error(`Unexpected reference ${fixture.reference}`);
    for (const name of Object.keys(fixture.options ?? {})) exercised[fixture.reference].add(name);
    if (fixture.divergence) divergences.push({ file, name: fixture.name, reference: fixture.reference, reason: fixture.divergence });
    cases.push({ file, name: fixture.name, reference: fixture.reference, source: fixture.source,
      options: fixture.options ?? {}, findings: lintCase(fixture.source, fixture.reference, fixture.options) });
  }
}

// Whole markdownlint configurations: the findings of the mapped rules for one
// sample, with markdownlint's severity.
const configurationBytes = await readFile(resolve(fixtureDirectory, "markdownlint-config-cases.json"));
fixtures["markdownlint-config-cases"] = hash(configurationBytes);
// An extends chain is merged as markdownlint does: the nearer file's keys
// override the extended file's, which keep their position.
const merged = chain => chain.map(text => JSON.parse(text)).reduce((result, file) => {
  const { extends: _, ...keys } = file;
  return { ...result, ...keys };
}, {});
const configurations = JSON.parse(configurationBytes).map(item => ({
  name: item.name, ...(item.chain ? { chain: item.chain } : { config: item.config }), source: item.source,
  findings: lint({ strings: { fixture: item.source }, config: item.chain ? merged(item.chain) : JSON.parse(item.config) }).fixture
    .filter(finding => accepted.includes(finding.ruleNames[0]))
    .map(finding => [finding.ruleNames[0], finding.severity, finding.lineNumber,
      ...(finding.errorRange ?? [])]),
}));

const findings = { reference: { catalogue: "markdownlint", revision, version: packageData.version },
  fixtures, options, catalogue, cases, configurations };
const text = JSON.stringify(findings, null, 2) + "\n";
if (check) {
  const committed = await readFile(findingsPath, "utf8").catch(() => "");
  if (committed !== text) {
    console.error("markdownlint-reference.json is out of date; run without --check");
    process.exitCode = 1;
  } else {
    console.log(`${cases.length} reference cases and ${configurations.length} configurations are current`);
  }
} else {
  await writeFile(findingsPath, text);
  const perRule = Object.fromEntries(rules.map(rule => [rule, {
    cases: cases.filter(item => item.reference === rule).length,
    options: Object.keys(options[rule]),
    optionsExercised: Object.keys(options[rule]).filter(name => exercised[rule].has(name)),
  }]));
  const receipt = {
    scope: "Black-box execution of our own fixture cases; the Swift alias acceptance tests compare native findings, ranges and option profiles with these results.",
    reference: { repository: "https://github.com/DavidAnson/markdownlint", revision, version: packageData.version,
      packageSHA256: hash(packageBytes), dependencies: dependencies.length,
      dependencySHA256: hash(dependencies.join("\n")) },
    runtime: { node: process.version, platform: process.platform, architecture: process.arch },
    findingsSHA256: hash(text), cases: cases.length,
    comparedNatively: cases.length - divergences.length, divergences, rules: perRule,
    configurations: configurations.length,
    configurationDivergences: JSON.parse(configurationBytes).filter(item => item.divergence)
      .map(item => ({ name: item.name, reason: item.divergence })),
  };
  await mkdir(dirname(receiptPath), { recursive: true });
  await writeFile(receiptPath, JSON.stringify(receipt, null, 2) + "\n");
  console.log(`Recorded ${cases.length} reference cases for ${rules.length} rules and ${configurations.length} configurations`);
}
