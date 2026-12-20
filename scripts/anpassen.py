"""Passt FluffyChat-Texte an WhatsUp an (Spendenlink -> Hilfe, Name)."""
import glob, sys
site = sys.argv[1]
URL_ALT = "https://ko-fi.com/post/How-can-I-support-FluffyChat-J2G325WE6I"
URL_NEU = "https://whatsup-privat.github.io/hilfe/"
ERSATZ = [
    ('"FluffyChat unterst\\xfctzen"', '"Hilfe zu WhatsUp"'),
    ('"Support FluffyChat"', '"WhatsUp help"'),
    ('" hat Dich zu FluffyChat eingeladen. \\n1. Gehe auf fluffychat.im und installiere die App \\n2. Melde Dich in der App an \\n3. \\xd6ffne den Einladungslink: \\n "',
     '" m\\xf6chte mit dir auf WhatsUp schreiben. Frag nach dem Einladungscode. Meine Adresse: \\n "'),
]
treffer = {"url": 0}
for p in glob.glob(site + "/main.dart.js") + glob.glob(site + "/main.dart.js_*.part.js"):
    s = open(p, encoding="utf-8").read(); o = s
    treffer["url"] += s.count(URL_ALT); s = s.replace(URL_ALT, URL_NEU)
    for a, b in ERSATZ:
        if a in s: treffer[a[:30]] = treffer.get(a[:30], 0) + s.count(a); s = s.replace(a, b)
    if '"FluffyChat ' in s or 'FluffyChat"' in s:
        import re
        s = re.sub(r'"([^"\\]*(?:\\.[^"\\]*)*)"', lambda m: m.group(0).replace("FluffyChat", "WhatsUp") if "FluffyChat" in m.group(0) and " " in m.group(0) else m.group(0), s)
    if s != o: open(p, "w", encoding="utf-8").write(s)
print(treffer)
if not treffer["url"] and not any(k.startswith('"FluffyChat unt') for k in treffer):
    sys.exit("Spendenlink/Text nicht gefunden - FluffyChat-Version geaendert?")
