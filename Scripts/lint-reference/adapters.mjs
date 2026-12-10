// Original black-box adapters. Import/build reference programs in their external
// checkouts; never copy their rule implementations or tests into GMSetzer.
import { createRequire } from 'node:module';
import { readFile, readdir, writeFile, mkdir, mkdtemp } from 'node:fs/promises';
import { execFileSync, spawnSync } from 'node:child_process';
import { pathToFileURL } from 'node:url';
import { resolve } from 'node:path';

const run = (binary, args, settings = {}) => {
  const result = spawnSync(binary, args, { encoding: 'utf8', timeout: 30_000, maxBuffer: 8 << 20, ...settings });
  if (result.error || ![0, 1].includes(result.status)) {
    throw new Error(`${binary}: ${result.error?.message ?? result.stderr?.slice(0, 2000) ?? `exit ${result.status}`}`);
  }
  return result;
};
const json = text => JSON.parse(text);
const imported = async (local, name) => import(pathToFileURL(local.resolve(name)).href);

// Materialize only caller-supplied fixture bytes inside a fresh task directory.
// A reference filesystem cannot represent APFS-equivalent logical keys twice.
export async function materialize(item, scratch) {
  const directory = await mkdtemp(resolve(scratch, 'case-'));
  const inputs = item.documents ?? [{path: item.key ?? item.path ?? 'fixture.md', source: item.source}];
  const paths = [], names = new Set();
  for (const input of inputs) {
    const path = input.path;
    if (!path || path.startsWith('/') || path.includes('\\') || path.includes('\0') || path.split('/').includes('..')) throw new Error('Invalid fixture path');
    const normal = process.platform === 'darwin' ? path.normalize('NFD') : path;
    if (names.has(normal)) throw new Error('Reference filesystem cannot represent distinct equivalent logical keys');
    names.add(normal);
    const target = resolve(directory, path);
    if (!target.startsWith(directory + '/')) throw new Error('Fixture escapes task directory');
    await mkdir(resolve(target, '..'), {recursive: true});
    await writeFile(target, input.source);
    paths.push(target);
  }
  for (const resource of item.resources ?? []) {
    if (resource.status !== 'present') continue;
    const normalizedResource = process.platform === 'darwin' ? resource.path.normalize('NFD') : resource.path;
    if (names.has(normalizedResource)) {
      if (resource.directory) throw new Error('Resource directory conflicts with a fixture document');
      continue;
    }
    if (resource.path.startsWith('/') || resource.path.includes('\\') || resource.path.split('/').includes('..')) throw new Error('Invalid resource fixture path');
    const target = resolve(directory, resource.path);
    if (!target.startsWith(directory + '/')) throw new Error('Resource fixture escapes task directory');
    if (resource.directory) await mkdir(target, {recursive: true});
    else { await mkdir(resolve(target, '..'), {recursive: true}); await writeFile(target, ''); }
  }
  return {directory, paths};
}

