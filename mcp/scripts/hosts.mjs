import {fileURLToPath} from 'node:url';

const dist=name=>fileURLToPath(new URL('../dist/'+name,import.meta.url));
export const node={command:process.execPath,args:[dist('dex-mcp.mjs')]};
export const rust={command:dist(process.platform==='win32'?'dex-mcp.exe':'dex-mcp'),args:['--node',process.execPath]};
