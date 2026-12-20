// WhatsUp: App-Zwischenspeicher fuer schnellen Start.
// Speichert alle Dateien EINES Builds komplett (kein Mischen alter und neuer Teile).
// Ein neuer Build wird im Hintergrund geladen und beim naechsten Start aktiv.
const BUILD = "__BUILD__";
const DATEIEN = __DATEIEN__;
const CACHE = "whatsup-app-" + BUILD;
const BILDER = "whatsup-bilder";

// Neue Versionen nur nach Freigabe (release.json-Nummer hoeher als die installierte).
async function freigegeben() {
  const neu = await fetch("/release.json?t=" + Date.now(), { cache: "no-store" }).then((r) => r.json());
  const alte = (await caches.keys()).filter((k) => k.startsWith("whatsup-app-") && k !== CACHE);
  let alt = 0;
  for (const k of alte) {
    const r = await (await caches.open(k)).match("/__release");
    if (r) alt = Math.max(alt, Number(await r.text()) || 0);
  }
  if (alte.length && alt && !(neu.version > alt)) throw new Error("Neue Version noch nicht freigegeben");
  return neu.version || 0;
}

self.addEventListener("install", (e) => {
  e.waitUntil(
    freigegeben().then((nr) => caches.open(CACHE).then((c) => c.put("/__release", new Response(String(nr))).then(() => c))).then((c) =>
      Promise.all(DATEIEN.map((u) =>
        fetch(new Request(u, { cache: "reload" })).then((r) => {
          if (!r.ok) throw new Error(u + " " + r.status);
          return c.put(u, r);
        })
      ))
    )
  );
});

self.addEventListener("activate", (e) => {
  e.waitUntil(
    caches.keys().then((ks) => Promise.all(
      ks.filter((k) => k.startsWith("whatsup-app-") && k !== CACHE).map((k) => caches.delete(k))
    )).then(() => self.clients.claim())
  );
});

self.addEventListener("message", (e) => {
  if (e.data === "jetzt-aktivieren") self.skipWaiting();
});

self.addEventListener("fetch", (e) => {
  const req = e.request;
  if (req.method !== "GET") return;
  const url = new URL(req.url);
  if (url.origin !== self.location.origin) return;
  const p = url.pathname;
  if (/^\/(push|einladung|hilfe|release\.json|build\.json|u$|p$|app-sw\.js)/.test(p)) return;
  if (p.startsWith("/hintergruende/")) {
    e.respondWith(caches.open(BILDER).then((c) => c.match(req).then((hit) =>
      hit || fetch(req).then((r) => { if (r.ok) c.put(req, r.clone()); return r; }))));
    return;
  }
  const key = (req.mode === "navigate" || p === "/index.html") ? "/" : p;
  e.respondWith(
    caches.open(CACHE).then((c) => c.match(key)).then((hit) => hit || fetch(req))
  );
});
