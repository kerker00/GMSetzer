import {parentPort,workerData} from 'node:worker_threads';
import {nodeAdapter} from './adapters.mjs';
try {
  const adapter=await nodeAdapter(workerData.name,workerData.root,workerData.scratch);
  parentPort.postMessage({type:'ready'});
  parentPort.on('message',async message=>{
    try {
      const value=message.method==='catalogue'?await adapter.catalogue():await adapter.check(message.item);
      parentPort.postMessage({id:message.id,value});
    } catch(error) {parentPort.postMessage({id:message.id,error:error.message});}
  });
} catch(error){parentPort.postMessage({type:'startup-error',error:error.message});}
