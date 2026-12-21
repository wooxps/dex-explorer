import test from 'node:test';
import assert from 'node:assert/strict';
import {randomUUID} from 'node:crypto';
import {mkdtemp,readFile,readdir,rm} from 'node:fs/promises';
import {join} from 'node:path';
import {tmpdir} from 'node:os';
import {Client,InMemoryTransport} from '@modelcontextprotocol/client';
import {Broker} from '../src/broker.mjs';
import {createMcpServer} from '../src/server.mjs';
import {createResponseViews,preview} from '../src/response-views.mjs';

async function fixture(t,checkpointDir){
 if(!checkpointDir){
  checkpointDir=await mkdtemp(join(tmpdir(),'dex-context-'));
  t.after(()=>rm(checkpointDir,{force:true,recursive:true}));
 }
 const broker=await new Broker().start({port:0});
 const server=createMcpServer(broker,{checkpointDir});
 const client=new Client({name:'dex-context-tests',version:'1.0'});
 const [left,right]=InMemoryTransport.createLinkedPair();
 await server.connect(left);
 await client.connect(right);
 t.after(async()=>{await client.close();await server.close();await broker.close();});
 const commands=[],events=[];
 const session={id:randomUUID(),connectionId:randomUUID(),info:{userId:123,placeId:456,jobId:'job'},
  grants:{inspect:true,edit:false,execute:false},commands:new Map(),retained:[],queue:[],toolControls:true,
  expiresAt:Date.now()+60000,socket:{close(){}},capabilities:{commands:['dex_get_selection','dex_get_instance','dex_get_logs']}};
 broker.sessions.set(session.id,session);
 broker.send=(_,message)=>{
  if(message.type!=='command'){events.push(message);return;}
  commands.push(message);
  broker.finish(session,session.commands.get(message.id),session.error?'failed':'completed',session.reply,session.error);
 };
 const call=async(name,args={})=>{
  const out=await client.callTool({name,arguments:{sessionId:session.id,...args}});
  if(!out.structuredContent)throw Error(out.content[0].text);
  return out.structuredContent;
 };
 return {broker,client,session,commands,events,call};
}

test('new connections use normal previews above 8 KiB without a mode call',async t=>{
 const {session,commands,call}=await fixture(t);
 assert.equal((await call('dex_resume_session')).detail,'normal');
 session.reply='x'.repeat(8190);
 const exact=await call('dex_get_selection');
 assert.equal(exact.result,session.reply);
 assert.equal(exact.truncated,undefined);
 session.reply+='x';
 const large=await call('dex_get_selection');
 assert.equal(large.truncated,true);
 assert.equal(large.originalBytes,8193);
 assert.equal((await call('dex_read_result',{resultId:large.resultId,detail:'full'})).result,session.reply);
 assert.equal(commands.length,2);
});

