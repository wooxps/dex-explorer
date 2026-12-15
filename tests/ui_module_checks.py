"""Exercise UI initialization and first use through Dex's production module loader."""
import argparse
from pathlib import Path
import subprocess
import tempfile

from ui_sources import ROOT, source

parser = argparse.ArgumentParser()
parser.add_argument("--luau", default=str(ROOT / ".tools/bin/luau.exe"))
args = parser.parse_args()
entry = (ROOT / "main.lua").read_text(encoding="utf-8")
parts = [(ROOT / "tests/roblox_mock.luau").read_text(encoding="utf-8"), """
local Apps, Lib, env = {}, {}, {}
local plr = service.Players.LocalPlayer
service.RunService = {RenderStepped=signal()}
local EmbeddedModules = {}
local gethsfuncs = nil
local _G = {}
Main.AppControls = {}
"""]
for name in ["SettingsStore", "StudioMetadata", "InputFocus", "StudioIcons", "Launcher", "LauncherTools",
             "Lib", "StudioControls", "PanelTemplates", "StudioIconMap", "StudioWindow", "StudioScrollBar",
             "StudioCheckbox", "CodeHighlighter", "EditorCodeFrame", "PopupMenu", "WidgetControls",
             "ColorPicker", "BrickColorPicker", "ColorSequenceEditor", "NumberSequenceEditor"]:
    parts.append(f"EmbeddedModules.{name} = function()\n{source(name)}\nend")
parts.append(entry[entry.index("\tMain.GetInitDeps ="):entry.index("\tMain.LoadModules =")])
parts.append(entry[entry.index("\tlocal function bindService("):entry.index("\tMain.Init =")])
parts.append("""
gethsfuncs = true
EmbeddedModules.Legacy = function()
    _G.moduleData = {Main=function() return {Legacy=true} end}
end
assert(Main.LoadModule("Legacy").Legacy)
assert(Main.LoadModule("PanelTemplates").Explorer, "a returned module takes precedence over a previous global export")
gethsfuncs = nil
local asset, icon = Main.GetStudioAsset, Main.GetStudioIcon
Main.GetStudioAsset, Main.GetStudioIcon, Main.ExportSettings = nil, nil, nil
bindService("SettingsStore")
Main.LoadSettings()
assert(Settings.Theme.StudioSelection and Settings.Explorer and Settings.Properties)
bindService("InputFocus")
bindService("StudioIcons")
assert(Main.GetStudioIcon == Apps.StudioIcons.GetStudioIcon)
Main.GetStudioAsset, Main.GetStudioIcon = asset, icon
local api = Main.LoadModule("Lib")
bindService("StudioMetadata")
Main.LoadModule("LauncherTools")
bindService("Launcher")
assert(Main.CreateApp == Apps.Launcher.CreateApp and type(Main.FetchAPI) == "function")
assert(api == Lib and Apps.Lib == Lib)
assert(Lib.Window == Apps.StudioWindow and Lib.Checkbox == Apps.StudioCheckbox)
assert(Lib.StudioButton == Apps.StudioControls.StudioButton)
assert(Lib.Frame == Apps.WidgetControls.Frame and Lib.ClickSystem == Apps.WidgetControls.ClickSystem)
assert(Lib.ScrollBar == Apps.StudioScrollBar and Lib.IconMap == Apps.StudioIconMap)
assert(Lib.NumberEnd("0xff",1)==4)
local delayed = {
    CodeFrame="EditorCodeFrame", ContextMenu="PopupMenu",
    BrickColorPicker="BrickColorPicker", ColorPicker="ColorPicker",
    NumberSequenceEditor="NumberSequenceEditor", ColorSequenceEditor="ColorSequenceEditor",
}
for field,name in delayed do
    assert(not Apps[name], name.." initialized at startup")
    local constructor = Lib[field].new
    assert(type(constructor)=="function" and constructor==Apps[name].new and constructor==Lib[field].new, name)
end
local checkbox = Lib.Checkbox.new(1)
checkbox:SetState(true)
assert(checkbox.GuiElems.StateImage.Image == Main.GetStudioAsset("prop/checkbox_on"))
Main.Shutdown()
print("PASS: shared UI startup, deferred controls, public widget constructors and teardown")
""")
with tempfile.TemporaryDirectory() as folder:
    harness = Path(folder) / "ui.luau"
    harness.write_text("\n".join(parts), encoding="utf-8")
    subprocess.run([args.luau, str(harness)], check=True)
