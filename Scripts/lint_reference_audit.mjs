// Summarize actual observations and public option surfaces. Acceptance stays
// false while required profile tests or scope decisions are unresolved.
import {readFile,writeFile} from 'node:fs/promises';
import {resolve,dirname} from 'node:path';
import {fileURLToPath} from 'node:url';
import {execFileSync} from 'node:child_process';
import {sourceIdentity,harnessIdentity} from './lint-reference/provenance.mjs';
import {corpus} from './lint-reference/corpus.mjs';
import {referenceOptions,crosswalk} from './lint-reference/options.mjs';
import {parseLossless,hash} from './lint-reference/corpus.mjs';
const root=resolve(dirname(fileURLToPath(import.meta.url)),'..'),args=process.argv.slice(2),options={};
for(let i=0;i<args.length;i+=2){if(!['--input','--probe','--output','--date','--profile'].includes(args[i])||!args[i+1]||options[args[i]])throw Error('Invalid audit arguments');options[args[i]]=args[i+1];}
for(const key of ['--input','--probe','--output','--date'])if(!options[key])throw Error('Missing '+key);
if(!/^\d{4}-\d{2}-\d{2}$/.test(options['--date']))throw Error('Invalid evidence date');
const directory=resolve(options['--input']),load=async path=>parseLossless(await readFile(path,'utf8'));
const ledgerBytes=await readFile(resolve(root,'Docs/Validation/L11/reference-ledger.json')),ledger=JSON.parse(ledgerBytes);
const nativeBytes=execFileSync(resolve(options['--probe']),['--catalogue'],{maxBuffer:8<<20}),native=parseLossless(nativeBytes.toString('utf8'));
const profile=options['--profile']?await load(resolve(options['--profile'])):null;
const probeSHA256=hash(await readFile(resolve(options['--probe'])));
const own=await corpus(root),sourcesIdentity=await sourceIdentity(root),harness=await harnessIdentity(root);
if(profile){
 if(profile.revision!==ledger.references.find(r=>r.key==='markdownlint').revision||profile.counts.rules!==53||profile.counts.problems||profile.counts.rangeDifferences||profile.missingOptions.length||profile.schemaProblems?.length)throw Error('Incomplete markdownlint profile comparison');
 if(JSON.stringify(profile.nativeSourceFiles)!==JSON.stringify(sourcesIdentity)||JSON.stringify(profile.harnessFiles)!==JSON.stringify(harness)||profile.nativeProbeSHA256!==probeSHA256||JSON.stringify(profile.fixtureFiles)!==JSON.stringify(own.files))throw Error('Stale markdownlint profile evidence');
}
const descriptors=new Map(native.rules.map(rule=>[rule.id,rule]));
const entries=[],artifacts={};
for(const reference of ledger.references){
 const observationsPath=resolve(directory,reference.key+'-observations.json'),cataloguePath=resolve(directory,reference.key+'-catalogue.json');
 const bytes=await readFile(observationsPath),catalogueBytes=await readFile(cataloguePath),observations=JSON.parse(bytes),catalogue=JSON.parse(catalogueBytes);
 if(observations.nativeProbeSHA256!==probeSHA256)throw Error('Stale probe executable identity');
 if(observations.reference.revision!==reference.revision)throw Error('Stale reference revision');
 if(observations.ledgerSHA256!==hash(ledgerBytes))throw Error('Stale ledger identity');
 if(JSON.stringify(observations.fixtureFiles)!==JSON.stringify(own.files))throw Error('Stale fixture identity');
 if(JSON.stringify(observations.nativeSourceFiles)!==JSON.stringify(sourcesIdentity))throw Error('Stale native source identity');
 if(JSON.stringify(observations.harnessFiles)!==JSON.stringify(harness))throw Error('Stale comparison harness identity');
 artifacts[reference.key]={observationsSHA256:hash(bytes),catalogueSHA256:hash(catalogueBytes)};
 const ownEntries=ledger.entries.filter(entry=>entry.reference===reference.key);
 if(observations.rows.length!==ownEntries.length)throw Error('Missing reference rows: '+reference.key);
 for(const entry of ownEntries){
  const row=observations.rows.find(row=>row.entry===entry.entry);
  if(!row)throw Error('Missing reference entry');
  const mapped=entry.rules.map(id=>({id,options:descriptors.get(id)?.options??[]}));
  const selected=entry.profile?entry.rules.map(id=>({id,profile:entry.profile,options:descriptors.get(id)?.markdownlintOptions??[]})):mapped;
  if(entry.profile&&!profile)throw Error('Named markdownlint profile requires --profile evidence');
  const foreign=referenceOptions(reference.key,entry.entry,catalogue);
  const failures=row.cases.filter(c=>c.error).map(c=>({id:c.id,profile:c.profile,error:c.error}));
  const defaults=row.cases.filter(c=>c.profile==='defaults'),configured=row.cases.filter(c=>c.profile==='configured');
  const flatten=result=>result?.kind==='document-results'?result.documents.flatMap(doc=>flatten(doc.result)):result?.findings??[];
  const differences=row.cases.filter(c=>c.nativeStatus==='complete'&&!c.error&&c.reference?.kind!=='formatter'&&c.reference?.kind!=='document-results'
    &&JSON.stringify(c.nativeLocations.map(l=>l.line))!==JSON.stringify(flatten(c.reference).map(f=>f.line)));
  entries.push({reference:reference.key,entry:entry.entry,class:entry.class,nativeRules:entry.rules,ledgerEquivalence:entry.equivalence,
    ...(entry.note?{rationale:entry.note}:{}),
    nativeOptionProfiles:mapped,
    ...(entry.profile?{verifiedOptionProfiles:selected}:{}),
    referenceOptions:{source:foreign.source,fields:crosswalk(foreign,selected.flatMap(rule=>rule.options)).map(field=>({...field,configurationDisposition:entry.profile?'executed-named-profile':'canonical-native-profile; foreign import unsupported'}))},
    observations:{total:row.cases.length,defaults:defaults.length,configured:configured.length,nativeIncomplete:row.cases.filter(c=>c.nativeStatus!=='complete').length,
      differencesByLine: differences.length,failures},
    // Neither field-name similarity nor a default-only corpus proves every
    // upstream option or formatter/fix behavior.
    parityAcceptance:entry.profile?'executed-markdownlint-profile':entry.equivalence==='verified'?'previously-verified-alias':entry.equivalence==='none'?'explicit-boundary':entry.equivalence==='differs'?'documented-different-profile':'native-profile-only'});
 }
}
const report={schemaVersion:1,date:options['--date'],status:'reference-audit',accepted:false,
 scope:'All frozen entries and public option surfaces inventoried; observations of independently authored native fixtures. Finite/default-only runs do not establish full foreign parity.',
 auditorSHA256:hash(await readFile(fileURLToPath(import.meta.url))),optionsExtractorSHA256:hash(await readFile(resolve(root,'Scripts/lint-reference/options.mjs'))),
 ...(profile?{markdownlintProfileEvidenceSHA256:hash(await readFile(resolve(options['--profile']))),markdownlintProfileCounts:profile.counts}:{}),ledgerSHA256:hash(ledgerBytes),nativeCatalogueSHA256:hash(nativeBytes),nativeRules:descriptors.size,
 artifacts,counts:{entries:entries.length,observations:entries.reduce((n,e)=>n+e.observations.total,0),
  optionFields:entries.reduce((n,e)=>n+e.referenceOptions.fields.length,0),executionFailures:entries.reduce((n,e)=>n+e.observations.failures.length,0),
  nativeOnlyProfiles:entries.filter(e=>e.parityAcceptance==='native-profile-only').length},
 entries};
await writeFile(resolve(options['--output']),JSON.stringify(report,null,2)+'\n');
console.log(JSON.stringify(report.counts));
console.log('Full reference parity is not accepted; review recorded differences, failures and explicit native-profile boundaries. Release gates remain separate.');
