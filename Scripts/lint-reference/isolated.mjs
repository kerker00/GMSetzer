import {Worker} from 'node:worker_threads';

// A synchronous regex/parser bug in a black-box reference must not hang the
// entire campaign. Termination and restart are explicit, never clean findings.
export class ReferenceWorker {
  constructor(name,root,scratch,timeout=10_000,script=new URL('./worker.mjs',import.meta.url)){
    this.data={name,root,scratch};this.timeout=timeout;this.serial=0;this.script=script;
  }
  async start(){
    if(this.worker)return;
    const worker=new Worker(this.script,{workerData:this.data});
    this.worker=worker;
    try {
      await new Promise((resolve,reject)=>{
        const timer=setTimeout(()=>reject(Error('Reference startup timeout')),30_000);
        const done=(error)=>{clearTimeout(timer);worker.off('message',message);worker.off('error',failure);error?reject(error):resolve();};
        const message=value=>{if(value.type==='ready')done();else if(value.type==='startup-error')done(Error(value.error));};
        const failure=error=>done(error);
        worker.on('message',message);worker.once('error',failure);
      });
    }catch(error){await this.close();throw error;}
  }
  async call(method,item){
    await this.start();
    const worker=this.worker,id=++this.serial;
    try {
      return await new Promise((resolve,reject)=>{
        const timer=setTimeout(()=>done(Error('Reference case timeout after '+this.timeout+' ms')),this.timeout);
        const done=(error,value)=>{clearTimeout(timer);worker.off('message',message);worker.off('error',failure);worker.off('exit',exit);error?reject(error):resolve(value);};
        const message=result=>{if(result.id===id)done(result.error?Error(result.error):null,result.value);};
        const failure=error=>done(error);
        const exit=code=>done(Error('Reference worker exited: '+code));
        worker.on('message',message);worker.once('error',failure);worker.once('exit',exit);
        worker.postMessage({id,method,item});
      });
    }catch(error){await this.close();throw error;}
  }
  catalogue(){return this.call('catalogue');}
  check(item){return this.call('check',item);}
  async close(){const worker=this.worker;this.worker=undefined;if(worker)await worker.terminate();}
}
