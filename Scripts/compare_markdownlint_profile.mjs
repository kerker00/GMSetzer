// Execute the named compatibility profile against the frozen public program.
// Inputs are GMSetzer's own fixtures; no foreign implementation or test is used.
import {readFile,writeFile,mkdir,mkdtemp} from 'node:fs/promises';
import {execFileSync} from 'node:child_process';
import {resolve,dirname} from 'node:path';
import {fileURLToPath} from 'node:url';
import {corpus,hash} from './lint-reference/corpus.mjs';
import {markdownlintPosition} from './lint-reference/positions.mjs';
import {ReferenceWorker} from './lint-reference/isolated.mjs';
import {pinnedCheckout,sourceIdentity,runtimeIdentity,harnessIdentity} from './lint-reference/provenance.mjs';
const root=resolve(dirname(fileURLToPath(import.meta.url)),'..'), args=process.argv.slice(2), options={};
for(let i=0;i<args.length;i+=2){if(!['--reference','--probe','--output','--date'].includes(args[i])||!args[i+1]||options[args[i]])throw Error('Invalid profile comparison arguments');options[args[i]]=args[i+1];}
for(const key of ['--reference','--probe','--output','--date'])if(!options[key])throw Error('Missing '+key);
const revision='92992da11c2da77f8c4261378563098f3dc77f80', reference=resolve(options['--reference']), probe=resolve(options['--probe']);
pinnedCheckout(reference,revision);
const own=await corpus(root), catalogue=JSON.parse(execFileSync(probe,['--catalogue'],{maxBuffer:8<<20}));
const mappings=new Map(catalogue.rules.flatMap(r=>r.references.filter(x=>x.catalogue==='markdownlint').map(ref=>[r.id,ref.identifier])));
if(mappings.size!==53)throw Error('Expected 53 frozen rules');
const adapter=new ReferenceWorker('markdownlint',reference,await mkdtemp('/private/tmp/gmsetzer-wp24-profile-'));
try {
 const schema=await adapter.catalogue(), fields={}, inputs=[], boundaries=[], observations=[];
 for(const [id,entry]of mappings){
  const properties=schema.properties[entry].oneOf.find(x=>x.type==='object').properties;
  fields[entry]=Object.fromEntries(Object.entries(properties).filter(([key])=>!['enabled','severity'].includes(key)));
 }
 function add(item,entry,kind,settings){
  const unsupported=Object.entries(settings).filter(([key,v])=>!fields[entry][key]||typeof v==='number'&&v<(fields[entry][key].minimum??-Infinity)||key==='headings'&&Array.isArray(v)&&v.some(x=>!new RegExp(fields[entry][key].items.pattern).test(x)));
  if(unsupported.length){boundaries.push({id:item.id,entry,kind,reason:'native-option-profile',options:settings});return;}
  inputs.push({...item,id:entry+'/'+inputs.length,entry,profile:'markdownlint',options:settings,
   originalCase:item.id,originalExtensions:item.extensions??[],extensions:(item.extensions??[]).filter(x=>['frontmatter','footnotes','math'].includes(x))});
 }
 for(const item of own.cases){const entry=mappings.get(item.rule);if(!entry||item.source===undefined)continue;
  add(item,entry,'defaults',{});
  if(item.options&&Object.keys(item.options).length)add(item,entry,'configured',item.options);
 }
 const additionalBytes=await readFile(resolve(root,'Tests/SetzerParserTests/LintFixtures/markdownlint-profile-cases.json'));
 const ids=new Map([...mappings].map(([id,entry])=>[entry,id]));
 for(const [index,item]of JSON.parse(additionalBytes).cases.entries())add({...item,id:'markdownlint-profile-cases/'+index,rule:ids.get(item.entry)},item.entry,'profile-language',item.options??{});
 const output=resolve(options['--output']);await mkdir(output,{recursive:true});
 const inputPath=resolve(output,'profile-input.json');await writeFile(inputPath,JSON.stringify(inputs,null,2)+'\n');
 const nativeBytes=execFileSync(probe,[inputPath],{maxBuffer:64<<20,timeout:120_000});
 await writeFile(resolve(output,'profile-native.json'),nativeBytes);
 const native=new Map(JSON.parse(nativeBytes).cases.map(item=>[item.id,item]));
 const problems=[],rangeDifferences=[],oracleFailures=[];
 for(const item of inputs){
  let result;try{result=await adapter.check(JSON.parse(JSON.stringify({...item,options:Object.keys(item.options).length?item.options:undefined})));}
  catch(error){oracleFailures.push({id:item.id,entry:item.entry,case:item.originalCase,error:error.message});continue;}
  const actual=native.get(item.id);if(!actual)throw Error('Missing native profile result');
  const findings=actual.findings??[], normalized=findings.map(f=>{
   const location=f.location,bytes=Buffer.from(item.source);let start=location.lower??location.offset;
   if(start===undefined)return{line:location.line,column:null,length:null};
   let lineStart=start;while(lineStart>0&&![10,13].includes(bytes[lineStart-1]))lineStart--;
   const column=bytes.subarray(lineStart,start).toString('utf8').length+1;
   const length=location.upper===undefined?null:bytes.subarray(start,location.upper).toString('utf8').length;
   return{line:location.line,column,length};
  }).sort((a,b)=>a.line-b.line||(a.column??0)-(b.column??0));
  const expected=result.findings.map(f=>markdownlintPosition(item.source,f)).sort((a,b)=>a.line-b.line||(a.column??0)-(b.column??0));
  const lines=normalized.map(f=>f.line), expectedLines=expected.map(f=>f.line);
  if(actual.status!=='complete'||JSON.stringify(lines)!==JSON.stringify(expectedLines))problems.push({id:item.id,entry:item.entry,case:item.originalCase,status:actual.status,native:normalized,reference:expected,configurationIssues:actual.configurationIssues,skipped:actual.skippedRules});
  else for(let i=0;i<expected.length;i++)if(expected[i].column!==null&&(normalized[i].column!==expected[i].column||normalized[i].length!==expected[i].length))rangeDifferences.push({id:item.id,entry:item.entry,case:item.originalCase,native:normalized[i],reference:expected[i]});
  observations.push({id:item.id,entry:item.entry,case:item.originalCase,options:item.options,reference:result,expected,nativeStatus:actual.status,native:normalized});
 }
 const exercised={};for(const entry of mappings.values())exercised[entry]=Object.keys(fields[entry]).filter(name=>observations.some(item=>item.entry===entry&&Object.hasOwn(item.options,name)));
 const schemaProblems=[];
 const integerKinds=kind=>kind.control==='one-of'?kind.alternatives.flatMap(integerKinds):kind.control==='list'?integerKinds(kind.element):kind.control==='integer'?[kind]:[];
 const types=kind=>kind.control==='one-of'?[...new Set(kind.alternatives.flatMap(types))].sort():[['list','string-list'].includes(kind.control)?'array':['choice','regular-expression'].includes(kind.control)?'string':kind.control];
 for(const rule of catalogue.rules.filter(rule=>mappings.has(rule.id))){
  const entry=mappings.get(rule.id),native=rule.markdownlintOptions;
  if(!native||native.length!==Object.keys(fields[entry]).length){schemaProblems.push(entry+'/option-count');continue;}
  for(const [name,field]of Object.entries(fields[entry])){
   const option=native.find(option=>option.name===name);
   if(!option){schemaProblems.push(entry+'/'+name+'/missing');continue;}
   if(JSON.stringify(option.default)!==JSON.stringify(field.default))schemaProblems.push(entry+'/'+name+'/default');
   if(JSON.stringify(types(option.kind))!==JSON.stringify([field.type].flat().sort()))schemaProblems.push(entry+'/'+name+'/type');
   if(field.minimum!==undefined&&integerKinds(option.kind).some(kind=>kind.minimum!==field.minimum))schemaProblems.push(entry+'/'+name+'/minimum');
   if(field.enum&&JSON.stringify([...option.kind.choices].sort())!==JSON.stringify([...field.enum].sort()))schemaProblems.push(entry+'/'+name+'/choices');
  }
 }
 const missingOptions=Object.entries(fields).flatMap(([entry,properties])=>Object.keys(properties).filter(name=>!exercised[entry].includes(name)).map(name=>entry+'/'+name));
 const receipt={schemaVersion:1,date:options['--date'],profile:'markdownlint-0.42.2',revision,
  scope:'independently authored defaults and configured cases; native-only option boundaries and oracle errors stay explicit',
  runtime:await runtimeIdentity('markdownlint',reference),nativeSourceFiles:await sourceIdentity(root),harnessFiles:await harnessIdentity(root),
  comparatorSHA256:hash(await readFile(fileURLToPath(import.meta.url))),positionNormalizerSHA256:hash(await readFile(resolve(root,'Scripts/lint-reference/positions.mjs'))),nativeProbeSHA256:hash(await readFile(probe)),fixtureFiles:own.files,additionalCasesSHA256:hash(additionalBytes),
  counts:{rules:mappings.size,cases:inputs.length,observations:observations.length,problems:problems.length,rangeDifferences:rangeDifferences.length,oracleFailures:oracleFailures.length},
  fields,exercised,missingOptions,schemaProblems,boundaries,problems,rangeDifferences,oracleFailures,observations};
 pinnedCheckout(reference,revision);
 await writeFile(resolve(output,'profile-receipt.json'),JSON.stringify(receipt,null,2)+'\n');
 const byID=new Map(inputs.map(item=>[item.id,item]));
 const fixture={schemaVersion:1,profile:receipt.profile,revision,rules:53,cases:observations.map(observation=>{
  const item=byID.get(observation.id);
  return{id:item.id,name:item.originalCase,entry:item.entry,rule:item.rule,source:item.source,options:item.options,extensions:item.extensions,findings:observation.expected};
 })};
 await writeFile(resolve(output,'profile-fixture.json'),JSON.stringify(fixture,null,2)+'\n');
 console.log(JSON.stringify({...receipt.counts,missingOptions,schemaProblems}));
 if(problems.length||rangeDifferences.length||missingOptions.length||schemaProblems.length)process.exitCode=1;
}finally{await adapter.close();}
