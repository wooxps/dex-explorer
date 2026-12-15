from pathlib import Path
import argparse
import subprocess
import tempfile

parser = argparse.ArgumentParser()
parser.add_argument('--luau', default='luau')
args = parser.parse_args()
root = Path(__file__).resolve().parents[1]
fixture = (root / 'tests/macro_ui.spec.luau').read_text(encoding='utf-8')
for token, path in {
    '-- BRIDGE_UI': 'src/Apps/AIBridge/Components/BridgeUI.lua',
    '-- INPUT_MACROS': 'src/Apps/InputMacros/InputMacros.lua',
}.items():
    fixture = fixture.replace(token, (root / path).read_text(encoding='utf-8'))
mock = (root / 'tests/roblox_mock.luau').read_text(encoding='utf-8')
from ui_sources import source as ui_source
lib=ui_source('StudioWindow')
close_source = lib[lib.index('\tlocal function CloseWindow('):lib.index('\tfuncs.Destroy =')]
sample = '\tlocal sample = {'
assert fixture.count(sample) == 1
fixture = fixture.replace(sample, close_source + sample, 1)
with tempfile.TemporaryDirectory(prefix='dex-macro-ui-') as folder:
    harness = Path(folder) / 'macro_ui.luau'
    harness.write_text(mock + '\n' + fixture, encoding='utf-8')
    subprocess.run([args.luau, str(harness)], check=True)
