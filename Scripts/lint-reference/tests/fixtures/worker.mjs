import {parentPort} from 'node:worker_threads';
parentPort.postMessage({type:'ready'});
parentPort.on('message',message=>{
 if(message.method==='hang')while(true){}
 else parentPort.postMessage({id:message.id,value:{ok:true}});
});
