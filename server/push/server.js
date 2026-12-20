// WhatsUp-Push: kleiner Matrix-Push-Gateway fuer Web Push (iPhone-Home-Bildschirm, Android, PC).
// Die Benachrichtigung enthaelt nie den Nachrichteninhalt, nur Raum-ID und Anzahl ungelesen.
"use strict";
const http = require("http");
const fs = require("fs");
const path = require("path");
const crypto = require("crypto");
const webpush = require("web-push");

const DATA = process.env.DATA_DIR || "/data";
const PORT = Number(process.env.PORT || 8080);
const SUBJECT = process.env.VAPID_SUBJECT || "https://whatsup-privat.github.io";
const vapidFile = path.join(DATA, "vapid.json");
const subsFile = path.join(DATA, "subs.json");

fs.mkdirSync(DATA, { recursive: true });
let vapid;
if (fs.existsSync(vapidFile)) vapid = JSON.parse(fs.readFileSync(vapidFile, "utf8"));
else { vapid = webpush.generateVAPIDKeys(); fs.writeFileSync(vapidFile, JSON.stringify(vapid), { mode: 0o600 }); }
webpush.setVapidDetails(SUBJECT, vapid.publicKey, vapid.privateKey);

let subs = fs.existsSync(subsFile) ? JSON.parse(fs.readFileSync(subsFile, "utf8")) : {};
const saveSubs = () => fs.writeFileSync(subsFile + ".tmp", JSON.stringify(subs)) || fs.renameSync(subsFile + ".tmp", subsFile);

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
  "Access-Control-Allow-Headers": "Content-Type",
};
function send(res, code, obj) {
  res.writeHead(code, { "Content-Type": "application/json", ...cors });
  res.end(JSON.stringify(obj));
}
function body(req) {
  return new Promise((ok, fail) => {
    let b = "";
    req.on("data", (c) => { b += c; if (b.length > 64 * 1024) { req.destroy(); fail(new Error("zu gross")); } });
    req.on("end", () => { try { ok(b ? JSON.parse(b) : {}); } catch (e) { fail(e); } });
  });
}

async function notify(n) {
  const rejected = [];
  // Nur echte neue Nachrichten melden (reine Zaehler-Updates ohne event_id ueberspringen)
  if (!n.event_id) return rejected;
  const payload = JSON.stringify({
    room_id: n.room_id || null,
    unread: (n.counts && n.counts.unread) || 1,
    // Nur Namen, nie Nachrichtentext (der ist ohnehin verschluesselt)
    sender_name: n.sender_display_name || null,
    room_name: n.room_name || null,
  });
  for (const d of n.devices || []) {
    const sub = subs[d.pushkey];
    if (!sub) { rejected.push(d.pushkey); continue; }
    try {
      await webpush.sendNotification(sub, payload, { TTL: 86400, urgency: "high" });
    } catch (e) {
      console.log("Web Push Fehler", e.statusCode || "", e.body || e.message);
      if (e.statusCode === 404 || e.statusCode === 410) {
        delete subs[d.pushkey]; saveSubs(); rejected.push(d.pushkey);
      }
    }
  }
  return rejected;
}

http.createServer(async (req, res) => {
  const url = req.url.split("?")[0];
  try {
    if (req.method === "OPTIONS") return send(res, 204, {});
    if (req.method === "GET" && url === "/push/vapid") return send(res, 200, { publicKey: vapid.publicKey });
    if (req.method === "POST" && url === "/push/register") {
      const { subscription: s } = await body(req);
      if (!s || typeof s.endpoint !== "string" || !/^https:\/\//.test(s.endpoint) || !s.keys || !s.keys.p256dh || !s.keys.auth)
        return send(res, 400, { error: "ungueltig" });
      const id = crypto.createHash("sha256").update(s.endpoint).digest("hex").slice(0, 40);
      subs[id] = { endpoint: s.endpoint, keys: { p256dh: s.keys.p256dh, auth: s.keys.auth } };
      saveSubs();
      return send(res, 200, { pushkey: id });
    }
    if (req.method === "POST" && url === "/_matrix/push/v1/notify") {
      const { notification } = await body(req);
      return send(res, 200, { rejected: await notify(notification || {}) });
    }
    if (url === "/push/health") return send(res, 200, { ok: true, geraete: Object.keys(subs).length });
    send(res, 404, { error: "nicht gefunden" });
  } catch (e) {
    console.log("Fehler", e.message);
    send(res, 400, { error: "fehler" });
  }
}).listen(PORT, () => console.log("WhatsUp-Push laeuft auf Port", PORT));
