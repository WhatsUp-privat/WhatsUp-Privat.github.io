// WhatsUp: Tastatur bleibt nach dem Senden offen (iPhone/Android im Browser).
// Safari nimmt dem Textfeld beim Antippen des Senden-Knopfs den Fokus und schliesst
// damit die Tastatur. Wir verhindern nur dieses Fokus-Wegnehmen fuer Beruehrungen
// auf dem Senden-Knopf (rechts unten direkt ueber der Tastatur). Flutter bekommt
// den Tipp trotzdem (Pointer-Events), die Nachricht wird also normal gesendet.
(function () {
  function textfeldAktiv() {
    var a = document.activeElement;
    return a && (a.tagName === 'TEXTAREA' || a.tagName === 'INPUT');
  }
  function aufSendenKnopf(x, y) {
    var v = window.visualViewport;
    var unten = v ? v.offsetTop + v.height : window.innerHeight;
    var rechts = v ? v.offsetLeft + v.width : window.innerWidth;
    return x > rechts - 72 && y > unten - 96;
  }
  function halten(e) {
    if (!textfeldAktiv()) return;
    var t = e.touches ? e.touches[0] : e;
    if (!t) return;
    if (aufSendenKnopf(t.clientX, t.clientY)) e.preventDefault();
  }
  document.addEventListener('touchstart', halten, { capture: true, passive: false });
  document.addEventListener('mousedown', halten, true);
})();
