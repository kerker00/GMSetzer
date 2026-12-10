// Execute pinned references as black boxes on our own retained cases. Raw
// observations, errors and incomplete inputs remain separate from parity claims.
import {readFile,writeFile,mkdir,mkdtemp} from 'node:fs/promises';
import {execFileSync} from 'node:child_process';
import {resolve,dirname} from 'node:path';
import {fileURLToPath} from 'node:url';
import {binaryAdapter} from './lint-reference/adapters.mjs';
import {pinnedCheckout,sourceIdentity,runtimeIdentity,harnessIdentity} from './lint-reference/provenance.mjs';
import {httpFixture} from './lint-reference/http-fixture.mjs';
import {ReferenceWorker} from './lint-reference/isolated.mjs';
import {corpus,hash,verifyNative} from './lint-reference/corpus.mjs';

const root=resolve(dirname(fileURLToPath(import.meta.url)),'..');
const args=process.argv.slice(2), options={};
for(let i=0;i<args.length;i+=2){
 if(!['--sources','--binaries','--probe','--output','--reference'].includes(args[i]) || !args[i+1] || options[args[i]])throw Error('Invalid comparison arguments');
 options[args[i]]=args[i+1];
}
for(const key of ['--sources','--binaries','--probe','--output'])if(!options[key])throw Error('Missing '+key);
const sources=JSON.parse(await readFile(options['--sources'],'utf8'));
const binaries=JSON.parse(await readFile(options['--binaries'],'utf8'));
const ledgerBytes=await readFile(resolve(root,'Docs/Validation/L11/reference-ledger.json'));
const ledger=JSON.parse(ledgerBytes), own=await corpus(root);
const output=resolve(options['--output']);await mkdir(output,{recursive:true});
const input=resolve(output,'native-cases.json');await writeFile(input,JSON.stringify(own.cases,null,2)+'\n');
const nativeBytes=execFileSync(resolve(options['--probe']),[input],{maxBuffer:64<<20,timeout:120_000});
await writeFile(resolve(output,'native-results.json'),nativeBytes);
const sourcesIdentity=await sourceIdentity(root), harness=await harnessIdentity(root), probeSHA256=hash(await readFile(resolve(options['--probe'])));
const native=JSON.parse(nativeBytes), nativeOriginal=new Map(JSON.parse(nativeBytes).cases.map(item=>[item.id,item])), nativeProblems=verifyNative(own.cases,native);
await writeFile(resolve(output,'native-check.json'),JSON.stringify({cases:own.cases.length,problems:nativeProblems},null,2)+'\n');
if(nativeProblems.length)throw Error(`Native adapter differs from ${nativeProblems.length} own expectations; refusing reference comparisons`);
const defaults=own.cases.map(item=>({...item,id:item.id+'/defaults',options:{}}));
const defaultInput=resolve(output,'native-default-cases.json');await writeFile(defaultInput,JSON.stringify(defaults)+'\n');
const nativeDefaultBytes=execFileSync(resolve(options['--probe']),[defaultInput],{maxBuffer:64<<20,timeout:120_000});
await writeFile(resolve(output,'native-default-results.json'),nativeDefaultBytes);
const nativeDefaults=new Map(JSON.parse(nativeDefaultBytes).cases.map(item=>[item.id.replace(/\/defaults$/,''),item]));
const references=options['--reference']?ledger.references.filter(ref=>ref.key===options['--reference']):ledger.references;
if(!references.length)throw Error('Unknown reference');
for(const reference of references) {
 const source=sources[reference.key];
 pinnedCheckout(source,reference.revision);
 const runtime=await runtimeIdentity(reference.key,source,binaries[reference.key]);
 const scratch=await mkdtemp('/private/tmp/gmsetzer-wp24-'+reference.key+'-');
 const adapter=['markdownlint','remark-lint','obsidian-linter'].includes(reference.key)
   ?new ReferenceWorker(reference.key,source,scratch):await binaryAdapter(reference.key,binaries[reference.key],source,scratch);
 const catalogue=await adapter.catalogue();
 const catalogueBytes=JSON.stringify(catalogue,null,2)+'\n';
 await writeFile(resolve(output,reference.key+'-catalogue.json'),catalogueBytes);
 const rows=[];
 const entries=ledger.entries.filter(entry=>entry.reference===reference.key);
 for(const entry of entries) {
   const cases=[];
   if(['native','host-input','alias'].includes(entry.class)) {
     const inputs=own.cases.filter(item=>entry.rules.includes(item.rule));
     for(const item of inputs) {
       const observed={id:item.id,nativeRule:item.rule,nativeSelectedExtensions:item.extensions??[],nativeStatus:nativeDefaults.get(item.id).status,
         nativeLocations:nativeDefaults.get(item.id).findings?.map(f=>f.location)??[],profile:'defaults'};
       if(reference.key==='markdownlint')observed.additionalSyntaxNotInReferenceProfile=(item.extensions??[]).filter(name=>['math','alerts','callouts'].includes(name));
       try {
         if(reference.key==='gomarklint' && entry.entry==='external-link') {
           const fixture=await httpFixture(item);
           try {
             const probeInput=resolve(output,'http-native-case.json');
             await writeFile(probeInput,JSON.stringify([{...fixture.item,options:{}}])+'\n');
             const fresh=JSON.parse(execFileSync(resolve(options['--probe']),[probeInput],{maxBuffer:8<<20})).cases[0];
             observed.profile='paired-receipt-outcomes';observed.originalNativeStatus=observed.nativeStatus;observed.pairedNativeStatus=fresh.status;
             observed.adaptation='Independent receipt-outcome witness; original source is checked separately by the native corpus';
             observed.nativeLocations=fresh.findings?.map(f=>f.location)??[];
             observed.suppliedCase=fixture.item;
             observed.reference=await adapter.check({...fixture.item,entry:entry.entry});
           }finally{await fixture.close();}
           cases.push(observed);continue;
         }
         let result;
         if(item.documents && ['markdownlint','remark-lint','obsidian-linter'].includes(reference.key)) {
           result={kind:'document-results',documents:[]};
           for(const document of item.documents)result.documents.push({path:document.path,
             result:await adapter.check({...document,path:document.path,entry:entry.entry,options:{}})});
         }else result=await adapter.check({...item,source:item.source??(item.bytes?Buffer.from(item.bytes).toString('utf8'):undefined),entry:entry.entry,options:{}});
         observed.reference=result;
       } catch(error) { observed.error=error.message; }
       cases.push(observed);
       if(reference.key==='markdownlint' && item.reference===entry.entry && Object.keys(item.options??{}).length) {
         const configured={id:item.id,nativeRule:item.rule,nativeStatus:nativeOriginal.get(item.id).status,
           nativeLocations:nativeOriginal.get(item.id).findings?.map(f=>f.location)??[],profile:'configured',options:item.options};
         try {
           // A JavaScript reference necessarily reads JSON numbers as Number;
           // retain the exact native JSON separately and record its input here.
           const forwarded=JSON.parse(JSON.stringify({...item,entry:entry.entry}));
           configured.reference=await adapter.check(forwarded);
         }catch(error){configured.error=error.message;}
         cases.push(configured);
       }
     }
   }
   const row={entry:entry.entry,class:entry.class,rules:entry.rules,priorEquivalence:entry.equivalence,cases};
   rows.push(row);
   console.log(`${reference.key}/${entry.entry}: ${cases.length} observations, ${cases.filter(c=>c.error).length} incomplete/error`);
   await writeFile(resolve(output,reference.key+'-observations.json'),JSON.stringify({schemaVersion:1,reference,
     ledgerSHA256:hash(ledgerBytes),fixtureFiles:own.files,nativeSourceFiles:sourcesIdentity,nativeProbeSHA256:probeSHA256,harnessFiles:harness,runtime,catalogueSHA256:hash(catalogueBytes),
     status:'observations-only',accepted:false,rows},null,2)+'\n');
 }
 pinnedCheckout(source,reference.revision);
 if(adapter.close)await adapter.close();
}
