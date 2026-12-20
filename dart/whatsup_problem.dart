// WhatsUp: "Problem melden" - schickt eine verschluesselte Nachricht an Pat
import 'package:fluffychat/widgets/matrix.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matrix/matrix.dart';
import 'package:universal_html/html.dart' as html;
import 'whatsup_version.dart';

class WhatsUpProblem {
  static Widget tile(BuildContext context) => ListTile(
        leading: const Icon(Icons.support_agent_outlined),
        title: const Text('Problem melden'),
        subtitle: const Text('Etwas klappt nicht? Schreib es Pat direkt aus der App.'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => melden(context),
      );

  static Future<void> melden(BuildContext context) async {
    final client = Matrix.of(context).client;
    final pat = '@patmo:${client.userID!.domain}';
    final text = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Problem melden'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Beschreib kurz, was passiert ist. Die Nachricht geht '
                'verschlüsselt an Pat, zusammen mit Handy-Typ und App-Version.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: text,
                autofocus: true,
                minLines: 3,
                maxLines: 8,
                decoration: const InputDecoration(
                  hintText: 'z. B. Fotos lassen sich nicht senden …',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(false),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(c).pop(true),
            child: const Text('Senden'),
          ),
        ],
      ),
    );
    if (ok != true || text.text.trim().isEmpty || !context.mounted) return;
    var erfolg = false;
    try {
      final nachricht = '🛠️ Problem gemeldet:\n\n${text.text.trim()}\n\n'
          '— App-Version $buildVersion\n— ${html.window.navigator.userAgent}';
      if (client.userID == pat) {
        erfolg = true;
      } else {
        final roomId = await client.startDirectChat(pat, enableEncryption: true);
        await client.getRoomById(roomId)?.sendTextEvent(nachricht);
        erfolg = true;
      }
    } catch (_) {}
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(erfolg
            ? 'Danke! Pat hat deine Nachricht bekommen.'
            : 'Senden hat nicht geklappt. Bitte schreib Pat direkt im Chat.'),
      ),
    );
  }
}
