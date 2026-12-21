import {randomUUID} from 'node:crypto';
import {isDeepStrictEqual} from 'node:util';
import {digest,fail,LIMITS,toolByName} from './protocol.mjs';

const defaultDetail='normal';
const budgets={compact:2048,normal:8192};
const bytes=value=>Buffer.byteLength(JSON.stringify(value));
const priority=/^(?:id|.*Id|state|status|ok|error|errors|message|code|count|total|returned|partial|truncated|next\w*|summary|name|className|path)$/;
const escapeKey=key=>key.replaceAll('~','~0').replaceAll('/','~1');

export function preview(value,detail=defaultDetail){
 const budget=budgets[detail];
 if(!budget||value===undefined)return {result:value};
 const size=bytes(value);
 if(size<=budget)return {result:value};
 for(const width of [detail==='compact'?4:8,2,1]){
  const omitted=[];
  let remaining=width*12;
  function trim(item,path,depth){
   if(typeof item==='string'&&item.length>width*48){
    const chars=Array.from(item);
    const end=width*48;
    if(chars.length>end){
     omitted.push({path,characters:chars.length-end});
     return chars.slice(0,end).join('');
    }
   }
   if(!item||typeof item!=='object')return item;
   const array=Array.isArray(item);
   const keys=Object.keys(item);
   if(!array)keys.sort((a,b)=>Number(priority.test(b))-Number(priority.test(a)));
   const output=array?[]:Object.create(null);
   const max=depth>=4?0:array?width:width*3;
   let n=0;
   for(const key of keys){
    if(n>=max||remaining<=0)break;
    remaining--;
    output[key]=trim(item[key],path+'/'+escapeKey(key),depth+1);
    n++;
   }
   if(n<keys.length)omitted.push({path,[array?'items':'fields']:keys.length-n});
   return output;
  }
  const view={result:trim(value,'',0),truncated:true,originalBytes:size,omitted};
  if(bytes(view)<=budget)return view;
 }
 return {truncated:true,originalBytes:size,omitted:[{path:'',bytes:size}]};
}

function select(root,path){
 if(!path)return root;
 if(!path.startsWith('/')||/~(?![01])/.test(path))fail('invalid_path','Use a JSON Pointer such as /rows');
 let value=root;
 for(const part of path.slice(1).split('/')){
  const key=part.replaceAll('~1','/').replaceAll('~0','~');
  if(value===null||typeof value!=='object'||!Object.hasOwn(value,key)||
     (Array.isArray(value)&&!/^(0|[1-9]\d*)$/.test(key)))fail('invalid_path','No value at this result path');
  value=value[key];
 }
 return value;
}

function project(value,fields,excluded){
 if(!fields)return value;
 const pick=item=>{
  if(!item||typeof item!=='object'||Array.isArray(item))fail('invalid_fields','Select fields on an object or an array of objects');
  for(const key of Object.keys(item))if(!fields.includes(key))excluded.add(key);
  return Object.fromEntries(fields.filter(key=>Object.hasOwn(item,key)).map(key=>[key,item[key]]));
 };
 return Array.isArray(value)?value.map(pick):pick(value);
}

function changes(before,after){
 if(!before||!after||typeof before!=='object'||typeof after!=='object'||Array.isArray(before)!==Array.isArray(after)){
  return isDeepStrictEqual(before,after)?[]:[{op:'replace',path:'',value:after}];
 }
 const out=[];
 for(const key of new Set([...Object.keys(before),...Object.keys(after)])){
  const path='/'+escapeKey(key);
  if(!Object.hasOwn(after,key))out.push({op:'remove',path});
  else if(!Object.hasOwn(before,key))out.push({op:'add',path,value:after[key]});
  else if(!isDeepStrictEqual(before[key],after[key]))out.push({op:'replace',path,value:after[key]});
 }
 return out;
}

