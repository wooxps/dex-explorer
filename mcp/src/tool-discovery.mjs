import * as z from 'zod/v4';
import {fail,toolByName} from './protocol.mjs';

const topics={
 get_selection:'selection highlighted',
 get_properties:'property',
 get_attributes:'attribute',
 get_tags:'tag collectionservice',
 get_class_schema:'schema inherited class',
 get_instance:'summary identity called',
 get_ancestors:'ancestor parent',
 get_tree:'tree hierarchy children child descendant subtree',
 find_instances:'find name class',
 inspect_instances:'multiple several bulk',
 compare_instances:'compare difference',
 resolve_path:'path segment',
 get_history:'history transaction',
 undo:'undo',
 redo:'redo',
 rename_instance:'rename',
 set_selection:'select',
 set_properties:'property',
 set_attributes:'attribute',
 set_tags:'tag',
 set_ui_layout:'layout',
 clear_logs:'log output console',
 get_logs:'log output console error warning',
 get_ui_diagnostics:'diagnostics clipping clipped hidden invisible visibility overlap',
 get_ui_layout:'layout',
 get_ui_at_point:'pixel point',
 get_bounds:'bounds pivot',
 get_text_metrics:'textbounds textfits wrapping metrics',
 get_gui_text:'label text',
 get_job:'job',
 get_command:'command outcome',
 get_camera:'camera',
 get_lighting:'lighting atmosphere',
 get_sound_state:'audio sound playback',
 get_runtime_stats:'performance memory fps stats',
 check_luau:'syntax compile',
 capture_screenshot:'screenshot',
 list_sessions:'sessions connected clients paired grants permissions',
 get_session:'session',
 create_pairing:'pair pairing connect',
 set_response_mode:'mode response preview compact',
 read_result:'result since diff expand truncated omitted',
 resume_session:'resume continue restore',
 session_checkpoint:'checkpoint handoff progress',
 list_tools:'catalog tools commands',
 tool_schema:'schema arguments parameters',
};

const filler=new Set('a an and are at by can could current currently dex do does for from get give have how i in is it me my of on please read show that the this to us want what where which with would you'.split(' '));
const modifiers=new Set(['selection','name','class','text','label','compare','session','command','find']);
const synonyms=new Map(Object.entries({
 selected:'selection',selections:'selection',objects:'instance',object:'instance',instances:'instance',
 props:'property',prop:'property',kids:'children',search:'find',searching:'find',lookup:'find',
 modify:'set',edit:'set',update:'set',change:'set',write:'set',
 properties:'property',values:'value',attributes:'attribute',tags:'tag',ancestors:'ancestor',descendants:'descendant',
 errors:'error',warnings:'warning',logs:'log',results:'result',gui:'ui',screengrab:'screenshot',
 names:'name',classes:'class',finished:'status',completed:'status',
}));

function words(text){
 return text.replace(/([a-z])([A-Z])/g,'$1 $2').toLowerCase().match(/[a-z0-9]+/g)||[];
}

function terms(text){
 return new Set(words(text).filter(w=>!filler.has(w)).map(w=>synonyms.get(w)||w));
}

function queryTerms(search){
 const query=terms(search.replace(/\bscreen shot\b/gi,'screenshot').replace(/\bpick up where\b/gi,'resume')
  .replace(/\btext(bounds|fits)\b/gi,word=>word.toLowerCase()));
 if(query.has('select'))query.add('set');
 if(query.has('set')&&/\bselection\b/i.test(search))query.add('select');
 if(query.has('set')&&query.has('name'))query.add('rename');
 if(query.has('ui')&&(query.has('size')||query.has('position')))query.add('layout');
 if(query.has('class')&&query.has('property'))query.add('schema');
 if(query.has('session')&&query.has('save'))query.add('checkpoint');
 if(query.has('session')&&query.size<=2&&/\b(last|previous|saved)\b/i.test(search))query.add('resume');
 if(query.has('checkpoint')&&!/\b(save|clear|delete|write)\b/i.test(search))query.add('resume');
 return query;
}

function shortName(text){
 return words(text.replace(/^mcp__dex_plus__/i,'')).join('_').replace(/^dex_/,'');
}

function intentScore(row,query,negated){
 if(!row.topic||row.action&&(negated||!query.has(row.action)))return 0;
 if(row.name==='dex_session_checkpoint'&&query.has('resume'))return 0;
 let score=0;
 for(const term of query){
  if(row.topic.has(term))score+=modifiers.has(term)?5:12;
 }
 if(!score)return 0;
 for(const term of query){
  if(row.words.has(term))score+=2;
 }
 return score;
}

function keywordScore(row,keywords,suggest){
 let score=0;
 let nameMatch=false;
 for(const term of keywords){
  if(row.name.includes(term)){
   score+=3;
   if(!filler.has(term)&&row.parts.has(term))nameMatch=true;
  }else if(row.text.includes(term))score++;
  else return 0;
 }
 return suggest&&!nameMatch?0:score;
}