test('normal and compact previews keep counts, support exact page reads and do not repeat commands',async t=>{
 const {session,commands,call}=await fixture(t);
 const rows=Array.from({length:160},(_,i)=>({id:i,name:'Folder'+i,visible:false,description:'a'.repeat(120)}));
 session.reply={rows,count:160,nextCursor:'next-page'};
 await call('dex_set_response_mode',{detail:'full'});
 const full=await call('dex_get_selection');
 assert.deepEqual(full.result,session.reply);
 assert.equal(full.resultId,undefined);
 for(const [detail,budget] of [['normal',8192],['compact',2048]]){
  await call('dex_set_response_mode',{detail});
  const compact=await call('dex_get_selection');
  assert.equal(compact.commandId,compact.resultId);
  assert.equal(compact.truncated,true);
  assert.equal(compact.result.count,160);
  assert.equal(compact.result.nextCursor,'next-page');
  assert.ok(compact.omitted.some(item=>item.path==='/rows'&&item.items>0));
  assert.ok(Buffer.byteLength(JSON.stringify(compact.result))<=budget);
  const {resultId}=compact;
  const projected=await call('dex_read_result',{resultId,path:'/rows',offset:154,limit:3,fields:['id','visible']});
  assert.deepEqual(projected.result,[154,155,156].map(id=>({id,visible:false})));
  assert.equal(projected.excludedFields,2);
  assert.deepEqual(projected.excludedKeys,['name','description']);
  assert.equal(projected.page.nextOffset,157);
  assert.equal(projected.page.total,160);
  assert.equal(projected.page.omittedBefore,154);
  assert.equal(projected.page.omittedAfter,3);
  const end=await call('dex_read_result',{resultId,path:'/rows',offset:157});
  assert.equal(end.page.nextOffset,null);
  assert.deepEqual(end.result,rows.slice(157));
  assert.deepEqual((await call('dex_read_result',{resultId,detail:'full'})).result,session.reply);
  assert.equal((await call('dex_read_result',{resultId,path:'/__proto__'})).error.code,'invalid_path');
 }
 assert.equal(commands.length,3);
 assert.deepEqual(commands[0].args,{});
 const {activity}=await call('dex_resume_session');
 assert.equal(activity.calls,3);
 assert.equal(activity.recent.length,1);
 assert.equal(activity.recent[0].calls,3);
 assert.equal(activity.recent[0].summary.count,160);
 assert.equal(activity.recent[0].summary.rowsCount,160);
 assert.equal(activity.recent[0].first,1);
 const agent=await call('dex_agent_context',{includeCapabilities:false,includeGameInfo:false,includeExecutorInfo:false,includeMemory:false});
 assert.equal(agent.result.observations.history[0].calls,3);
 assert.equal((await call('dex_resume_session')).activity.calls,3);
 const log=await call('dex_session_show');
 assert.equal(log.result.records[0].result.truncated,true);
 assert.equal(log.result.records[0].resultId,full.commandId);
 assert.ok(log.result.records[0].result.originalBytes>8192);
});

test('deltas distinguish empty, missing, false and zero and reject unrelated requests',async t=>{
 const {call,session,commands}=await fixture(t);
 const get=async(instanceId,reply)=>{
  session.reply=reply;
  return (await call('dex_get_instance',{instanceId})).commandId;
 };
 const since=await get('A',{enabled:true,removed:1,tags:['same'],path:'a'});
 const resultId=await get('A',{enabled:false,added:0,tags:['same'],path:'a','a/b~c':'a😀b'});
 const diff=await call('dex_read_result',{since,resultId,fields:['enabled','removed','added','tags']});
 assert.deepEqual(diff.result,[{op:'replace',path:'/enabled',value:false},{op:'remove',path:'/removed'},{op:'add',path:'/added',value:0}]);
 assert.deepEqual((await call('dex_read_result',{since:resultId,resultId})).result,[]);
 assert.equal((await call('dex_read_result',{resultId,path:'/a~1b~0c',offset:1,limit:1})).result,'😀');
 const other=await get('B',{});
 assert.equal((await call('dex_read_result',{since,resultId:other})).error.code,'incompatible_results');
 assert.equal(commands.length,3);
});

test('session ownership, grants, policy, expiration and reconnects gate result reads',async t=>{
 const {broker,session,call}=await fixture(t);
 session.reply={count:1};
 await call('dex_set_response_mode',{detail:'compact'});
 const {resultId}=await call('dex_get_selection');
 const other={...session,id:randomUUID(),connectionId:randomUUID(),commands:new Map()};
 broker.sessions.set(other.id,other);
 assert.equal((await call('dex_read_result',{sessionId:other.id,resultId})).error.code,'result_unavailable');
 broker.setToolPolicy(session,['dex_get_selection']);
 assert.equal((await call('dex_read_result',{resultId})).error.code,'command_disabled');
 assert.equal((await call('dex_resume_session')).activity.recent.length,0);
 broker.setToolPolicy(session,[],true);
 assert.equal((await call('dex_read_result',{resultId})).error.code,'bridge_paused');
 broker.setToolPolicy(session,[]);
 session.commands.get(resultId).resultExpired=true;
 assert.equal((await call('dex_read_result',{resultId})).error.code,'result_unavailable');
 const next=await call('dex_get_selection');
 session.connectionId=randomUUID();
 assert.equal((await call('dex_read_result',{resultId:next.resultId})).error.code,'result_unavailable');
 const resumed=await call('dex_resume_session');
 assert.equal(resumed.detail,'normal');
 assert.equal(resumed.activity.calls,0);
 const views=createResponseViews(broker);
 const input={sessionId:session.id,detail:'normal'};
 views.setMode(input);
 session.grants.execute=true;
 const tool={name:'fixture_read',requiresClient:true,grant:'execute',mutatesState:false};
 const snapshot=views.format(tool,{}, {result:{items:[1,2]}},session,session.connectionId);
 assert.deepEqual(views.read({...input,resultId:snapshot.resultId}).result,{items:[1,2]});
 session.grants.execute=false;
 assert.throws(()=>views.read({...input,resultId:snapshot.resultId}),{code:'permission_denied'});
});

