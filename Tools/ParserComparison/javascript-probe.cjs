// Original public-API adapters. Dependencies resolve from the task-local prefix.
const fs = require('node:fs');
const path = require('node:path');
const { createRequire } = require('node:module');
const load = createRequire(path.resolve(process.env.COMPARISON_NODE_ROOT, 'package.json'));
const [name, mode, filename, profile, count] = process.argv.slice(2);
const iterations = Number(count);
if (profile !== 'commonmark' || !Number.isSafeInteger(iterations) || iterations < 1 || iterations > 100000) {
  throw new Error('invalid arguments');
}
const text = fs.readFileSync(filename, 'utf8');
let parse, render;
if (name === 'markdown-it') {
  const parser = load('markdown-it')('commonmark');
  parse = () => parser.parse(text, {});
  render = () => parser.render(text);
} else if (name === 'marked') {
  const { Marked } = load('marked');
  // Marked is contextual: disabling GFM does not establish full CommonMark parity.
  const parser = new Marked({ gfm: false, breaks: false, async: false });
  parse = () => parser.lexer(text);
  render = () => parser.parse(text);
} else {
  throw new Error('unknown parser');
}
if (mode === 'emit') {
  process.stdout.write(render());
} else {
  if (!['parse', 'html'].includes(mode)) throw new Error('invalid mode');
  const operation = mode === 'parse' ? () => parse().length : () => Buffer.byteLength(render(), 'utf8');
  for (let i = 0; i < 3; i++) operation();
  let observed = 0;
  const start = process.hrtime.bigint();
  for (let i = 0; i < iterations; i++) observed += operation();
  const elapsed = process.hrtime.bigint() - start;
  console.log(JSON.stringify({ elapsed_ns: Number(elapsed), iterations, observed }));
}
