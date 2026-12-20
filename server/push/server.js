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

// Matrix-Server, gegen den Anrufer und Geraete geprueft werden (OpenID, ohne Passwort)
const HOMESERVER = process.env.HOMESERVER || "https://5-222-12-174.sslip.io";
async function openidUser(token) {
  if (typeof token !== "string" || token.length < 8 || token.length > 512) return null;
  try {
    const r = await fetch(HOMESERVER + "/_matrix/federation/v1/openid/userinfo?access_token=" + encodeURIComponent(token));
    if (!r.ok) return null;
    const j = await r.json();
    return typeof j.sub === "string" ? j.sub : null;
  } catch (e) { console.log("OpenID Fehler", e.message); return null; }
}
const letzterRuf = {};
const warte = (ms) => new Promise((ok) => setTimeout(ok, ms));
async function klingeln(anrufer, b) {
  const an = Array.isArray(b.to) ? b.to.filter((u) => typeof u === "string" && u !== anrufer).slice(0, 20) : [];
  const room = typeof b.room_id === "string" ? b.room_id.slice(0, 200) : null;
  const name = typeof b.name === "string" ? b.name.slice(0, 60) : null;
  const ziele = Object.values(subs).filter((s) => s.user && an.includes(s.user));
  const payload = JSON.stringify({ type: "call", video: !!b.video, room_id: room, sender_name: name });
  // Dreimal kurz hintereinander, damit es wie ein Klingeln auffaellt
  for (let i = 0; i < 3; i++) {
    for (const s of ziele) {
      try { await webpush.sendNotification({ endpoint: s.endpoint, keys: s.keys }, payload, { TTL: 45, urgency: "high" }); }
      catch (e) { console.log("Klingel-Fehler", e.statusCode || "", e.message); }
    }
    if (i < 2) await warte(8000);
  }
}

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

// Geraete, auf denen WhatsUp gerade offen ist: keine Mitteilung schicken
const aktivBis = {};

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
    if ((aktivBis[d.pushkey] || 0) > Date.now()) continue;
    try {
      await webpush.sendNotification({ endpoint: sub.endpoint, keys: sub.keys }, payload, { TTL: 86400, urgency: "high" });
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
      subs[id] = { endpoint: s.endpoint, keys: { p256dh: s.keys.p256dh, auth: s.keys.auth }, user: subs[id] && subs[id].user };
      saveSubs();
      return send(res, 200, { pushkey: id });
    }
    if (req.method === "POST" && url === "/push/wer") {
      // Geraet einem Matrix-Konto zuordnen (nur fuer Anruf-Klingeln)
      const b = await body(req);
      const user = await openidUser(b.openid_token);
      if (!user || typeof b.pushkey !== "string" || !subs[b.pushkey]) return send(res, 400, { error: "ungueltig" });
      subs[b.pushkey].user = user; saveSubs();
      return send(res, 200, { ok: true });
    }
    if (req.method === "POST" && url === "/push/aktiv") {
      // App meldet: ist gerade offen (sekunden > 0) oder nicht mehr (0)
      const b = await body(req);
      if (typeof b.pushkey !== "string" || !subs[b.pushkey]) return send(res, 400, { error: "ungueltig" });
      const sek = Math.max(0, Math.min(90, Number(b.sekunden) || 0));
      if (sek) aktivBis[b.pushkey] = Date.now() + sek * 1000; else delete aktivBis[b.pushkey];
      return send(res, 200, { ok: true });
    }
    if (req.method === "POST" && url === "/push/ring") {
      const b = await body(req);
      const user = await openidUser(b.openid_token);
      if (!user) return send(res, 403, { error: "nicht erlaubt" });
      if (Date.now() - (letzterRuf[user] || 0) < 20000) return send(res, 429, { error: "zu oft" });
      letzterRuf[user] = Date.now();
      klingeln(user, b).catch(() => {});
      return send(res, 200, { ok: true });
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