function page(value,options){
 const {detail=defaultDetail,offset=0,limit}=options;
 const array=Array.isArray(value);
 const text=typeof value==='string';
 const object=value!==null&&typeof value==='object'&&!array;
 if(!array&&!text&&!object){
  if(offset||limit)fail('invalid_page','Select an array, object or string to page through');
  return {result:value};
 }
 const entries=array?value:text?Array.from(value):Object.entries(value);
 const total=entries.length;
 const count=limit??(detail==='full'?total:text?budgets[detail]:(detail==='compact'?5:30));
 let returned=Math.min(count,Math.max(0,total-offset));
 const slice=()=>{
  const part=entries.slice(offset,offset+returned);
  return object?Object.fromEntries(part):text?part.join(''):part;
 };
 let part=slice();
 while(returned>1&&budgets[detail]&&bytes(part)>budgets[detail]){
  returned=Math.floor(returned/2);
  part=slice();
 }
 const next=offset+returned;
 return {...preview(part,detail),page:{unit:text?'characters':array?'items':'fields',total,offset,returned,
  omittedBefore:Math.min(offset,total),omittedAfter:Math.max(0,total-next),nextOffset:next<total?next:null}};
}

export function createResponseViews(broker){
 const states=new WeakMap();
 function current(session){
  if(!session.connectionId||!session.socket)fail('not_connected','Reconnect Dex to use session results');
  if(!session.grants.inspect)fail('permission_denied','Inspect is required');
  let state=states.get(session);
  if(state?.connection!==session.connectionId){
   state={connection:session.connectionId,detail:defaultDetail,results:new Map()};
   states.set(session,state);
  }
  return state;
 }
 function lookup(session,id){
  const state=current(session);
  const command=session.commands.get(id);
  if(command&&command.connectionId===state.connection&&command.state==='completed'&&!command.resultExpired&&command.grant==='inspect'){
   broker.assertToolEnabled(command.name,[session]);
   return {tool:command.name,data:command.result,fingerprint:command.fingerprint};
  }
  const entry=state.results.get(id);
  if(!entry)fail('result_unavailable','Result expired or unavailable on this connection. Do not repeat a write to recover it.');
  broker.assertToolEnabled(entry.tool,[session]);
  if(!session.grants[entry.grant])fail('permission_denied','The original permission is required');
  return entry;
 }
 function format(tool,args,value,session,connection){
  if(!session||!connection||connection!==session.connectionId||!session.grants.inspect||session.disabledTools?.has('dex_read_result')||
     value?.error||value?.state&&value.state!=='completed')return {value};
  const state=current(session);
  const native=toolByName.get(tool.name)?.grant==='inspect';
  let resultId;
  if(native){
   const command=session.commands.get(value.commandId);
   if(command?.connectionId!==connection||command.resultExpired)return {value};
   resultId=value.commandId;
  }else if(tool.requiresClient&&!tool.mutatesState&&state.detail!=='full'&&session.grants[tool.grant]){
   const json=JSON.stringify(value.result);
   if(!json||Buffer.byteLength(json)>LIMITS.result)return {value};
   resultId=randomUUID();
   if(state.results.size>=16)state.results.delete(state.results.keys().next().value);
   state.results.set(resultId,{tool:tool.name,grant:tool.grant,data:JSON.parse(json),fingerprint:digest(JSON.stringify(args))});
  }
  if(!resultId||state.detail==='full'||value.result===undefined)return {value,resultId};
  const view=preview(value.result,state.detail);
  const {result,...metadata}=value;
  return {value:{...metadata,...view,resultId},resultId};
 }
 function read(options){
  const {sessionId,resultId,path='',fields,since}=options;
  const session=broker.resolve(sessionId);
  const entry=lookup(session,resultId);
  const excluded=new Set();
  const extract=item=>project(select(item.data,path),fields,excluded);
  let data=extract(entry);
  if(since){
   const prior=lookup(session,since);
   if(prior.tool!==entry.tool||prior.fingerprint!==entry.fingerprint)fail('incompatible_results','Compare two calls with the same tool and inputs');
   data=changes(extract(prior),data);
  }
  const projection=fields?{fields,excludedFields:excluded.size,excludedKeys:[...excluded].slice(0,24).map(k=>k.slice(0,100))}:{};
  return {resultId,tool:entry.tool,path,...projection,...(since?{since}:{}),...page(data,options)};
 }
 function setMode({sessionId,detail}){
  current(broker.resolve(sessionId)).detail=detail;
  return {detail,previewBytes:budgets[detail]??null};
 }
 return {format,read,setMode,mode:session=>current(session).detail};
}
