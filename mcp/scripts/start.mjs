import {spawnSync} from 'node:child_process';
import {rust} from './hosts.mjs';

const child=spawnSync(rust.command,rust.args,{stdio:'inherit',windowsHide:true});
if(child.error)console.error('Build Dex MCP with npm run build before starting it.',child.error.message);
process.exitCode=child.status??1;
