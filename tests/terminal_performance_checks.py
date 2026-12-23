from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
source = (ROOT / 'src/Apps/Terminal/Terminal.lua').read_text(encoding='utf-8')
fixture = (ROOT / 'tests/terminal_performance_fixture.luau').read_text(encoding='utf-8')
for name in ('TerminalInput', 'TerminalCommands'):
    fixture = fixture.replace('-- ' + name, (ROOT / 'src/Apps/Terminal' / (name + '.lua')).read_text(encoding='utf-8'))
from ui_sources import source as ui_source
helpers = "local highlighter=(function()\n"+ui_source("CodeHighlighter")+"\nend)().Main()\nLib.NumberEnd=highlighter.NumberEnd Lib.LexLine=highlighter.LexLine\n"
fixture = fixture.replace('module.InitDeps(', 'do local Lib = lib\n' + helpers + 'end\nmodule.InitDeps(')
with tempfile.TemporaryDirectory() as directory:
    script = Path(directory) / 'check.luau'
    for setup in ('', 'local loadstring = nil\n'):
        script.write_text(setup + fixture.replace('-- PRODUCTION', source), encoding='utf-8')
        subprocess.run([str(ROOT / '.tools/bin/luau.exe'), str(script)], check=True)