export function registerDiscoveryTools(register,broker,catalog){
 const filters={category:z.string().trim().min(1).max(80).optional(),sessionId:z.uuid().optional()};
 register('dex_list_tools','Browse the Dex tool catalog by keyword or category with pagination. Supply sessionId to filter by grants and supported commands.',
  z.strictObject({...filters,search:z.string().max(128).optional(),offset:z.int().min(0).max(1024).optional(),limit:z.int().min(1).max(100).optional()}),'inspect',
  async args=>{
   const tools=find(args,false),offset=args.offset??0,limit=args.limit??50;
   return {tools:tools.slice(offset,offset+limit),total:tools.length,nextOffset:offset+limit<tools.length?offset+limit:null};
  });
 register('dex_suggest_tools','Find the best Dex tools for a task in plain language or by command name. Supply sessionId to filter by grants and supported commands.',
  z.strictObject({...filters,search:z.string().trim().min(1).max(128),limit:z.int().min(1).max(20).optional()}),'inspect',
  async args=>({tools:find(args,true).slice(0,args.limit??8).map(suggestion)}));
 register('dex_tool_schema','Read one Dex command description, input schema and required grant.',z.strictObject({name:z.string().min(1).max(128)}),'inspect',async ({name})=>{
  const tool=catalog.get(name)||catalog.get(exactName(name));
  if(!tool)fail('unknown_command','Unknown Dex command');
  const {inputSchema,callback,...details}=tool;
  return {...details,inputSchema:z.toJSONSchema(inputSchema,{io:'input'})};
 });

 const commands=[...catalog.values()].map(({name,category,grant,description})=>({
  name,category,grant,description:description.split(/(?<=[.!?])\s/)[0].slice(0,160).toWellFormed(),
 })).sort((a,b)=>a.name.localeCompare(b.name));
 broker.toolCatalog=()=>commands;

 const rows=new Map(commands.map(({name,category,grant,description})=>{
  const key=name.slice(4),topic=topics[key];
  const action=grant==='edit'||key==='clear_logs'?key.split('_')[0]:null;
  return [name,{name,category,grant,description,action,parts:new Set(name.split('_')),text:catalog.get(name).description.toLowerCase(),
   topic:topic?terms(topic):null,words:topic?terms(name+' '+description):null}];
 }));
 function exactName(search){
  const literal=search.trim().toLowerCase();
  if(catalog.has(literal))return literal;
  if(literal.includes('_')&&catalog.has('dex_'+literal))return 'dex_'+literal;
  const key=shortName(search);
  if(Object.hasOwn(topics,key))return 'dex_'+key;
  return literal;
 }
 function suggestion(match){
  const row=rows.get(match.name);
  if(!row.topic)return match;
  if(!row.hint){
   const {inputSchema}=catalog.get(row.name);
   const {required=[],properties={}}=z.toJSONSchema(inputSchema,{io:'input'});
   const optional=Object.keys(properties).filter(key=>key!=='sessionId'&&key!=='commandId'&&!required.includes(key));
   row.hint={description:row.description,required,...(optional.length?{optional}:{})};
  }
  return {...match,...row.hint};
 }
 function find({search='',category,sessionId},suggest){
  const session=sessionId?broker.resolve(sessionId):null;
  const supported=session&&new Set(session.capabilities?.commands);
  const keywords=search.trim().toLowerCase().split(/\s+/).filter(Boolean);
  const query=suggest&&queryTerms(search);
  const negated=/\b(no|not|never|without|don't|dont)\b/i.test(search);
  const exact=exactName(search);
  const actions=[],hits=[],fallback=[];
  const candidates=suggest&&rows.has(exact)?[rows.get(exact)]:rows.values();
  for(const row of candidates){
   const {name,grant}=row;
   if(category&&row.category.toLowerCase()!==category.toLowerCase())continue;
   const direct=name===exact;
   const score=direct?1000:suggest?intentScore(row,query,negated):0;
   const literal=score?0:keywordScore(row,keywords,suggest);
   if(!score&&!literal&&keywords.length)continue;
   if(suggest&&!score&&(!query.size||row.action&&negated))continue;
   const item={name,category:row.category,grant,score:score||literal};
   if(score&&row.action)actions.push(item);
   else if(score)hits.push(item);
   else fallback.push(item);
  }
  const ranked=suggest?[actions,hits,fallback].find(group=>group.length)||[]:actions.concat(hits,fallback);
  const available=session?ranked.filter(({name,grant})=>{
   if(!session.grants[grant]||session.disabledTools?.has(name))return false;
   if(toolByName.has(name))return session.socket&&!session.blocked&&supported.has(name);
   return !catalog.get(name).requiresClient||Boolean(session.socket&&!session.blocked);
  }):ranked;
  return available.sort((a,b)=>b.score-a.score||a.name.localeCompare(b.name));
 }
}
