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
    final eingabe = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const _ProblemSeite()),
    );
    if (eingabe == null || eingabe.trim().isEmpty || !context.mounted) return;
    var erfolg = false;
    try {
      final nachricht = '🛠️ Problem gemeldet:\n\n${eingabe.trim()}\n\n'
          '— App-Version $buildVersion\n— ${html.window.navigator.userAgent}';
      if (client.userID == pat) {
        erfolg = true;
      } else {
        // Bestehenden Chat mit Pat nehmen (auch wenn er nicht als Direktchat markiert ist)
        Room? room;
        for (final r in client.rooms) {
          if (r.membership != Membership.join) continue;
          if ((r.summary.mJoinedMemberCount ?? 0) > 2) continue;
          if (r.directChatMatrixID == pat ||
              r.getParticipants().any((u) => u.id == pat)) {
            room = r;
            break;
          }
        }
        room ??= client.getRoomById(
          await client.startDirectChat(pat, enableEncryption: true),
        );
        if (room == null) throw Exception('kein Raum');
        await room.sendTextEvent(nachricht);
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

class _ProblemSeite extends StatefulWidget {
  const _ProblemSeite();

  @override
  State<_ProblemSeite> createState() => _ProblemSeiteState();
}

class _ProblemSeiteState extends State<_ProblemSeite> {
  final _text = TextEditingController();

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Problem melden')),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextField(
              controller: _text,
              autofocus: true,
              minLines: 4,
              maxLines: 8,
              decoration: const InputDecoration(
                hintText: 'Was ist passiert? z. B. Fotos lassen sich nicht senden …',
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(_text.text),
              child: const Text('An Pat senden'),
            ),
            const SizedBox(height: 16),
            Text(
              'Die Nachricht geht verschlüsselt an Pat, zusammen mit Handy-Typ und App-Version.',
              style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
}
