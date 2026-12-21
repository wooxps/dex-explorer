import assert from 'node:assert/strict';
import {once} from 'node:events';
import {node,rust} from './hosts.mjs';
import {Client} from '@modelcontextprotocol/client';
import {StdioClientTransport} from '@modelcontextprotocol/client/stdio';
import {WebSocket} from 'ws';

const entries={node,rust};
const runs=Number(process.env.DEX_BENCH_RUNS||7);
const modes=process.argv[2]?[process.argv[2]]:Object.keys(entries);
const samples=new Map(modes.map(mode=>[mode,{}]));
function record(mode,key,ms){
 (samples.get(mode)[key]??=[]).push(ms);
}

async function peerFor(call){
 const {pairingCode}=await call('dex_create_pairing');
 const [port,code]=pairingCode.split('.');
 const url='http://127.0.0.1:'+port;
 const post=async(endpoint,secret,data)=>{
  const response=await fetch(url+endpoint,{method:'POST',headers:{Authorization:'Bearer '+secret,'Content-Type':'application/json'},body:JSON.stringify(data)});
  assert.ok(response.ok);
  return response.json();
 };
 const session=await post('/bridge/sessions',code,{grants:{inspect:true,edit:false,execute:false},info:{placeId:1}});
 const {ticket}=await post('/bridge/ticket',session.agentToken,{});
 const socket=new WebSocket(url.replace('http:','ws:')+'/bridge/ws?ticket='+ticket);
 await once(socket,'open');
 const ready=once(socket,'message');
 const result={instances:Array.from({length:12},(_,i)=>({id:String(i),name:'Folder'+i,className:'Folder'}))};
 socket.on('message',data=>{
  const message=JSON.parse(data);
  if(message.type==='ping')socket.send(JSON.stringify({type:'pong'}));
  if(message.type==='command'){
   assert.equal(message.name,'dex_get_selection');
   socket.send(JSON.stringify({type:'result',id:message.id,ok:true,result}));
  }
 });
 socket.send(JSON.stringify({type:'hello',version:1,token:session.agentToken,sessionId:session.sessionId,capabilities:['dex_get_selection']}));
 assert.equal(JSON.parse((await ready)[0]).type,'ready');
 return {socket,sessionId:session.sessionId};
}

async function measure(mode){
 const client=new Client({name:'dex-benchmark',version:'1.0'});
 const transport=new StdioClientTransport({...entries[mode],stderr:'pipe'});
 const call=async(name,args={})=>{
  const response=await client.callTool({name,arguments:args});
  assert.ok(!response.isError,name);
  return response.structuredContent;
 };
 const repeat=async(key,count,fn)=>{
  for(let i=0;i<3;i++)await fn();
  const start=performance.now();
  for(let i=0;i<count;i++)await fn();
  record(mode,key,(performance.now()-start)/count);
 };
 let peer;
 try{
  const start=performance.now();
  await client.connect(transport);
  record(mode,'initialize',performance.now()-start);
  const catalog=await client.listTools();
  assert.equal(catalog.tools.length,365);
  record(mode,'through catalog',performance.now()-start);
  assert.equal((await call('dex_list_sessions')).sessions.length,0);
  record(mode,'through first call',performance.now()-start);
  await repeat('tools/list',8,()=>client.listTools());
  await repeat('ping',80,()=>client.ping());
  await repeat('sessions',80,()=>call('dex_list_sessions'));
  await repeat('suggestions',60,()=>call('dex_suggest_tools',{search:'show properties of the selected object'}));
  peer=await peerFor(call);
  await repeat('mock selection',60,async()=>{
   const response=await call('dex_get_selection',{sessionId:peer.sessionId});
   assert.equal(response.result.instances.length,12);
  });
 }finally{peer?.socket.terminate();await client.close();}
}

for(let i=0;i<runs;i++){
 for(const mode of i%2?[...modes].reverse():modes)await measure(mode);
}
const median=items=>items.toSorted((a,b)=>a-b)[Math.floor(items.length/2)];
console.log('Milliseconds, median of '+runs+' runs. Startup times are cumulative. Warm times are per call.');
console.table(Object.fromEntries(Object.keys(samples.get(modes[0])).map(key=>[key,Object.fromEntries(
 modes.map(mode=>[mode,Number(median(samples.get(mode)[key]).toFixed(3))]),
)])));