export async function nodeAdapter(name, root, scratch) {
  const local = createRequire(resolve(root, 'package.json'));
  if (name === 'markdownlint') {
    const { lint } = await import(pathToFileURL(resolve(root, 'lib/exports-sync.mjs')).href);
    const schema = json(await readFile(resolve(root, 'schema/markdownlint-config-schema.json'), 'utf8'));
    return {
      catalogue: () => schema,
      check(item) {
        const code = item.entry;
        const companion = code === 'MD009' ? 'MD001' : 'MD009';
        const findings = lint({strings: {fixture: item.source}, config: { default: false, [companion]: true, [code]: structuredClone(item.options ?? true) }}).fixture
          .filter(finding => finding.ruleNames[0] === code);
        return { kind: 'diagnostics', findings: findings.map(f => ({ line: f.lineNumber, column: f.errorRange?.[0] ?? null,
          length: f.errorRange?.[1] ?? null, detail: f.errorDetail, fixes: f.fixInfo ?? null })) };
      },
    };
  }
  if (name === 'remark-lint') {
    const { unified } = await imported(local, 'unified');
    const { VFile } = await imported(local, 'vfile');
    const { default: parse } = await imported(local, 'remark-parse');
    const { default: gfm } = await imported(local, 'remark-gfm');
    const { default: frontmatter } = await imported(local, 'remark-frontmatter');
    const plugins = new Map();
    const modules = (await readdir(resolve(root, 'packages'))).filter(x => x.startsWith('remark-lint-')).sort();
    return {
      catalogue: async () => ({ packages: await Promise.all(modules.map(async name => ({ name,
        package: json(await readFile(resolve(root, 'packages', name, 'package.json'), 'utf8')),
        documentation: await readFile(resolve(root, 'packages', name, 'readme.md'), 'utf8') }))) }),
      async check(item) {
        if (!modules.includes(item.entry)) throw new Error(`Unknown remark package ${item.entry}`);
        if (!plugins.has(item.entry)) plugins.set(item.entry, (await import(pathToFileURL(resolve(root, 'packages', item.entry, 'index.js')).href)).default);
        let processor = unified().use(parse).use(gfm);
        if (item.extensions?.includes('frontmatter')) processor = processor.use(frontmatter, ['yaml', 'toml']);
        processor = processor.use(plugins.get(item.entry), [2, item.options]);
        const file = new VFile({ value: item.source, path: item.path ?? 'fixture.md' });
        await processor.run(processor.parse(file), file);
        return { kind: 'diagnostics', findings: file.messages.map(m => ({ line: m.line ?? 0, column: m.column ?? null,
          end: m.place?.end ?? null, rule: m.ruleId, detail: m.reason })) };
      },
    };
  }
  if (name === 'obsidian-linter') {
    const { build } = local('esbuild');
    const files = (await readdir(resolve(root, 'src/rules'))).filter(x => x.endsWith('.ts')).sort();
    const entry = files.map(x => `import ${JSON.stringify(resolve(root, 'src/rules', x))};`).join('\n')
      + `\nexport {rules} from ${JSON.stringify(resolve(root, 'src/rules.ts'))};`;
    const entryPath = resolve(scratch, 'obsidian-entry.ts'), output = resolve(scratch, 'obsidian.cjs');
    await writeFile(entryPath, entry);
    await build({ entryPoints: [entryPath], bundle: true, platform: 'node', format: 'cjs', outfile: output, external: ['obsidian'], logLevel: 'silent' });
    const Module = local('node:module'), original = Module._load;
    class UnavailableUI { constructor() { throw new Error('Host UI is unavailable in the reference probe'); } }
    const sdk = { AbstractInputSuggest: UnavailableUI, Modal: UnavailableUI, Plugin: UnavailableUI, PluginSettingTab: UnavailableUI,
      getLanguage: () => 'en', moment: local('moment'), normalizePath(path) {
        if (path.includes('\\') || path.split('/').includes('..')) throw new Error('Non-canonical host path');
        return path;
      } };
    let rules;
    try {
      Module._load = function (name) {
        if (name === 'obsidian') return new Proxy(sdk, { get(object, key) {
          if (key in object) return object[key];
          throw new Error(`Unavailable Obsidian host API ${String(key)}`);
        } });
        return original.apply(this, arguments);
      };
      ({ rules } = createRequire(import.meta.url)(output));
    } finally { Module._load = original; }
    const key = r => r.type.toLowerCase() + ': ' + r.getName();
    return {
      catalogue: () => ({ rules: rules.map(r => ({ entry: key(r), alias: r.alias, options: r.getDefaultOptions() })) }),
      check(item) {
        const rule = rules.find(r => key(r) === item.entry);
        if (!rule) throw new Error(`Unknown Obsidian rule ${item.entry}`);
        const fileName = item.expectedTitle ?? (item.key ?? item.path ?? 'fixture.md').split('/').at(-1).replace(/\.[^.]*$/, '');
        const instant = item.expectedTimestamp ?? '2030-07-14T09:30:00Z';
        if (item.entry === 'paste: Add blockquote indentation on paste' && typeof item.referenceContext?.lineContent !== 'string') {
          throw new Error('Missing explicit host paste-line context');
        }
        const options = { ...rule.getDefaultOptions(), ...item.options, ...item.referenceContext, enabled: true, fileName,
          fileCreatedTime: instant, fileModifiedTime: instant, currentTime: sdk.moment.utc(instant) };
        const output = rule.apply(item.source, options);
        if (typeof output !== 'string') throw new Error('Formatter returned a non-string');
        return { kind: 'formatter', changed: output !== item.source, output };
      },
    };
  }
  throw new Error(`Not a Node reference: ${name}`);
}

