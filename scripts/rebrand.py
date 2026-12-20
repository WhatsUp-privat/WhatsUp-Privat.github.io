"""Ersetzt Name und Logo von Cinny durch WhatsUp im fertigen Build (site/assets/*.js)."""
import glob, json, os, re, sys

site = sys.argv[1]
logo_re = re.compile(r'"data:image/svg\+xml,%3c!--%20Generator:%20Adobe%20Illustrator[^"]*?cx=\'9\.5\'%20cy=\'6\.4\'[^"]*"')
de = json.load(open(os.path.join(os.path.dirname(__file__), "de.json"), encoding="utf-8"))
props = r'(children|placeholder|label|title|"aria-label"|tooltip|description|text)'
de_re = re.compile(props + r':"(' + "|".join(re.escape(k) for k in sorted(de, key=len, reverse=True)) + r')"')
changed = 0
for path in glob.glob(f"{site}/assets/*.js"):
    s = open(path, encoding="utf-8").read()
    t = logo_re.sub('"/branding/icon-192.png"', s)
    t = t.replace('children:"Cinny"', 'children:"WhatsUp"')
    t = t.replace('alt:"Cinny Logo"', 'alt:"WhatsUp Logo"')
    t = t.replace('brand:"Cinny"', 'brand:"WhatsUp"')
    t = de_re.sub(lambda m: f'{m.group(1)}:{json.dumps(de[m.group(2)], ensure_ascii=False)}', t)
    if t != s:
        open(path, "w", encoding="utf-8").write(t)
        changed += 1
idx = f"{site}/index.html"
h = open(idx, encoding="utf-8").read()
open(idx, "w", encoding="utf-8").write(re.sub(r'<html lang="[^"]*"', '<html lang="de"', h))
print(f"{changed} Dateien angepasst")
if not changed:
    sys.exit("Cinny-Branding nicht gefunden")
