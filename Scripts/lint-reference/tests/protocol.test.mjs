import test from 'node:test';
import assert from 'node:assert/strict';
import {parseLossless,verifyNative} from '../corpus.mjs';
import {ReferenceWorker} from '../isolated.mjs';

test('native Int64 boundary values survive a JSON round trip',()=>{
 const input='{"a":9223372036854775807,"b":-9223372036854775808,"small":12,"string":"9223372036854775807"}';
 assert.equal(JSON.stringify(parseLossless(input)),input);
 assert.equal(parseLossless(input).small,12);
 assert.equal(parseLossless(input).string,'9223372036854775807');
});
test('native completion and original finding expectations are independent checks',()=>{
 const cases=[{id:'one',lines:[3]},{id:'missing',lines:[],completeness:'incomplete-context'}];
 const good={cases:[{id:'one',status:'complete',findings:[{location:{kind:'source',line:3}}]},
   {id:'missing',status:'incomplete-context',findings:[]}]};
 assert.deepEqual(verifyNative(cases,good),[]);
 assert.equal(verifyNative(cases,{cases:[{...good.cases[0],status:'incomplete-context'},good.cases[1]]})[0].kind,'completeness');
 assert.equal(verifyNative(cases,{cases:[{...good.cases[0],findings:[]},good.cases[1]]})[0].kind,'findings');
 assert.throws(()=>verifyNative(cases,{cases:[good.cases[0],good.cases[0]]}),/Missing\/duplicate/);
});
test('a hung reference is terminated and the next request starts a fresh worker',async()=>{
 const worker=new ReferenceWorker('test','','',100,new URL('./fixtures/worker.mjs',import.meta.url));
 try {
  await assert.rejects(worker.call('hang'),/Reference case timeout/);
  assert.deepEqual(await worker.call('catalogue'),{ok:true});
 }finally{await worker.close();}
});

test('a present resource does not truncate a supplied document',async()=>{
 const {materialize}=await import('../adapters.mjs');
 const {mkdtemp,readFile,rm}=await import('node:fs/promises');
 const root=await mkdtemp('/private/tmp/gmsetzer-wp24-materialize-test-');
 try{
  const {directory}=await materialize({documents:[{path:'a.md',source:'[map]()\n'}],resources:[{path:'a.md',status:'present'}]},root);
  assert.equal(await readFile(directory+'/a.md','utf8'),'[map]()\n');
 }finally{await rm(root,{recursive:true});}
});
test('a missing native expectation fails the adapter gate',()=>{
 assert.throws(()=>verifyNative([{id:'x'}],{cases:[{id:'x',status:'complete',findings:[]}]}),/no expected findings/);
});
test('tracked reference changes invalidate the same HEAD pin',async()=>{
 const {pinnedCheckout}=await import('../provenance.mjs');
 const {mkdtemp,writeFile,rm}=await import('node:fs/promises');
 const {execFileSync}=await import('node:child_process');
 const directory=await mkdtemp('/private/tmp/gmsetzer-wp24-pin-test-');
 const git=(...args)=>execFileSync('git',['-c','core.hooksPath=/dev/null','-c','core.fsmonitor=false','-C',directory,...args],{encoding:'utf8'}).trim();
 try{
  git('init','--quiet');await writeFile(directory+'/source.txt','original\n');git('add','source.txt');
  git('-c','user.name=Reference Test','-c','user.email=test@example.invalid','-c','commit.gpgsign=false','commit','--quiet','-m','test reference identity');
  const pin=git('rev-parse','HEAD');assert.equal(pinnedCheckout(directory,pin),pin);
  await writeFile(directory+'/source.txt','changed\n');assert.throws(()=>pinnedCheckout(directory,pin),/Tracked reference source differs/);
 }finally{await rm(directory,{recursive:true});}
});

test('reference positions restore BOMs and expand surrogate endpoints',async()=>{
 const {markdownlintPosition}=await import('../positions.mjs');
 assert.deepEqual(markdownlintPosition('\uFEFF> 😀#\n',{line:1,column:4,length:2}),{line:1,column:4,length:3});
 assert.deepEqual(markdownlintPosition('😀',{line:1,column:2,length:1}),{line:1,column:1,length:2});
 assert.deepEqual(markdownlintPosition('Harbor\r\n😀',{line:2,column:1,length:1}),{line:2,column:1,length:2});
});
test('an external rule cannot reorder the retained input options',async()=>{
 const {nodeAdapter}=await import('../adapters.mjs');
 const {mkdtemp,mkdir,writeFile,rm}=await import('node:fs/promises');
 const root=await mkdtemp('/private/tmp/gmsetzer-wp24-input-ownership-test-');
 try{
  await mkdir(root+'/lib');await mkdir(root+'/schema');
  await writeFile(root+'/package.json','{"type":"module"}');
  await writeFile(root+'/schema/markdownlint-config-schema.json','{}');
  await writeFile(root+'/lib/exports-sync.mjs','export function lint({config}){config.MD044.names.sort();return {fixture:[]};}');
  const adapter=await nodeAdapter('markdownlint',root,root),options={names:['Harbor','Bay']};
  adapter.check({entry:'MD044',source:'Harbor',options});
  assert.deepEqual(options,{names:['Harbor','Bay']});
 }finally{await rm(root,{recursive:true});}
});