export async function binaryAdapter(name, binary, root, scratch) {
  if (name === 'rumdl') return {
    catalogue: () => ({ rules: json(run(binary, ['rule', '--output-format', 'json']).stdout),
      schema: json(run(binary, ['schema', 'print']).stdout) }),
    async check(item) {
      const code = item.entry.split(' ')[0];
      const files = item.documents ? await materialize(item, scratch) : null;
      const options = Object.entries(item.options ?? {}).flatMap(([key, value]) => ['--config', `${code}.${key} = ${JSON.stringify(value)}`]);
      const result = run(binary, ['check', '--no-config', '--no-cache', '--enable', code, '--output-format', 'json',
        ...(files ? [...options, ...files.paths] : ['--stdin-filename', item.key ?? item.path ?? 'fixture.md', ...options, '-'])], { input: files ? undefined : item.source, cwd: files?.directory ?? scratch });
      const findings = json(result.stdout);
      if (!Array.isArray(findings)) throw new Error('rumdl did not return a finding array');
      return { kind: 'diagnostics', findings: findings.filter(f => (f.rule ?? f.code ?? f.rule_name) === code || f.rule_name?.startsWith(code)) };
    },
  };
  if (name === 'gomarklint') return {
    catalogue: async () => ({ documentation: await readFile(resolve(root, 'docs/content/docs/configuration.md'), 'utf8'),
      rules: await readFile(resolve(root, 'docs/content/docs/rules.md'), 'utf8') }),
    async check(item) {
      const files = await materialize(item, scratch), config = resolve(files.directory, 'gomarklint.json');
      await writeFile(config, JSON.stringify({ default: false, rules: { [item.entry]: item.options && Object.keys(item.options).length ? item.options : true } }));
      const result = run(binary, ['--config', config, '--output', 'json', ...files.paths], { cwd: files.directory });
      const findings = json(result.stdout);
      if (!findings.details || typeof findings.details !== 'object') throw new Error('gomarklint did not return its details object');
      return { kind: 'diagnostics', findings: Object.values(findings.details).flat() };
    },
  };
  if (name === 'mdsmith') {
    const listing = run(binary, ['help', 'rule']).stdout;
    const names = new Map(listing.split('\n').flatMap(line => { const m = /^(MDS\d+)\s+(\S+)/.exec(line); return m ? [[m[1], m[2]]] : []; }));
    return {
      catalogue: () => ({ listing, rules: [...names].map(([id, name]) => ({ id, name, documentation: run(binary, ['help', 'rule', name]).stdout })) }),
      async check(item) {
        const id = item.entry.split('-')[0], selected = names.get(id);
        if (!selected) throw new Error(`Unknown mdsmith rule ${item.entry}`);
        const files = await materialize(item, scratch), config = resolve(files.directory, 'mdsmith.json');
        const rules = Object.fromEntries([...names.values()].map(name => [name, false]));
        rules[selected] = Object.keys(item.options ?? {}).length ? item.options : true;
        await writeFile(config, JSON.stringify({ rules }));
        const result = run(binary, ['check', '--config', config, '--format', 'json', '--output', '-', ...files.paths], { cwd: files.directory });
        return { kind: 'diagnostics', findings: json(result.stdout) };
      },
    };
  }
  if (name === 'mado') return {
    catalogue: async () => ({ help: run(binary, ['check', '--help']).stdout,
      schema: json(await readFile(resolve(root, 'pkg/json-schema/mado.json'), 'utf8')) }),
    async check(item) {
      const files = await materialize(item, scratch), config = resolve(files.directory, 'mado.toml');
      const options = Object.entries(item.options ?? {}).map(([key, value]) => `${JSON.stringify(key)} = ${JSON.stringify(value)}`).join('\n');
      await writeFile(config, `[lint]\nrules = [${JSON.stringify(item.entry)}]\nrespect-ignore = false\nrespect-gitignore = "never"\n[lint.${item.entry.toLowerCase()}]\n${options}\n`);
      const result = run(binary, ['--config', config, 'check', '--output-format', 'markdownlint', ...files.paths], { cwd: files.directory });
      const findings = [];
      for (const line of result.stdout.split('\n')) {
        const match = /^(.*?):(\d+):(\d+) (MD\d+)\/([^ ]+) (.*)$/.exec(line);
        if (match) findings.push({file: match[1], line: Number(match[2]), column: Number(match[3]), rule: match[4], detail: match[6]});
        else if (line.trim() && !/^Found \d+ errors?\.$/.test(line) && line !== 'All checks passed!') throw new Error('Unparsed mado output: ' + line);
      }
      return { kind: 'diagnostics', findings };
    },
  };
  throw new Error(`Unknown binary reference: ${name}`);
}
