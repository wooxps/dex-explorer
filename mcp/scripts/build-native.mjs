import {build} from 'esbuild';
import {createHash} from 'node:crypto';
import {execFileSync} from 'node:child_process';
import {appendFile,copyFile,mkdir,readFile,rename,rm,writeFile} from 'node:fs/promises';
import {dirname,join} from 'node:path';
import {fileURLToPath} from 'node:url';
import {Client,InMemoryTransport} from '@modelcontextprotocol/client';
import {SUPPORTED_PROTOCOL_VERSIONS} from '@modelcontextprotocol/server';

process.chdir(fileURLToPath(new URL('..',import.meta.url)));
async function same(path,bytes){
 try{return (await readFile(path)).equals(bytes);}
 catch(error){if(error.code==='ENOENT')return false;throw error;}
}
async function save(path,data){
 const bytes=Buffer.from(data);
 if(!await same(path,bytes))await writeFile(path,bytes);
}
await import('./build.mjs');
const {createMcpServer}=await import('../src/server.mjs');
const server=createMcpServer({});
const client=new Client({name:'dex-catalog-build',version:'1.0.0'});
const [a,b]=InMemoryTransport.createLinkedPair();
await mkdir('dist/native',{recursive:true});
try{
 await server.connect(a);
 await client.connect(b);
 const catalog=await client.listTools();
 const names=catalog.tools.map(tool=>tool.name);
 if(catalog.nextCursor||new Set(names).size!==names.length)throw Error('Incomplete tool catalog');
 const bundle=await build({
  entryPoints:['src/tool-worker.mjs'],bundle:true,platform:'node',target:'node22',format:'esm',minify:true,write:false,
  banner:{js:"import{createRequire as __dexCreateRequire}from'node:module';const require=__dexCreateRequire(import.meta.url);"},
 });
 const source=bundle.outputFiles[0].contents;
 const worker='dex-tools-'+createHash('sha256').update(source).digest('hex').slice(0,16)+'.mjs';
 const init={capabilities:client.getServerCapabilities(),serverInfo:client.getServerVersion(),instructions:client.getInstructions()};
 await save('dist/'+worker,source);
 await save('dist/native/server.json',JSON.stringify({init,worker,names,versions:SUPPORTED_PROTOCOL_VERSIONS}));
 await save('dist/native/tools.json',JSON.stringify(catalog));
 await writeFile('dist/README.txt',[
  'Dex MCP server',
  'Start '+(process.platform==='win32'?'dex-mcp.exe':'dex-mcp')+' as a stdio MCP server.',
  'Keep '+worker+' beside the executable. The tool worker needs Node.js 22 or newer.',
  'Pass --node and the path to Node if your MCP client cannot find it on PATH.',
  'The Node-only alternative runs with node dex-mcp.mjs.',
  'Pair through Dex MCP using a code from dex_create_pairing. Edit and Run code require separate permissions.',
  '',
 ].join('\n'));
 console.log('Prepared '+names.length+' tools and dist/'+worker);
}finally{
 await client.close();
 await server.close();
}

if(!process.argv.includes('--prepare')){
 const exe=process.platform==='win32'?'dex-mcp.exe':'dex-mcp';
 const cargo=(...args)=>execFileSync('cargo',[...args,'--locked','--manifest-path','native/Cargo.toml','--target-dir','native/target'],{stdio:'inherit'});
 cargo('build','--release');
 if(process.argv.includes('--test'))cargo('test','--release');
 const metadata=JSON.parse(execFileSync('cargo',['metadata','--format-version','1','--manifest-path','native/Cargo.toml','--offline','--locked']));
 for(const pkg of metadata.packages.filter(pkg=>pkg.source)){
  const files=pkg.license.includes('Unicode-3.0')?['LICENSE-MIT','LICENSE-UNICODE']:['LICENSE-MIT'];
  const licenses=await Promise.all(files.map(file=>readFile(join(dirname(pkg.manifest_path),file),'utf8')));
  await appendFile('dist/THIRD_PARTY_NOTICES.txt','\n'+pkg.name+' '+pkg.version+'\n'+licenses.join('\n')+'\n');
 }
 const source='native/target/release/'+exe,target='dist/'+exe,temp=target+'.'+process.pid+'.tmp';
 if(!await same(target,await readFile(source))){
  try{
   await copyFile(source,temp);
   await rename(temp,target);
  }finally{await rm(temp,{force:true});}
 }
 console.log('Built dist/'+exe);
}
