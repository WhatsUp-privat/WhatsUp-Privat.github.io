"""Ersetzt Name und Logo von Cinny durch WhatsUp im fertigen Build (site/assets/*.js)."""
import glob, re, sys

site = sys.argv[1]
logo_re = re.compile(r'"data:image/svg\+xml,%3c!--%20Generator:%20Adobe%20Illustrator[^"]*?cx=\'9\.5\'%20cy=\'6\.4\'[^"]*"')
changed = 0
for path in glob.glob(f"{site}/assets/*.js"):
    s = open(path, encoding="utf-8").read()
    t = logo_re.sub('"/branding/icon-192.png"', s)
    t = t.replace('children:"Cinny"', 'children:"WhatsUp"')
    t = t.replace('alt:"Cinny Logo"', 'alt:"WhatsUp Logo"')
    t = t.replace('brand:"Cinny"', 'brand:"WhatsUp"')
    if t != s:
        open(path, "w", encoding="utf-8").write(t)
        changed += 1
print(f"{changed} Dateien angepasst")
if not changed:
    sys.exit("Cinny-Branding nicht gefunden")
