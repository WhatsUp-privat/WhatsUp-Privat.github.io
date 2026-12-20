// WhatsUp: Schriftart waehlbar (pro Geraet, in localStorage)
import 'package:material_ui/material_ui.dart';
import 'package:universal_html/html.dart' as html;

class WhatsUpSchrift {
  static const _key = 'whatsup_schrift';

  /// Name in der App -> Font-Familie
  static const auswahl = <String, String>{
    'Nunito': 'Standard (rund und freundlich)',
    'Roboto': 'Schlicht',
    'Atkinson': 'Besonders gut lesbar',
    'Lora': 'Klassisch',
    'ComicNeue': 'Verspielt',
    'Caveat': 'Handschrift',
  };

  static String get aktuell {
    final s = html.window.localStorage[_key];
    return (s != null && auswahl.containsKey(s)) ? s : 'Nunito';
  }

  static Widget tile(BuildContext context) => ListTile(
        leading: const Icon(Icons.font_download_outlined),
        title: const Text('Schriftart'),
        subtitle: Text(auswahl[aktuell]!),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _waehlen(context),
      );

  static void _waehlen(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ListTile(
                title: Text(
                  'Schriftart wählen',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                ),
                subtitle: Text('Gilt nur auf diesem Handy. Die App lädt danach kurz neu.'),
              ),
              for (final e in auswahl.entries)
                ListTile(
                  title: Text(
                    e.value,
                    style: TextStyle(fontFamily: e.key, fontSize: 18),
                  ),
                  subtitle: Text(
                    'Hallo! Wie geht’s dir? 😊',
                    style: TextStyle(fontFamily: e.key, fontSize: 15),
                  ),
                  trailing: e.key == aktuell
                      ? Icon(Icons.check, color: Theme.of(c).colorScheme.primary)
                      : null,
                  onTap: () {
                    html.window.localStorage[_key] = e.key;
                    Navigator.of(c).pop();
                    html.window.location.reload();
                  },
                ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
