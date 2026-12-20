"""Erzeugt site/app-sw.js mit der Dateiliste des aktuellen Builds."""
import json, pathlib, sys
site = pathlib.Path(sys.argv[1]); build = sys.argv[2]
aus = ("branding/", "hintergruende/", "einladung/", "hilfe/", "push/", "canvaskit/chromium/")
dateien = ["/"]
for f in sorted(site.rglob("*")):
    if not f.is_file(): continue
    r = f.relative_to(site).as_posix()
    if r.startswith(aus) or r in ("index.html", "u", "p", "release.json", "build.json", ".nojekyll", "app-sw.js"):
        continue
    if "skwasm" in r or r.endswith((".map", "NOTICES")):
        continue
    dateien.append("/" + r)
groesse = sum((site / d.lstrip("/")).stat().st_size for d in dateien if d != "/")
print(f"App-Zwischenspeicher: {len(dateien)} Dateien, {groesse/1e6:.1f} MB")
vorlage = (pathlib.Path(__file__).resolve().parent.parent / "push" / "app-sw.js").read_text()
(site / "app-sw.js").write_text(vorlage.replace("__BUILD__", build).replace("__DATEIEN__", json.dumps(dateien)))
