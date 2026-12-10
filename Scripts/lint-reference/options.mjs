// Inspect public schemas, default data and API type documentation. A matching
// field name is only a crosswalk candidate, never proof of option parity.
const controls=new Set(['enabled','severity']);
const clean=value=>{
 if(Array.isArray(value))return value.map(clean);
 if(value&&typeof value==='object')return Object.fromEntries(Object.entries(value)
   .filter(([key])=>!['description','title','examples','$comment'].includes(key)).map(([key,v])=>[key,clean(v)]));
 return value;
};
function properties(schema){
 const result={...schema?.properties};
 for(const field of ['oneOf','anyOf','allOf'])for(const alternate of schema?.[field]??[])Object.assign(result,properties(alternate));
 return result;
}
function records(schema){
 return Object.entries(properties(schema)).filter(([name])=>!controls.has(name)).map(([name,value])=>({name,schema:clean(value)}));
}
function documentedSettings(text){
 const section=text.split(/^## Settings\s*$/m)[1]?.split(/^## /m)[0]??'';
 const result=[];
 for(const line of section.split('\n')){
   const match=/^\|\s*`([^`]+)`\s*\|\s*([^|]+)\|\s*([^|]+)\|/.exec(line);
   if(match)result.push({name:match[1],type:match[2].trim(),documentedDefault:match[3].trim().replaceAll('`','')});
 }
 return result;
}
function remarkTypes(documentation){
 const api=documentation.split(/^## API\s*$/m)[1]?.split(/^## Examples\s*$/m)[0]??'';
 const types=[];
 const regex=/^### `([A-Za-z][A-Za-z0-9_]*)`[\s\S]*?^###### Type\s*\n\n```ts\n([\s\S]*?)```/gm;
 for(const match of api.matchAll(regex))types.push({name:match[1],expression:match[2].trim()});
 const parameter=/^\* `options`[^\n]*/m.exec(api)?.[0];
 return {types,parameter};
}
export function referenceOptions(reference,entry,catalogue){
 if(reference==='markdownlint')return {fields:records(catalogue.properties[entry]),source:'pinned-configuration-schema'};
 if(reference==='rumdl')return {fields:records(catalogue.schema.$defs[entry.split(' ')[0]]),source:'executed-schema-command'};
 if(reference==='mado')return {fields:records(catalogue.schema.properties.lint.properties[entry.toLowerCase()]),source:'pinned-configuration-schema'};
 if(reference==='obsidian-linter'){
   const rule=catalogue.rules.find(rule=>rule.entry===entry);
   return {fields:Object.entries(rule?.options??{}).filter(([name])=>!controls.has(name)).map(([name,value])=>({name,default:value})),source:'executed-default-options'};
 }
 if(reference==='mdsmith'){
   const id=entry.split('-')[0],rule=catalogue.rules.find(rule=>rule.id===id);
   return {fields:documentedSettings(rule?.documentation??''),source:'executed-rule-help'};
 }
 if(reference==='gomarklint'){
   const escape=value=>value.replace(/[.*+?^${}()|[\]\\]/g,'\\$&');
   const row=new RegExp('^\\|\\s*`'+escape(entry)+'`[^\\n]*$','m').exec(catalogue.rules)?.[0]??'';
   const fields=[...row.matchAll(/`([a-zA-Z][a-zA-Z0-9_-]*)`\s*\(/g)].map(match=>({name:match[1]}));
   return {fields,source:'pinned-rule-option-documentation'};
 }
 if(reference==='remark-lint'){
   const pkg=catalogue.packages.find(pkg=>pkg.name===entry);
   const api=remarkTypes(pkg?.documentation??'');
   return {fields:api.parameter?[{name:'$options',...api}]:[],source:'pinned-api-type-documentation'};
 }
 throw Error('Unknown reference option source');
}
export function crosswalk(foreign,native){
 const normalized=name=>name.replaceAll('-','_');
 const names=new Set(native.map(option=>normalized(option.name)));
 return foreign.fields.map(field=>({...field,relation:names.has(normalized(field.name))?'name-match-needs-profile-test':'foreign-profile-not-imported',
   nativeCandidates:native.filter(option=>normalized(option.name)===normalized(field.name)).map(option=>option.name)}));
}
