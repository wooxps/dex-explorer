import test from 'node:test';
import assert from 'node:assert/strict';
import {once} from 'node:events';
import {spawn} from 'node:child_process';
import {createInterface} from 'node:readline';
import {node,rust} from '../scripts/hosts.mjs';
import {Client} from '@modelcontextprotocol/client';
import {StdioClientTransport} from '@modelcontextprotocol/client/stdio';
import {WebSocket} from 'ws';

async function connect(t,host){
 const client=new Client({name:'dex-parity',version:'1.0'});
 t.after(()=>client.close());
 await client.connect(new StdioClientTransport({...host,stderr:'pipe'}));
 return client;
}

test('Rust and Node advertise identical MCP metadata, tool schemas, defaults and annotations',async t=>{
 const [reference,native]=await Promise.all([connect(t,node),connect(t,rust)]);
 assert.deepEqual(native.getServerVersion(),reference.getServerVersion());
 assert.deepEqual(native.getServerCapabilities(),reference.getServerCapabilities());
 assert.equal(native.getInstructions(),reference.getInstructions());
 const tools=await reference.listTools();
 assert.deepEqual(await native.listTools(),tools);
 for(const [name,args] of [
  ['dex_list_sessions',{}],
  ['dex_get_instance',{}],
  ['dex_list_tools',{limit:101}],
  ['dex_list_tools',{category:'Context'}],
  ['dex_suggest_tools',{search:'get the properties of my selection'}],
  ['dex_tool_schema',{name:'dex_session_checkpoint'}],
  ['dex_get_selection',{}],
  ['dex_get_active_client',{}],
 ]){
  const request={name,arguments:args};
  assert.deepEqual(await native.callTool(request),await reference.callTool(request),name);
 }
 await assert.rejects(native.callTool({name:'dex_missing_tool',arguments:{}}),{code:-32602});
 const results=await Promise.all(Array.from({length:12},(_,i)=>native.callTool({name:'dex_list_tools',arguments:{offset:i,limit:1}})));
 assert.deepEqual(results.map(result=>result.structuredContent.tools[0].name),tools.tools.map(tool=>tool.name).sort((a,b)=>a.localeCompare(b)).slice(0,12));
});

function connection(t){
 const child=spawn(rust.command,rust.args,{windowsHide:true,stdio:['pipe','pipe','pipe']});
 const exit=once(child,'exit');
 const lines=createInterface({input:child.stdout,crlfDelay:Infinity})[Symbol.asyncIterator]();
 t.after(async()=>{
  child.stdin.end();
  const timeout=setTimeout(()=>child.kill(),5000);
  try{assert.equal((await exit)[0],0);}finally{clearTimeout(timeout);}
 });
 const write=line=>child.stdin.write(line+'\n');
 const send=(id,method,params)=>write(JSON.stringify({jsonrpc:'2.0',id,method,params}));
 const read=async()=>{
  const {done,value}=await lines.next();
  assert.equal(done,false);
  return JSON.parse(value);
 };
 const initialize=async protocolVersion=>{
  send('init','initialize',{protocolVersion,capabilities:{},clientInfo:{name:'dex-test',version:'1'}});
  const response=await read();
  assert.equal(response.id,'init');
  send(undefined,'notifications/initialized');
  return response.result;
 };
 return {write,send,read,initialize};
}

test('native stdio negotiates versions and recovers from malformed frames', {timeout:20000},async t=>{
 const {write,send,read,initialize}=connection(t);
 send(0,'tools/list');
 assert.equal((await read()).error.code,-32002);
 write('{');
 assert.equal((await read()).error.code,-32700);
 assert.equal((await initialize('2025-03-26')).protocolVersion,'2025-03-26');
 send('a','tools/call',{name:'dex_list_sessions',arguments:null});
 assert.equal((await read()).error.code,-32602);
 send(2,'unknown');
 assert.equal((await read()).error.code,-32601);
 send(undefined,'notifications/unknown');
 send('δ "1"\n','ping');
 assert.deepEqual(await read(),{jsonrpc:'2.0',id:'δ "1"\n',result:{}});
});

test('cancellation retires only the matching request and never replays a claimed call', {timeout:30000},async t=>{
 const {send,read,initialize}=connection(t);
 const {protocolVersion}=await initialize('unknown-version');
 assert.equal(protocolVersion,'2025-11-25');
 send(1,'tools/call',{name:'dex_create_pairing'});
 const {pairingCode}=(await read()).result.structuredContent;
 const [port,code]=pairingCode.split('.');
 const url='http://127.0.0.1:'+port;
 const post=async(path,secret,body)=>{
  const response=await fetch(url+path,{method:'POST',headers:{Authorization:'Bearer '+secret,'Content-Type':'application/json'},body:JSON.stringify(body)});
  assert.ok(response.ok);
  return response.json();
 };
 const session=await post('/bridge/sessions',code,{grants:{inspect:true,edit:false,execute:false},info:{}});
 const {ticket}=await post('/bridge/ticket',session.agentToken,{});
 const socket=new WebSocket(url.replace('http:','ws:')+'/bridge/ws?ticket='+ticket);
 t.after(()=>socket.terminate());
 await once(socket,'open');
 const messages=[];
 socket.on('message',data=>messages.push(JSON.parse(data)));
 socket.send(JSON.stringify({type:'hello',version:1,sessionId:session.sessionId,token:session.agentToken,capabilities:['dex_get_selection']}));
 assert.equal(JSON.parse((await once(socket,'message'))[0]).type,'ready');
 const scope={sessionId:session.sessionId};
 send('2','tools/call',{name:'dex_get_selection',arguments:scope});
 const command=JSON.parse((await once(socket,'message'))[0]);
 assert.equal(command.name,'dex_get_selection');
 send('2','ping');
 assert.equal((await read()).error.code,-32600);
 send(2,'ping');
 assert.equal((await read()).id,2);
 send(undefined,'notifications/cancelled',{requestId:'2'});
 send(3,'tools/call',{name:'dex_get_command',arguments:{...scope,commandId:command.id}});
 const status=await read();
 assert.equal(status.id,3);
 assert.equal(status.result.structuredContent.state,'outcome_unknown');
 socket.send(JSON.stringify({type:'result',id:command.id,ok:true,result:{late:true}}));
 send(4,'ping');
 assert.equal((await read()).id,4);
 assert.equal(messages.filter(item=>item.type==='command').length,1);
});
