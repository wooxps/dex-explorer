import {createInterface} from 'node:readline';
import {Broker} from './broker.mjs';
import {registerCoreTools} from './tool-runtime.mjs';

const broker=await new Broker().start();
const handlers=new Map();
const active=new Map();
const runtime={
 registerTool(name,{inputSchema},handler){
  if(handlers.has(name))throw Error('Duplicate Dex tool');
  handlers.set(name,{inputSchema,handler});
 },
 async close(){},
};
const finish=registerCoreTools(runtime,broker);
let loaded;
function loadCatalog(){
 return loaded??=import('./imported-tools.mjs').then(finish);
}

const input=createInterface({input:process.stdin,crlfDelay:Infinity,terminal:false});
const errorResult=text=>({content:[{type:'text',text}],isError:true});
let closing=false;

async function invoke([key,name,args]){
 const controller=new AbortController();
 active.set(key,controller);
 try{
  if(!handlers.has(name)||broker.sessions.size)await loadCatalog();
  const {inputSchema,handler}=handlers.get(name);
  const parsed=await inputSchema['~standard'].validate(args);
  if(parsed.issues?.length){
   const detail=parsed.issues.map(issue=>(issue.path?.length?issue.path.join('.')+': ':'')+issue.message).join(', ');
   return errorResult('Input validation error: Invalid arguments for tool '+name+': '+detail);
  }
  if(!controller.signal.aborted)return await handler(parsed.value,{mcpReq:{signal:controller.signal}});
 }catch{
  return errorResult('The local Dex tool could not complete this call.');
 }finally{
  active.delete(key);
 }
}

function reply(key,result){
 if(closing||result===undefined)return;
 const ready=process.stdout.write(key+'\t'+JSON.stringify(result)+'\n');
 if(broker.pairings.size)void loadCatalog();
 if(!ready)input.pause();
}

async function shutdown(){
 if(closing)return;
 closing=true;
 for(const controller of active.values())controller.abort();
 await broker.close();
 await loaded;
 await runtime.close();
}

input.on('line',line=>{
 const request=JSON.parse(line);
 if(typeof request==='number'){
  active.get(request)?.abort();
  return;
 }
 invoke(request).then(result=>reply(request[0],result));
});
process.stdout.on('drain',()=>{if(!closing)input.resume();});
process.stdout.once('error',()=>input.close());
input.once('close',()=>{void shutdown();});
process.once('SIGINT',()=>input.close());
process.once('SIGTERM',()=>input.close());
