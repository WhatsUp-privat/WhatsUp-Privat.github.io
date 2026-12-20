// WhatsUp: App-Sperre mit Face ID / Touch ID (ueber das Passkey-System des Handys).
// Es wird nichts an einen Server geschickt: das Handy prueft das Gesicht selbst,
// die App merkt sich nur die Kennung des angelegten Schluessels.
(function () {
  var KEY = "whatsup_faceid";
  // Nach wie vielen Minuten im Hintergrund wieder sperren (jeder stellt das selbst ein)
  function sperreNachMs() {
    var m = parseInt(localStorage.getItem("whatsup_faceid_minuten") || "1", 10);
    return (isNaN(m) ? 1 : m) * 60 * 1000;
  }
  var weg = 0;
  var overlay = null;

  function b64(buf) {
    var s = ""; var a = new Uint8Array(buf);
    for (var i = 0; i < a.length; i++) s += String.fromCharCode(a[i]);
    return btoa(s).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
  }
  function unb64(s) {
    s = s.replace(/-/g, "+").replace(/_/g, "/"); while (s.length % 4) s += "=";
    var r = atob(s); var a = new Uint8Array(r.length);
    for (var i = 0; i < r.length; i++) a[i] = r.charCodeAt(i);
    return a;
  }
  function zufall() { var a = new Uint8Array(32); crypto.getRandomValues(a); return a; }

  function einschalten() {
    if (!window.PublicKeyCredential) { alert("Dieses Gerät unterstützt die Sperre im Browser nicht."); return; }
    navigator.credentials.create({ publicKey: {
      challenge: zufall(),
      rp: { name: "WhatsUp" },
      user: { id: zufall().slice(0, 16), name: "WhatsUp-Sperre", displayName: "WhatsUp-Sperre" },
      pubKeyCredParams: [{ type: "public-key", alg: -7 }, { type: "public-key", alg: -257 }],
      authenticatorSelection: { authenticatorAttachment: "platform", userVerification: "required", residentKey: "discouraged" },
      timeout: 60000,
    } }).then(function (c) {
      localStorage.setItem(KEY, b64(c.rawId));
      window.dispatchEvent(new Event("whatsup-faceid-geaendert"));
    }).catch(function () {
      window.dispatchEvent(new Event("whatsup-faceid-geaendert"));
    });
  }
  function ausschalten() {
    localStorage.removeItem(KEY);
    window.dispatchEvent(new Event("whatsup-faceid-geaendert"));
  }
  window.addEventListener("whatsup-faceid-ein", einschalten);
  window.addEventListener("whatsup-faceid-aus", ausschalten);

  function entsperren() {
    var id = localStorage.getItem(KEY);
    if (!id) return frei();
    navigator.credentials.get({ publicKey: {
      challenge: zufall(),
      allowCredentials: [{ type: "public-key", id: unb64(id) }],
      userVerification: "required",
      timeout: 60000,
    } }).then(frei).catch(function () {
      var t = document.getElementById("whatsup-sperre-text");
      if (t) t.textContent = "Nicht erkannt. Bitte nochmal tippen.";
    });
  }
  function frei() { if (overlay) { overlay.remove(); overlay = null; } }
  function sperren() {
    if (overlay || !localStorage.getItem(KEY)) return;
    overlay = document.createElement("div");
    overlay.style.cssText = "position:fixed;inset:0;z-index:2147483647;background:#0a0b0f;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:22px;font-family:Nunito,system-ui,sans-serif;color:#f1f3f8";
    overlay.innerHTML =
      '<img src="/branding/icon-192.png" alt="" style="width:84px;height:84px;border-radius:20px">' +
      '<div style="font-size:20px;font-weight:800">WhatsUp ist gesperrt</div>' +
      '<div id="whatsup-sperre-text" style="font-size:14px;color:#9aa1b0">Tippe zum Entsperren (Face ID oder Fingerabdruck).</div>' +
      '<button style="padding:14px 28px;border-radius:16px;border:1.5px solid #d9a650;background:#17191e;color:#f1f3f8;font:800 16px Nunito,system-ui,sans-serif">Entsperren</button>';
    overlay.querySelector("button").addEventListener("click", entsperren);
    document.body.appendChild(overlay);
  }

  document.addEventListener("visibilitychange", function () {
    if (document.hidden) weg = Date.now();
    else if (weg && Date.now() - weg >= sperreNachMs()) sperren();
  });
  if (document.body) sperren();
  else document.addEventListener("DOMContentLoaded", sperren);
})();
