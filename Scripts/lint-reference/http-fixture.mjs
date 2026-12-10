import {Worker,isMainThread,parentPort,workerData} from 'node:worker_threads';
import {createServer} from 'node:http';

// Reference HTTP effects are confined to a temporary loopback server whose
// outcomes come from the same explicit receipts supplied to native analysis.
if(!isMainThread) {
  const server=createServer((request,response)=>{
    if(request.url==='/ok'){response.writeHead(200);response.end();return;}
    const item=workerData.receipts[Number(request.url.slice(1))];
    if(!item){response.writeHead(500);response.end();return;}
    if(item.outcome==='transport-error'){request.socket.destroy();return;}
    const status=item.status??(item.outcome==='reachable'?200:item.outcome==='client-error'?404:503);
    if(status>=300&&status<400)response.setHeader('Location','/ok');
    response.writeHead(status);response.end('Reference fixture');
  });
  server.listen(0,'127.0.0.1',()=>parentPort.postMessage({port:server.address().port}));
  server.on('error',error=>parentPort.postMessage({error:error.message}));
}

export async function httpFixture(item) {
  const documents=item.documents??[{path:item.key??'fixture.md',source:item.source}];
  const receipts=item.receipts??[];
  if(!receipts.length||receipts.some(r=>!['reachable','client-error','server-error','transport-error'].includes(r.outcome))) {
    throw Error('A reference HTTP check cannot replace missing/not-checked host receipts');
  }
  const worker=new Worker(new URL(import.meta.url),{workerData:{receipts}});
  let port;
  try{
    port=await new Promise((resolve,reject)=>{
      const timer=setTimeout(()=>reject(Error('Loopback fixture startup timeout')),5000);
      worker.once('error',error=>{clearTimeout(timer);reject(error)});
      worker.once('message',message=>{clearTimeout(timer);message.error?reject(Error(message.error)):resolve(message.port)});
    });
  }catch(error){await worker.terminate();throw error;}
  // This paired witness tests receipt outcomes, not the foreign parser's URL
  // decoding. Construct only known loopback links so encoded or unlisted URLs
  // in the original document can never initiate a remote reference request.
  const mappings=receipts.map((receipt,index)=>({from:receipt.destination,to:`http://127.0.0.1:${port}/${index}`}));
  const source=mappings.map((map,index)=>`[receipt ${index}](${map.to})`).join('\n')+'\n';
  const transformed={...item,options:{maxRetries:0,perHostIntervalMs:0,timeoutSeconds:1},
    receipts:receipts.map(receipt=>({...receipt,destination:mappings.find(map=>map.from===receipt.destination).to})),
    ...(item.documents?{documents:[{path:documents[0].path,source}]}:{source})};
  return {item:transformed,port,close:()=>worker.terminate()};
}
