// WhatsUp: zeigt Benachrichtigungen an, auch wenn die App geschlossen ist.
// Stand: 2026-12-20d
self.addEventListener("install", () => self.skipWaiting());
self.addEventListener("activate", (e) => e.waitUntil(self.clients.claim()));

self.addEventListener("push", (e) => {
  let d = {};
  try { d = e.data ? e.data.json() : {}; } catch (_) {}
  const n = Number(d.unread) || 1;
  e.waitUntil((async () => {
    let chat = null;
    try {
      const r = await caches.match("/push/chatnamen.json");
      if (r && d.room_id) chat = (await r.json())[d.room_id] || null;
    } catch (_) {}
    let wer = d.sender_name || null;
    let gruppe = d.room_name && d.room_name !== d.sender_name ? d.room_name : null;
    if (chat) {
      if (chat.g) { gruppe = gruppe || chat.n; } else { wer = wer || chat.n; gruppe = null; }
    }
    if (!wer && gruppe) { wer = gruppe; gruppe = null; }
    wer = wer || "WhatsUp";
    if (d.type === "call") {
      await self.registration.showNotification("📞 " + wer + " ruft an", {
        body: (d.video ? "Videoanruf" : "Anruf") + " in WhatsUp. Tippe zum Annehmen.",
        icon: "/branding/icon-192.png",
        badge: "/branding/icon-192.png",
        tag: "anruf-" + (d.room_id || ""),
        renotify: true,
        requireInteraction: true,
        data: { room: d.room_id || null, call: true },
      });
      return;
    }
    await self.registration.showNotification(gruppe ? wer + " in " + gruppe : wer, {
      body: "Neue Nachricht",
      icon: "/branding/icon-192.png",
      badge: "/branding/icon-192.png",
      tag: d.room_id || "whatsup",
      renotify: true,
      data: { room: d.room_id || null },
    });
    try { if (self.navigator.setAppBadge) await self.navigator.setAppBadge(n); } catch (_) {}
  })());
});

self.addEventListener("notificationclick", (e) => {
  e.notification.close();
  const room = e.notification.data && e.notification.data.room;
  const anruf = e.notification.data && e.notification.data.call;
  const ziel = room ? "/#/rooms/" + encodeURIComponent(room) + (anruf ? "?action=call" : "") : "/";
  e.waitUntil((async () => {
    try { if (self.navigator.clearAppBadge) await self.navigator.clearAppBadge(); } catch (_) {}
    const wins = await self.clients.matchAll({ type: "window", includeUncontrolled: true });
    for (const w of wins) {
      if ("focus" in w) { try { await w.navigate(ziel); } catch (_) {} return w.focus(); }
    }
    return self.clients.openWindow(ziel);
  })());
});
