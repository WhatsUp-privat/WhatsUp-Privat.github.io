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

  static const _raumKey = 'de.whatsup.problemraum';
  static const _ordner = 'u.🛠️ Probleme';
  static String _pat(Client c) => '@patmo:${c.userID!.domain}';

  /// Eigener Problem-Chat pro Person ("🛠️ Problem: Name"), verschluesselt.
  static Future<Room> _raum(Client client) async {
    final pat = _pat(client);
    final alt = client.accountData[_raumKey]?.content['room_id'];
    if (alt is String) {
      final r = client.getRoomById(alt);
      if (r != null && r.membership == Membership.join) return r;
    }
    final profil = await client.fetchOwnProfile();
    final name = profil.displayName ?? client.userID!.localpart ?? 'Unbekannt';
    final roomId = await client.createRoom(
      invite: [pat],
      name: '🛠️ Problem: $name',
      topic: 'Problem-Meldungen an Pat',
      preset: CreateRoomPreset.privateChat,
      initialState: [
        StateEvent(
          type: EventTypes.Encryption,
          stateKey: '',
          content: {'algorithm': AlgorithmTypes.megolmV1AesSha2},
        ),
      ],
    );
    await client.setAccountData(client.userID!, _raumKey, {'room_id': roomId});
    if (client.getRoomById(roomId) == null) {
      await client.waitForRoomInSync(roomId, join: true);
    }
    return client.getRoomById(roomId)!;
  }

  /// Schickt eine Meldung in den Problem-Chat. true = geklappt.
  static Future<bool> senden(Client client, String nachricht) async {
    try {
      if (client.userID == _pat(client)) return true;
      final raum = await _raum(client);
      if (!raum.tags.containsKey(_ordner)) {
        await raum.addTag(_ordner).catchError((_) {});
      }
      await raum.sendTextEvent(nachricht);
      return true;
    } catch (e) {
      Logs().w('WhatsUp Problem', e);
      return false;
    }
  }

  /// Nur bei Pat: Problem-Chats automatisch annehmen und in Ordner "Probleme" legen.
  static bool _laeuft = false;
  static void adminStart(Client client) {
    if (_laeuft || client.userID != _pat(client)) return;
    _laeuft = true;
    client.onSync.stream.listen((_) => _pruefen(client));
    _pruefen(client);
  }

  static Future<void> _pruefen(Client client) async {
    for (final r in client.rooms.toList()) {
      if (!(r.name.startsWith('🛠️ Problem'))) continue;
      try {
        if (r.membership == Membership.invite) {
          await r.join();
        } else if (r.membership == Membership.join && !r.tags.containsKey(_ordner)) {
          await r.addTag(_ordner);
        }
      } catch (_) {}
    }
  }

  static Future<void> melden(BuildContext context) async {
    final client = Matrix.of(context).client;
    final eingabe = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const _ProblemSeite()),
    );
    if (eingabe == null || eingabe.trim().isEmpty || !context.mounted) return;
    final erfolg = await senden(
      client,
      '🛠️ Problem gemeldet:\n\n${eingabe.trim()}\n\n'
      '— App-Version $buildVersion\n— ${html.window.navigator.userAgent}',
    );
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