test('live summaries outlast the trace window and keep failures separate from successes',async t=>{
 const {call,session}=await fixture(t);
 session.reply={count:2,password:'hidden'};
 for(let i=0;i<68;i++)await call('dex_get_selection');
 session.error={code:'missing',message:'Missing instance'};
 const failure=await call('dex_get_selection');
 assert.equal(failure.state,'failed');
 const {activity}=await call('dex_resume_session');
 assert.equal(activity.calls,69);
 assert.equal(activity.failures,1);
 assert.equal(activity.recent[0].calls,68);
 assert.equal(activity.recent[1].error.code,'missing');
 assert.doesNotMatch(JSON.stringify(activity),/hidden/);
 assert.equal((await call('dex_session_show',{limit:64})).result.records.length,64);
});

test('explicit notes survive a new server for the same user and place without retaining raw results',async t=>{
 const dir=await mkdtemp(join(tmpdir(),'dex-context-'));
 t.after(()=>rm(dir,{force:true,recursive:true}));
 const first=await fixture(t,dir);
 first.session.reply={rows:['private tree contents']};
 const {commandId}=await first.call('dex_get_selection');
 assert.deepEqual(await readdir(dir),[]);
 const data={operation:'save',objective:'Review labels',verified:['Three are visible'],assumptions:['Maybe localized'],
  completed:['Read the UI'],remaining:['Check spacing','token=secret-token']};
 assert.equal((await first.call('dex_session_checkpoint',data)).saved,true);
 const invalid=await first.client.callTool({name:'dex_session_checkpoint',arguments:{sessionId:first.session.id,operation:'save'}});
 assert.equal(invalid.isError,true);
 assert.equal((await first.call('dex_resume_session')).checkpoint.needsRevalidation,false);
 const files=await readdir(dir);
 assert.equal(files.length,1);
 const raw=await readFile(join(dir,files[0]),'utf8');
 assert.ok(!raw.includes(commandId));
 assert.doesNotMatch(raw,/private tree contents|secret-token/);
 assert.doesNotMatch(JSON.stringify(first.events),/Review labels|secret-token/);
 const second=await fixture(t,dir);
 const restored=await second.call('dex_resume_session');
 assert.equal(restored.checkpoint.needsRevalidation,true);
 assert.equal(restored.checkpoint.objective,data.objective);
 assert.deepEqual(restored.checkpoint.assumptions,data.assumptions);
 assert.deepEqual(restored.checkpoint.verified,data.verified);
 assert.equal(restored.activity.calls,0);
 second.session.info.userId=555;
 assert.equal((await second.call('dex_resume_session')).checkpoint,null);
 second.session.info.userId=123;
 second.session.info.placeId=9;
 assert.equal((await second.call('dex_resume_session')).checkpoint,null);
 second.session.info.placeId=456;
 assert.equal((await second.call('dex_session_checkpoint',{operation:'clear'})).cleared,true);
 assert.deepEqual(await readdir(dir),[]);
});

test('previews stay bounded for long text, nested objects and unusually long keys',()=>{
 for(const data of ['😀'.repeat(5000),{rows:Array(800).fill({a:'x'.repeat(300),b:'y'.repeat(600)})},{['k'.repeat(5000)]:1}]){
  const v=preview(data,'compact');
  assert.equal(v.truncated,true);
  assert.ok(Buffer.byteLength(JSON.stringify(v))<=2048);
 }
});
