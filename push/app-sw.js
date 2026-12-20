// WhatsUp: App-Zwischenspeicher fuer schnellen Start.
// Speichert alle Dateien EINES Builds komplett (kein Mischen alter und neuer Teile).
// Ein neuer Build wird im Hintergrund geladen und beim naechsten Start aktiv.
const BUILD = "__BUILD__";
const DATEIEN = __DATEIEN__;
const CACHE = "whatsup-app-" + BUILD;
const BILDER = "whatsup-bilder";

self.addEventListener("install", (e) => {
  e.waitUntil(
    caches.open(CACHE).then((c) =>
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
