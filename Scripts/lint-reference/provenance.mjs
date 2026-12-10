import {execFileSync} from 'node:child_process';
import {readFile,readdir} from 'node:fs/promises';
import {resolve} from 'node:path';
import {hash} from './corpus.mjs';
export function pinnedCheckout(root,revision){
 if(!/^[a-f0-9]{40}$/.test(revision))throw Error('Invalid frozen revision');
 const actual=execFileSync('git',['-C',root,'rev-parse','HEAD'],{encoding:'utf8'}).trim();
 if(actual!==revision)throw Error('Checkout does not match the frozen revision');
 try{execFileSync('git',['-C',root,'diff','--quiet',revision,'--'],{stdio:'pipe'});}
 catch{throw Error('Tracked reference source differs from the frozen revision');}
 return actual;
}
export async function sourceIdentity(root){
 const files={'Package.swift':hash(await readFile(resolve(root,'Package.swift')))};
 async function collect(directory){
  for(const entry of (await readdir(resolve(root,directory),{withFileTypes:true})).sort((a,b)=>a.name<b.name?-1:a.name>b.name?1:0)){
   const path=directory+'/'+entry.name;
   if(entry.isDirectory())await collect(path);
   else if(entry.name.endsWith('.swift'))files[path]=hash(await readFile(resolve(root,path)));
  }
 }
 await collect('Sources');return files;
}
export async function runtimeIdentity(reference,root,binary){
 const files={};
 for(const name of ['package.json','package-lock.json','node_modules/.package-lock.json','go.mod','go.sum','Cargo.toml','Cargo.lock','rust-toolchain.toml']){
  try{files[name]=hash(await readFile(resolve(root,name)));}catch(error){if(error.code!=='ENOENT')throw error;}
 }
 return {reference,files,...(binary?{executableSHA256:hash(await readFile(binary))}:{node:process.version})};
}

export async function harnessIdentity(root){
 const files={'Tools/LintReference/Package.swift':hash(await readFile(resolve(root,'Tools/LintReference/Package.swift')))};
 async function collect(directory){
  for(const entry of (await readdir(resolve(root,directory),{withFileTypes:true})).sort((a,b)=>a.name<b.name?-1:a.name>b.name?1:0)){
   const path=directory+'/'+entry.name;
   if(entry.isDirectory())await collect(path);
   else if(/\.(swift|mjs)$/.test(entry.name))files[path]=hash(await readFile(resolve(root,path)));
  }
 }
 await collect('Tools/LintReference/Sources');
 for(const name of ['adapters.mjs','corpus.mjs','http-fixture.mjs','isolated.mjs','provenance.mjs','worker.mjs'])files['Scripts/lint-reference/'+name]=hash(await readFile(resolve(root,'Scripts/lint-reference',name)));
 files['Scripts/lint_reference_compare.mjs']=hash(await readFile(resolve(root,'Scripts/lint_reference_compare.mjs')));
 return files;
}
