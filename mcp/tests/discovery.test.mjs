import test from 'node:test';
import assert from 'node:assert/strict';
import {randomUUID} from 'node:crypto';
import {Client,InMemoryTransport} from '@modelcontextprotocol/client';
import {Broker} from '../src/broker.mjs';
import {createMcpServer} from '../src/server.mjs';

async function setup(t){
 const broker=new Broker();
 const server=createMcpServer(broker);
 const client=new Client({name:'discovery-tests',version:'1.0'});
 const [left,right]=InMemoryTransport.createLinkedPair();
 await server.connect(left);
 await client.connect(right);
 t.after(async()=>{await client.close();await server.close();await broker.close();});
 const call=async(name,args={})=>{
  const reply=await client.callTool({name,arguments:args});
  assert.ok(reply.structuredContent,reply.content[0].text);
  return reply.structuredContent;
 };
 const suggest=async(search,options={})=>(await call('dex_suggest_tools',{search,...options})).tools;
 return {broker,client,call,suggest};
}

test('plain language ranks common Dex tasks ahead of incidental matches',async t=>{
 const {suggest}=await setup(t);
 const examples=[
  ['what do I have selected?','get_selection'],
  ['show me the Explorer selection','get_selection'],
  ['show properties of the selected object','get_properties'],
  ['read the tags on my selection','get_tags'],
  ['show the children of this object','get_tree'],
  ['search the Explorer by name','find_instances'],
  ['compare two instances','compare_instances'],
  ['show recent warnings and errors','get_logs'],
  ['why is this button invisible?','get_ui_diagnostics'],
  ['take a screenshot','capture_screenshot'],
  ['which clients are connected?','list_sessions'],
  ['is my command finished?','get_command'],
  ['what changed since my last read?','read_result'],
  ['save my progress','session_checkpoint'],
  ['pick up where I left off','resume_session'],
  ['read my last checkpoint','resume_session'],
  ['change response size','set_response_mode'],
  ['check Luau syntax','check_luau'],
  ['what arguments does this tool need?','tool_schema'],
 ];
 for(const [search,name] of examples){
  const tools=await suggest(search);
  assert.equal(tools[0]?.name,'dex_'+name,search);
  assert.equal(tools[0]?.grant,'inspect',search);
 }
 assert.deepEqual(await suggest('unrelated pizza recipe'),[]);
 assert.deepEqual(await suggest('is this done'),[]);
 assert.deepEqual(await suggest('unknown foo'),[]);
});

test('explicit edits stay distinct from reads and similar names',async t=>{
 const {suggest}=await setup(t);
 for(const [search,name] of [
  ['set properties','set_properties'],['change the name of an object','rename_instance'],
  ['edit selection','set_selection'],['clear logs','clear_logs'],['undo','undo'],
 ])assert.equal((await suggest(search))[0]?.name,'dex_'+name,search);
 for(const search of ['selection','show properties without changing them','do not edit properties','logs']){
  const tools=await suggest(search);
  assert.ok(tools.length>0);
  assert.ok(tools.every(tool=>tool.grant==='inspect'&&!tool.name.startsWith('dex_clear_')),search);
 }
});

test('suggestions and single-tool schemas agree with the advertised inputs',async t=>{
 const {client,call,suggest}=await setup(t);
 const {tools}=await client.listTools();
 for(const name of ['dex_get_selection','get-selection','getSelection','mcp__dex_plus__dex_get_selection']){
  const matches=await suggest(name);
  assert.deepEqual(matches.map(item=>item.name),['dex_get_selection']);
  assert.equal((await call('dex_tool_schema',{name})).name,'dex_get_selection');
 }
 for(const name of ['dex_get_properties','dex_find_instances','dex_set_tags','dex_session_checkpoint','dex_read_result']){
  const advertised=tools.find(tool=>tool.name===name).inputSchema;
  const [match]=await suggest(name);
  assert.deepEqual(match.required,advertised.required||[]);
  assert.equal(match.inputSchema,undefined);
  assert.deepEqual(match.optional||[],Object.keys(advertised.properties).filter(key=>
   !match.required.includes(key)&&!['sessionId','commandId'].includes(key)));
  const schema=await call('dex_tool_schema',{name});
  assert.deepEqual(schema.inputSchema.required,advertised.required);
 }
 assert.equal((await call('dex_tool_schema',{name:'properties of my selected object'})).error.code,'unknown_command');
});

test('scoped searches honor changing grants, supported commands and disabled tools without running them',async t=>{
 const {broker,call,suggest}=await setup(t);
 const sessionId=randomUUID();
 const session={id:sessionId,connectionId:randomUUID(),socket:{close(){}},expiresAt:Date.now()+60000,
  grants:{inspect:true,edit:false,execute:false},capabilities:{commands:['dex_get_properties','dex_set_properties']},
  commands:new Map(),queue:[]};
 broker.sessions.set(sessionId,session);
 const scoped=search=>suggest(search,{sessionId});
 assert.deepEqual(await scoped('set properties'),[]);
 assert.deepEqual(await scoped('edit properties of my selected object'),[]);
 assert.deepEqual(await scoped('get-selection'),[]);
 assert.equal((await scoped('get properties'))[0].name,'dex_get_properties');
 assert.equal((await scoped('save my progress'))[0].name,'dex_session_checkpoint');
 session.grants.edit=true;
 assert.equal((await scoped('set properties'))[0].name,'dex_set_properties');
 broker.setToolPolicy(session,['dex_set_properties']);
 assert.deepEqual(await scoped('set properties'),[]);
 const page=await call('dex_list_tools',{sessionId,search:'properties'});
 assert.ok(page.tools.some(tool=>tool.name==='dex_get_properties'));
 assert.ok(!page.tools.some(tool=>tool.name==='dex_set_properties'));
 assert.equal((await call('dex_suggest_tools',{sessionId:randomUUID(),search:'selection'})).error.code,'session_expired');
 broker.setToolPolicy(session,[],true);
 assert.equal((await call('dex_suggest_tools',{sessionId,search:'selection'})).error.code,'bridge_paused');
 assert.equal(session.commands.size,0);
});

test('browsing preserves the complete alphabetic catalog and stable category pages',async t=>{
 const {broker,call,suggest}=await setup(t);
 const names=[];
 let offset=0;
 do{
  const page=await call('dex_list_tools',{offset,limit:37});
  assert.equal(page.total,broker.toolCatalog().length);
  names.push(...page.tools.map(tool=>tool.name));
  offset=page.nextOffset;
 }while(offset!==null);
 assert.deepEqual(names,broker.toolCatalog().map(tool=>tool.name));
 const page=await call('dex_list_tools',{category:'cOnTeXt',limit:2});
 assert.equal(page.total,4);
 assert.equal(page.nextOffset,2);
 assert.deepEqual(await suggest('selection',{category:'Context'}),[]);
 const first=await suggest('show properties of the selected object',{limit:1});
 assert.equal(first.length,1);
 assert.deepEqual(first,(await suggest('show properties of the selected object')).slice(0,1));
});
