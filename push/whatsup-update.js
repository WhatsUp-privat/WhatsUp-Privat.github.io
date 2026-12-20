// WhatsUp: Hinweis "Neue Version da", sobald release.json eine hoehere Nummer hat.
// Die Nummer wird nur erhoeht, wenn Pat sagt, dass eine Aenderung fertig ist.
(function () {
  "use strict";
  var geladen = null, gezeigt = false;
  function holen() {
    return fetch("/release.json?t=" + Date.now(), { cache: "no-store" })
      .then(function (r) { return r.json(); });
  }
  function liste(r) {
    return Array.isArray(r.neu) ? r.neu.filter(function (x) { return typeof x === "string"; }).slice(0, 12) : [];
  }
  function banner(text, punkte, nurInfo, version) {
    if (gezeigt) return;
    gezeigt = true;
    var d = document.createElement("div");
    d.setAttribute("role", "dialog");
    d.style.cssText = "position:fixed;left:12px;right:12px;top:calc(12px + env(safe-area-inset-top));z-index:2147483647;" +
      "max-width:460px;margin:0 auto;background:#17191e;color:#f1f3f8;border-radius:18px;padding:14px 14px 14px 16px;" +
      "box-shadow:inset 0 1.5px 0 rgba(217,166,80,.85),0 18px 40px rgba(0,0,0,.55);font:700 15px/1.35 Nunito,system-ui,sans-serif;" +
      "display:flex;gap:10px;align-items:center";
    d.style.flexWrap = "wrap";
    var t = document.createElement("div"); t.style.flex = "1"; t.textContent = text;
    if (punkte && punkte.length) {
      var ul = document.createElement("ul");
      ul.style.cssText = "margin:8px 0 0;padding-left:18px;font-weight:600;font-size:14px;color:#c9cedb";
      punkte.forEach(function (p) { var li = document.createElement("li"); li.textContent = p; ul.appendChild(li); });
      t.appendChild(ul);
    }
    d.appendChild(t);
    var b = document.createElement("button");
    b.style.cssText = "flex:none;border:1.5px solid #34507f;background:#2b3c72;color:#f1f3f8;border-radius:12px;padding:10px 12px;font:inherit;font-weight:900";
    b.textContent = nurInfo ? "OK" : "Aktualisieren";
    b.addEventListener("click", function () {
      if (nurInfo) { try { localStorage.setItem("whatsup_version_gesehen", String(version)); } catch (e) {} d.remove(); return; }
      try { localStorage.setItem("whatsup_version_gesehen", String(version)); } catch (e) {}
      b.disabled = true; frischLaden();
    });
    d.appendChild(b);
    var x = document.createElement("button");
    x.style.cssText = "flex:none;border:0;background:none;color:#9aa1b0;font:900 20px/1 system-ui;padding:4px 6px";
    x.textContent = "×"; x.setAttribute("aria-label", "Später");
    x.addEventListener("click", function () { d.remove(); gezeigt = false; geladen = null; });
    d.appendChild(x);
    document.body.appendChild(d);
  }
  // Neueste Version laden: App-Zwischenspeicher weg, Dateien frisch holen, neu starten
  function frischLaden() {
    var swWeg = ("serviceWorker" in navigator) ? navigator.serviceWorker.getRegistrations().then(function (regs) {
      return Promise.all(regs.filter(function (r) { var w = r.active || r.waiting || r.installing; return w && /\/app-sw\.js/.test(w.scriptURL); }).map(function (r) { return r.unregister(); }));
    }).catch(function () {}) : Promise.resolve();
    var leeren = window.caches ? caches.keys().then(function (ks) {
      return Promise.all(ks.filter(function (k) { return k.indexOf("whatsup-app-") === 0; }).map(function (k) { return caches.delete(k); }));
    }).catch(function () {}) : Promise.resolve();
    Promise.all([swWeg, leeren]).then(function () {
      return Promise.all(["/", "/index.html", "/flutter_bootstrap.js", "/main.dart.js"].map(function (u) {
        return fetch(u, { cache: "reload" }).catch(function () {});
      }));
    }).then(function () { location.reload(); });
  }
  function pruefen() {
    holen().then(function (r) {
      if (geladen === null) {
        geladen = window.WHATSUP_RELEASE || r.version;
        // Laeuft noch eine aeltere Version? Dann Hinweis zum Aktualisieren
        if (r.version > geladen) { banner(r.text || "Neue Version von WhatsUp ist da.", liste(r), false, r.version); return; }
        // Nach dem Aktualisieren einmal zeigen, was neu ist
        var gesehen = parseInt(localStorage.getItem("whatsup_version_gesehen") || "0", 10);
        if (!gesehen) { localStorage.setItem("whatsup_version_gesehen", String(r.version)); return; }
        if (r.version > gesehen) banner("Neu in WhatsUp:", liste(r), true, r.version);
        return;
      }
      if (r.version > geladen) banner(r.text || "Neue Version von WhatsUp ist da.", liste(r), false, r.version);
    }).catch(function () {});
  }
  // Alte Flutter-Zwischenspeicher entfernen (nicht den Benachrichtigungs-Dienst unter /push/)
  if ("serviceWorker" in navigator) {
    navigator.serviceWorker.getRegistrations().then(function (regs) {
      var alt = regs.filter(function (r) { var w = r.active || r.waiting || r.installing; return !/\/push\/$/.test(r.scope) && !(w && /\/app-sw\.js/.test(w.scriptURL)); });
      if (!alt.length) return;
      Promise.all(alt.map(function (r) { return r.unregister(); }))
        .then(function () {
          return window.caches ? caches.keys().then(function (ks) {
            return Promise.all(ks.filter(function (k) { return k !== "whatsup-namen"; }).map(function (k) { return caches.delete(k); }));
          }) : null;
        })
        .then(function () {
          if (!sessionStorage.getItem("whatsup_sw_weg")) {
            sessionStorage.setItem("whatsup_sw_weg", "1");
            location.reload();
          }
        });
    });
  }
  // Admin-Geraet (Pat): neue Builds sofort still laden, ohne Hinweis an alle
  function adminBuild() {
    if (localStorage.getItem("whatsup_admin_geraet") !== "1" || !window.WHATSUP_BUILD) return;
    fetch("/build.json?t=" + Date.now(), { cache: "no-store" }).then(function (r) { return r.json(); }).then(function (b) {
      if (!b.build || b.build === window.WHATSUP_BUILD) return;
      if (sessionStorage.getItem("whatsup_build_versucht") === b.build) return;
      sessionStorage.setItem("whatsup_build_versucht", b.build);
      frischLaden();
    }).catch(function () {});
  }
  document.addEventListener("visibilitychange", function () { if (!document.hidden) adminBuild(); });
  adminBuild();
  // App-Zwischenspeicher fuer schnellen Start
  if ("serviceWorker" in navigator) {
    window.addEventListener("load", function () {
      navigator.serviceWorker.register("/app-sw.js", { scope: "/" }).catch(function () {});
    });
  }
  pruefen();
  setInterval(pruefen, 2 * 60 * 1000);
  document.addEventListener("visibilitychange", function () { if (!document.hidden) pruefen(); });
  document.addEventListener("visibilitychange", function () { if (!document.hidden) pruefen(); });
})();
