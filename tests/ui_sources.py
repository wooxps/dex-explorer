"""Load the production UI modules inside the Luau test fixtures."""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def source(name):
    return next((ROOT / "src").rglob(name + ".lua")).read_text(encoding="utf-8")


def mount(name, field=None, *, target="Lib"):
    init = "local control = (function()\n" + source(name) + "\nend)()\n"
    init += ("if control.InitDeps then control.InitDeps({Main=Main, Lib=Lib, Apps=Apps, Settings=Settings, "
             "service=service, plr=service.Players.LocalPlayer, createSimple=Create}) end\n")
    assign = f"{target}.{field} = control.Main()" if field else "for key, value in control.Main() do Lib[key] = value end"
    return "do\n" + init + assign + "\nend\n"
