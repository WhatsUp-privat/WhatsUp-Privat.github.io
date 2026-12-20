// WhatsUp: Nachricht bearbeiten in einem echten iPhone-/Android-Textfeld
// (das Flutter-Textfeld laesst im Web den Cursor schlecht setzen).
import 'package:universal_html/html.dart' as html;

class WhatsUpEditor {
  static void oeffnen(
    String text, {
    required void Function(String) speichern,
    required void Function() abbrechen,
  }) {
    html.document.getElementById('whatsup-editor')?.remove();
    final huelle = html.DivElement()
      ..id = 'whatsup-editor'
      ..style.cssText =
          'position:fixed;inset:0;z-index:2147483646;background:rgba(0,0,0,.6);'
              'display:flex;align-items:flex-start;justify-content:center;'
              'padding:calc(env(safe-area-inset-top) + 16px) 12px 12px';
    final karte = html.DivElement()
      ..style.cssText =
          'width:100%;max-width:560px;background:#17191e;border-radius:18px;padding:14px;'
              'box-shadow:inset 0 1.5px 0 rgba(217,166,80,.85),0 18px 40px rgba(0,0,0,.55);'
              'font:700 15px/1.35 Nunito,system-ui,sans-serif;color:#f1f3f8';
    final titel = html.DivElement()
      ..text = 'Nachricht bearbeiten'
      ..style.cssText = 'font-weight:900;font-size:17px;margin:2px 4px 10px';
    final feld = html.TextAreaElement()
      ..value = text
      ..rows = 6
      ..style.cssText =
          'width:100%;box-sizing:border-box;background:#0a0b0f;color:#f1f3f8;border:1.5px solid #34507f;'
              'border-radius:12px;padding:12px;font:500 17px/1.4 system-ui,sans-serif;resize:vertical;outline:none';
    final zeile = html.DivElement()
      ..style.cssText = 'display:flex;gap:10px;justify-content:flex-end;margin-top:12px';
    html.ButtonElement knopf(String t, bool haupt) => html.ButtonElement()
      ..text = t
      ..style.cssText = haupt
          ? 'border:1.5px solid #34507f;background:#2b3c72;color:#f1f3f8;border-radius:12px;padding:10px 16px;font:inherit;font-weight:900'
          : 'border:0;background:none;color:#9aa1b0;padding:10px 12px;font:inherit;font-weight:800';
    final nein = knopf('Abbrechen', false);
    final ja = knopf('Speichern', true);
    nein.onClick.listen((_) {
      huelle.remove();
      abbrechen();
    });
    ja.onClick.listen((_) {
      final neu = feld.value ?? '';
      huelle.remove();
      if (neu.trim().isEmpty) {
        abbrechen();
      } else {
        speichern(neu);
      }
    });
    zeile.children.addAll([nein, ja]);
    karte.children.addAll([titel, feld, zeile]);
    huelle.children.add(karte);
    html.document.body!.children.add(huelle);
    feld.focus();
    feld.setSelectionRange(feld.value!.length, feld.value!.length);
  }
}
