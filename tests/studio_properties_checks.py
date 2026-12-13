import json
import sys
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "scripts"))
import check_studio_properties as audit


def run():
    first = {"signature": "a", "categories": ["Motor"], "fields": ["Speed"]}
    second = {"signature": "b", "categories": ["Servo"], "fields": ["Torque"]}
    before = {"Same": first, "Changed": first, "Removed": first, "Logic": first}
    after = {"Same": first, "Changed": second, "Added": second, "Logic": dict(first, signature="c")}
    delta = audit.changes(before, after)
    assert "Same" not in delta
    assert delta["Changed"]["fields"] == {"added": ["Torque"], "removed": ["Speed"]}
    assert delta["Changed"]["categories"] == {"added": ["Servo"], "removed": ["Motor"]}
    assert delta["Added"]["filter"] == "added" and delta["Removed"]["filter"] == "removed"
    assert delta["Logic"] == {"filter": "changed"}
    assert audit.changes(before, before) == {}

    with TemporaryDirectory() as temp:
        baseline = Path(temp) / "baseline.json"
        report = Path(temp) / "report.json"
        with patch.multiple(audit, BASELINE=baseline, REPORT=report):
            initial = audit.check()
            if initial is None:
                return
            assert not initial["unconfirmedGroups"]
            saved = json.loads(baseline.read_text())
            assert {"PlaybackRegion", "LoopRegion"} <= set(saved["filters"]["Sound"]["fields"])
            assert not audit.check()["changes"]
            saved["filters"]["Sound"]["fields"].append("RemovedField")
            baseline.write_text(json.dumps(saved))
            diff = audit.check()["changes"]
            assert list(diff) == ["Sound"]
            assert diff["Sound"]["fields"]["removed"] == ["RemovedField"]
            assert json.loads(baseline.read_text()) == saved
            invalid = Path(temp) / "RobloxStudioBeta.exe"
            invalid.write_bytes(bytes(256))
            try:
                audit.check(invalid, accept=True)
            except ValueError:
                pass
            else:
                raise AssertionError("Accepted an invalid Studio image")
            assert json.loads(baseline.read_text()) == saved
    print("PASS: Studio filter discovery, stable scans, field and category changes, baseline retention")


if __name__ == "__main__":
    run()
