// WhatsUp: Knopf "Benachrichtigungen aktivieren" und Anmeldung beim Push-Dienst.
// Die App (Dart) liest danach localStorage.whatsup_push_id und meldet das Geraet beim Server an.
(function () {
  "use strict";
  var GATEWAY = "https://push.5-75-152-158.sslip.io";
  var ls = window.localStorage;
  var ios = /iPhone|iPad|iPod/.test(navigator.userAgent) || (navigator.platform === "MacIntel" && navigator.maxTouchPoints > 1);
  var standalone = window.navigator.standalone === true || window.matchMedia("(display-mode: standalone)").matches;
  var kannPush = "serviceWorker" in navigator && "PushManager" in window && "Notification" in window;

  function b64(s) {
    var pad = "=".repeat((4 - (s.length % 4)) % 4);
    var raw = atob((s + pad).replace(/-/g, "+").replace(/_/g, "/"));
    var out = new Uint8Array(raw.length);
    for (var i = 0; i < raw.length; i++) out[i] = raw.charCodeAt(i);
    return out;
  }
  function aktiv(reg) {
    if (reg.active) return Promise.resolve(reg);
    return new Promise(function (ok) {
      var sw = reg.installing || reg.waiting;
      sw.addEventListener("statechange", function () { if (sw.state === "activated") ok(reg); });
    });
  }
  function anmelden() {
    return navigator.serviceWorker.register("/push/sw.js", { scope: "/push/" })
      .then(aktiv)
      .then(function (reg) {
        return reg.pushManager.getSubscription().then(function (sub) {
          if (sub) return sub;
          return fetch(GATEWAY + "/push/vapid").then(function (r) { return r.json(); }).then(function (v) {
            return reg.pushManager.subscribe({ userVisibleOnly: true, applicationServerKey: b64(v.publicKey) });
          });
        });
      })
      .then(function (sub) {
        return fetch(GATEWAY + "/push/register", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ subscription: sub.toJSON() }),
        });
      })
      .then(function (r) { return r.json(); })
      .then(function (j) { if (!j.pushkey) throw new Error("kein Schluessel"); ls.setItem("whatsup_push_id", j.pushkey); });
  }

  var css = "position:fixed;left:12px;right:12px;bottom:calc(14px + env(safe-area-inset-bottom));z-index:2147483647;" +
    "max-width:460px;margin:0 auto;background:#17191e;color:#f1f3f8;border-radius:18px;padding:14px 14px 14px 16px;" +
    "box-shadow:inset 0 1.5px 0 rgba(217,166,80,.85),0 18px 40px rgba(0,0,0,.55);font:700 15px/1.35 Nunito,system-ui,sans-serif;" +
    "display:flex;gap:10px;align-items:center";
  var btnCss = "flex:none;border:1.5px solid #34507f;background:#2b3c72;color:#f1f3f8;border-radius:12px;padding:10px 12px;font:inherit;font-weight:900";
  var xCss = "flex:none;border:0;background:none;color:#9aa1b0;font:900 20px/1 system-ui;padding:4px 6px";

  function banner(text, knopf, aktion) {
    var d = document.createElement("div");
    d.setAttribute("role", "dialog");
    d.style.cssText = css;
    var t = document.createElement("div"); t.style.flex = "1"; t.textContent = text; d.appendChild(t);
    if (knopf) {
      var b = document.createElement("button"); b.style.cssText = btnCss; b.textContent = knopf;
      b.addEventListener("click", function () { aktion(d, t, b); }); d.appendChild(b);
    }
    var x = document.createElement("button"); x.style.cssText = xCss; x.textContent = "×"; x.setAttribute("aria-label", "Schliessen");
    x.addEventListener("click", function () { ls.setItem("whatsup_push_spaeter", String(Date.now())); d.remove(); });
    d.appendChild(x);
    document.body.appendChild(d);
  }

  function start() {
    var spaeter = Number(ls.getItem("whatsup_push_spaeter") || 0);
    var pause = Date.now() - spaeter < 3 * 24 * 3600 * 1000;
    if (!kannPush) {
      if (ios && !standalone && !pause)
        banner("Für Benachrichtigungen: unten auf Teilen tippen, dann „Zum Home-Bildschirm“. Danach WhatsUp über das neue Symbol öffnen.");
      return;
    }
    if (Notification.permission === "granted") { anmelden().catch(function (e) { console.log("WhatsUp-Push", e); }); return; }
    if (Notification.permission === "denied" || pause) return;
    banner("Benachrichtigungen einschalten, damit du neue Nachrichten sofort siehst?", "Einschalten", function (d, t, b) {
      b.disabled = true;
      Notification.requestPermission().then(function (p) {
        if (p !== "granted") { t.textContent = "Nicht erlaubt. Du kannst das später in den Einstellungen ändern."; return; }
        t.textContent = "Wird eingerichtet …";
        return anmelden().then(function () {
          t.textContent = "Benachrichtigungen sind an ✓"; b.remove();
          setTimeout(function () { d.remove(); }, 2500);
        });
      }).catch(function (e) { console.log("WhatsUp-Push", e); t.textContent = "Das hat nicht geklappt. Bitte später erneut versuchen."; b.disabled = false; });
    });
  }
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", function () { setTimeout(start, 2500); });
  else setTimeout(start, 2500);

  // Zahl am App-Symbol loeschen, sobald WhatsUp offen ist
  function abzeichenWeg() {
    if (document.hidden) return;
    try { if (navigator.clearAppBadge) navigator.clearAppBadge(); } catch (e) {}
    if ("serviceWorker" in navigator) {
      navigator.serviceWorker.getRegistration("/push/").then(function (reg) {
        // Benachrichtigungs-Dienst auf neuesten Stand bringen (iOS prueft das sonst nie)
        if (reg) { try { reg.update().catch(function () {}); } catch (e) {} }
        if (reg && reg.getNotifications) reg.getNotifications().then(function (ns) { ns.forEach(function (n) { n.close(); }); });
      }).catch(function () {});
    }
  }
  abzeichenWeg();
  document.addEventListener("visibilitychange", abzeichenWeg);

  // Chatnamen fuer Benachrichtigungen bereitstellen (bleiben nur auf diesem Geraet)
  var letzteNamen = "";
  function namenAblegen() {
    try {
      var j = localStorage.getItem("whatsup_chatnamen") || "";
      if (!j || j === letzteNamen || !window.caches) return;
      letzteNamen = j;
      caches.open("whatsup-namen").then(function (c) {
        return c.put("/push/chatnamen.json", new Response(j, { headers: { "Content-Type": "application/json" } }));
      }).catch(function () {});
    } catch (e) {}
  }
  setInterval(namenAblegen, 10000);
  setTimeout(namenAblegen, 4000);
  // Solange WhatsUp offen ist, keine Mitteilungen (der Push-Dienst wird informiert)
  function meldeAktiv(sek) {
    var id = ls.getItem("whatsup_push_id");
    if (!id) return;
    var daten = JSON.stringify({ pushkey: id, sekunden: sek });
    if (!sek && navigator.sendBeacon) {
      navigator.sendBeacon(GATEWAY + "/push/aktiv", new Blob([daten], { type: "text/plain" }));
      return;
    }
    fetch(GATEWAY + "/push/aktiv", { method: "POST", headers: { "Content-Type": "text/plain" }, body: daten, keepalive: true }).catch(function () {});
  }
  function sichtbar() { return document.visibilityState === "visible"; }
  document.addEventListener("visibilitychange", function () { meldeAktiv(sichtbar() ? 60 : 0); });
  window.addEventListener("pagehide", function () { meldeAktiv(0); });
  setInterval(function () { if (sichtbar()) meldeAktiv(60); }, 30000);
  if (sichtbar()) setTimeout(function () { meldeAktiv(60); }, 2000);
})();
