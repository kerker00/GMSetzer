// Build a manifest from GMSetzer's own fixtures, preserving original bytes and
// explicit host facts. No upstream implementation or upstream test is imported.
import {readFile,readdir,writeFile} from 'node:fs/promises';
import {resolve} from 'node:path';
import {createHash} from 'node:crypto';
// Native Int64 boundary cases must survive JavaScript's narrower integer range.
export const parseLossless = text => JSON.parse(text, (_key, value, context) =>
  typeof value === 'number' && Number.isInteger(value) && !Number.isSafeInteger(value)
    && /^-?\d+$/.test(context?.source ?? '') ? JSON.rawJSON(context.source) : value);
export const hash = data => createHash('sha256').update(data).digest('hex');
export async function corpus(root) {
  const directory=resolve(root,'Tests/SetzerParserTests/LintFixtures');
  const files={}, cases=[];
  for(const name of (await readdir(directory)).filter(x=>x.endsWith('.json')).sort()) {
    const bytes=await readFile(resolve(directory,name));
    const fixtures=parseLossless(bytes.toString('utf8'));
    if(!Array.isArray(fixtures))continue;
    files[name]=hash(bytes);
    for(const [index,item] of fixtures.entries()) {
      if(!item.rule || !('source'in item || 'documents'in item || 'bytes'in item))continue;
      cases.push({...item,id:name.replace(/\.json$/,'')+'/'+index,rule:item.rule.startsWith('gmsetzer.')?item.rule:'gmsetzer.lint.'+item.rule});
    }
  }
  return {files,cases};
}
export function verifyNative(inputs,report) {
  const outputs=new Map(report.cases.map(item=>[item.id,item]));
  if(outputs.size!==inputs.length || outputs.size!==report.cases.length)throw Error('Missing/duplicate native results');
  const problems=[];
  for(const item of inputs) {
    const actual=outputs.get(item.id);
    if(!actual)throw Error('Missing native case '+item.id);
    if(actual.status!==(item.completeness??'complete'))problems.push({id:item.id,kind:'completeness',expected:item.completeness??'complete',actual:actual.status});
    let expected,findings;
    if(item.expected) {
      expected=item.expected;
      findings=actual.findings?.map(f=>f.location.document+':'+f.location.line)??[];
    } else if(item.lines) {
      expected=item.lines;
      findings=actual.findings?.filter(f=>f.location.kind==='source').map(f=>f.location.line)??[];
    } else throw Error('Native fixture has no expected findings: '+item.id);
    if(JSON.stringify(findings)!==JSON.stringify(expected))problems.push({id:item.id,kind:'findings',expected,actual:findings});
  }
  return problems;
}
