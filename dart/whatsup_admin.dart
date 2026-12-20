// WhatsUp: technische Ansichten nur im Admin-Modus (mit PIN) anzeigen.
// Hinweis: Das ist eine Sichtsperre fuer die Oberflaeche, kein Sicherheitsmerkmal.
import 'dart:convert';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix/matrix.dart';
import 'package:matrix/matrix.dart' as sdk;
import 'package:material_ui/material_ui.dart';
import 'package:universal_html/html.dart' as html;
import 'whatsup_version.dart';
import 'whatsup_problem.dart';

abstract class WhatsUpAdmin {
  static const Set<String> admins = {'@patmo:5-222-12-174.sslip.io'};
  static const bool showOriginal = false;
  static final ValueNotifier<bool> mode = ValueNotifier(false);
  static const String _pinKey = 'whatsup_admin_pin';

  /// Konto ist Admin (sieht die einfachen Schalter).
  static bool isAdmin(BuildContext context) =>
      admins.contains(Matrix.of(context).client.userID);

  /// Admin hat den Admin-Modus mit PIN entsperrt (sieht Technik).
  static bool isAdminMode(BuildContext context) =>
      isAdmin(context) && mode.value;

  /// Der technische Admin-Raum des Servers (#admins:...).
  static bool isServerAdminRoom(Room room) =>
      room.canonicalAlias.startsWith('#admins:') ||
      room.getLocalizedDisplayname().endsWith('Admin Room');

  /// Unsichtbarer gemeinsamer Raum: damit findet jeder jeden per Name.
  static bool isDirectoryRoom(Room room) =>
      room.canonicalAlias.startsWith('#alle:');

  /// Kennt man diese Person schon? (gemeinsamer Chat ausser dem Verzeichnis, oder Pat)
  static bool bekannt(Client client, String userId) {
    if (admins.contains(userId)) return true;
    for (final r in client.rooms) {
      if (isDirectoryRoom(r) || r.membership != Membership.join) continue;
      if (r.directChatMatrixID == userId) return true;
      if (r.getParticipants().any((u) => u.id == userId)) return true;
    }
    return false;
  }

  /// Liste der Leute (Neuer-Chat-Seite): Pat sieht alle, die anderen nur ihre Kontakte.
  static Widget alleListe(BuildContext context) {
    final client = Matrix.of(context).client;
    final alle = isAdmin(context);
    Room? verzeichnis;
    for (final r in client.rooms) {
      if (isDirectoryRoom(r)) verzeichnis = r;
    }
    if (verzeichnis == null) return const SizedBox.shrink();
    final raum = verzeichnis;
    return FutureBuilder<List<User>>(
      future: raum.requestParticipants(),
      builder: (context, snap) {
        final leute = (snap.data ?? [])
            .where((u) => u.id != client.userID && u.membership == Membership.join)
            .where((u) => alle || bekannt(client, u.id))
            .toList()
          ..sort((a, b) => a.calcDisplayname().toLowerCase().compareTo(b.calcDisplayname().toLowerCase()));
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 4),
              child: Text(
                alle ? 'Alle bei WhatsUp' : 'Deine Kontakte',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.secondary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (snap.connectionState != ConnectionState.done)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator.adaptive()),
              )
            else if (leute.isEmpty)
              const ListTile(
                title: Text(alle
                    ? 'Noch niemand außer dir. Lade Freunde ein!'
                    : 'Noch keine Kontakte. Wer dir seinen WhatsUp-Link oder QR-Code schickt, erscheint hier.'),
              ),
            for (final u in leute)
              ListTile(
                leading: Avatar(mxContent: u.avatarUrl, name: u.calcDisplayname()),
                title: Text(u.calcDisplayname()),
                subtitle: Text(u.id.split(':').first.replaceFirst('@', '')),
                onTap: () async {
                  final id = await client.startDirectChat(u.id, enableEncryption: true);
                  if (context.mounted) context.go('/rooms/$id');
                },
              ),
          ],
        );
      },
    );
  }

  static bool _joining = false;
  static Future<void> joinDirectory(Client client) async {
    if (_joining) return;
    _joining = true;
    try {
      final domain = client.userID?.split(':').last;
      if (domain == null) return;
      final alias = '#alle:$domain';
      if (client.rooms.any((r) => r.canonicalAlias == alias)) return;
      try {
        await client.joinRoom(alias);
      } catch (_) {
        await client.createRoom(
          roomAliasName: 'alle',
          name: 'WhatsUp Verzeichnis',
          preset: sdk.CreateRoomPreset.publicChat,
          visibility: sdk.Visibility.public,
        );
      }
    } catch (_) {
      // naechster Start versucht es erneut
    } finally {
      _joining = false;
    }
  }

  /// In der Chatliste ausblenden, ausser im Admin-Modus.
  static bool hideInList(BuildContext context, Room room) =>
      isDirectoryRoom(room) ||
      (isServerAdminRoom(room) && !isAdminMode(context));

  /// "?"-Knopf, der die Hilfe an der passenden Stelle oeffnet.
  static Widget helpButton(String abschnitt) => IconButton(
        icon: const Icon(Icons.help_outline),
        tooltip: 'Hilfe',
        onPressed: () => html.window.location.href = '/hilfe/#$abschnitt',
      );

  /// Einfache Benachrichtigungs-Schalter fuer alle: (Titel, Erklaerung).
  static const Map<String, (String, String)> _einfacheRegeln = {
    '.m.rule.master': ('Alles stummschalten',
        'Wenn an, bekommst du gar keine Hinweise mehr.'),
    '.m.rule.encrypted_room_one_to_one':
        ('Einzelchats', 'Hinweis bei neuen Nachrichten von einer Person.'),
    '.m.rule.encrypted':
        ('Gruppen', 'Hinweis bei neuen Nachrichten in Gruppen.'),
    '.m.rule.call': ('Anrufe', 'Hinweis, wenn dich jemand anruft.'),
    '.m.rule.is_user_mention':
        ('Erwähnungen', 'Hinweis, wenn dich jemand mit @ erwähnt.'),
    '.m.rule.invite_for_me':
        ('Einladungen', 'Hinweis, wenn dich jemand in eine Gruppe einlädt.'),
  };

  static bool showRule(BuildContext context, String ruleId) =>
      isAdminMode(context) || _einfacheRegeln.containsKey(ruleId);

  static String? ruleTitle(BuildContext context, String ruleId) =>
      isAdminMode(context) ? null : _einfacheRegeln[ruleId]?.$1;

  static String ruleHelp(String ruleId) => _einfacheRegeln[ruleId]?.$2 ?? '';

  /// Link "?chat=@name:server" oeffnet direkt den Chat mit dieser Person.
  static bool _linkDone = false;
  static Future<void> openChatFromLink(BuildContext context) async {
    if (_linkDone) return;
    _linkDone = true;
    final loc = html.window.location;
    final who = Uri.parse(loc.href).queryParameters['chat'];
    if (who == null || !RegExp(r'^@[^:]+:.+$').hasMatch(who)) return;
    html.window.history.replaceState(null, '', '/${loc.hash}');
    final client = Matrix.of(context).client;
    if (who == client.userID) return;
    try {
      final roomId = await client.startDirectChat(who, enableEncryption: true);
      if (context.mounted) context.go('/rooms/$roomId');
    } catch (_) {}
  }

  /// Link zum Weitergeben: fuehrt direkt in den Chat mit mir.
  static String chatLink(String userId) =>
      'https://whatsup-privat.github.io/einladung/?von=${Uri.encodeComponent(userId)}';

  static Widget versionTile() => const Padding(
        padding: EdgeInsets.symmetric(vertical: 4),
        child: Center(
          child: Text(
            'WhatsUp-Version $buildVersion',
            style: TextStyle(fontSize: 11, color: Color(0xFF9AA1B0)),
          ),
        ),
      );

  /// Online-Status verbergen (in den Einstellungen umschaltbar)
  static bool get hidden =>
      html.window.localStorage['whatsup_unsichtbar'] == '1';

  static bool _sichtListener = false;

  static void applyPresence(Client client) {
    WhatsUpProblem.adminStart(client);
    if (client.userID?.localpart == 'patmo') {
      html.window.localStorage['whatsup_admin_geraet'] = '1';
    }
    // Beim Verlassen der App sofort "offline" melden (iOS friert die App sonst
    // ein und der Server zeigt noch lange "Online").
    if (!_sichtListener) {
      _sichtListener = true;
      html.document.onVisibilityChange.listen((_) {
        final id = client.userID;
        if (id == null) return;
        final weg = html.document.hidden == true;
        if (weg) {
          client.syncPresence = sdk.PresenceType.offline;
          client.setPresence(id, sdk.PresenceType.offline).catchError((_) {});
        } else if (!hidden) {
          client.syncPresence = null;
          client.setPresence(id, sdk.PresenceType.online).catchError((_) {});
        }
      });
      html.window.addEventListener('pagehide', (_) {
        final id = client.userID;
        if (id == null) return;
        client.setPresence(id, sdk.PresenceType.offline).catchError((_) {});
      });
    }
    if (!hidden) return;
    client.syncPresence = sdk.PresenceType.offline;
    final id = client.userID;
    if (id != null) {
      client.setPresence(id, sdk.PresenceType.offline).catchError((_) {});
    }
  }

  /// App-Sperre mit Face ID (Logik in push/whatsup-faceid.js)
  static Widget faceIdTile(BuildContext context) => StatefulBuilder(
        builder: (context, setState) {
          final an = (html.window.localStorage['whatsup_faceid'] ?? '').isNotEmpty;
          final minuten = int.tryParse(
                html.window.localStorage['whatsup_faceid_minuten'] ?? '',
              ) ??
              1;
          const stufen = {
            0: 'Sofort',
            1: 'Nach 1 Minute',
            15: 'Nach 15 Minuten',
            60: 'Nach 1 Stunde',
            240: 'Nach 4 Stunden',
          };
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
          SwitchListTile.adaptive(
            secondary: const Icon(Icons.face_outlined),
            title: const Text('Mit Face ID / Fingerabdruck sperren'),
            subtitle: const Text(
              'WhatsUp fragt beim Öffnen nach Face ID, Fingerabdruck oder Handy-Code.',
            ),
            value: an,
            onChanged: (ein) {
              html.window.on['whatsup-faceid-geaendert'].first.then((_) {
                if (context.mounted) setState(() {});
              });
              html.window.dispatchEvent(
                html.Event(ein ? 'whatsup-faceid-ein' : 'whatsup-faceid-aus'),
              );
            },
          ),
          if (an)
            ListTile(
              leading: const Icon(Icons.timer_outlined),
              title: const Text('Sperren, wenn WhatsUp zu war'),
              subtitle: Text(stufen[minuten] ?? 'Nach $minuten Minuten'),
              onTap: () async {
                final wahl = await showModalBottomSheet<int>(
                  context: context,
                  builder: (c) => SafeArea(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final e in stufen.entries)
                          ListTile(
                            title: Text(e.value),
                            trailing: e.key == minuten
                                ? const Icon(Icons.check)
                                : null,
                            onTap: () => Navigator.of(c).pop(e.key),
                          ),
                      ],
                    ),
                  ),
                );
                if (wahl == null) return;
                html.window.localStorage['whatsup_faceid_minuten'] = '$wahl';
                if (context.mounted) setState(() {});
              },
            ),
            ],
          );
        },
      );

  static Widget onlineTile(BuildContext context) => StatefulBuilder(
        builder: (context, setState) => SwitchListTile.adaptive(
          title: const Text('Online-Status zeigen'),
          subtitle: const Text(
            'Wenn aus, sehen andere nicht, ob und wann du online bist.',
          ),
          value: !hidden,
          onChanged: (zeigen) {
            html.window.localStorage['whatsup_unsichtbar'] = zeigen ? '0' : '1';
            final client = Matrix.of(context).client;
            client.syncPresence = zeigen ? null : sdk.PresenceType.offline;
            final id = client.userID;
            if (id != null) {
              client
                  .setPresence(
                    id,
                    zeigen
                        ? sdk.PresenceType.online
                        : sdk.PresenceType.offline,
                  )
                  .catchError((_) {});
            }
            setState(() {});
          },
        ),
      );

  /// Zwei gruene Haken, sobald jemand anderes die Nachricht gelesen hat.
  static bool readByOthers(Event event) {
    final rs = event.room.receiptState;
    final ts = event.originServerTs.millisecondsSinceEpoch;
    final me = event.room.client.userID;
    for (final m in [rs.global.otherUsers, rs.mainThread?.otherUsers]) {
      if (m == null) continue;
      for (final e in m.entries) {
        if (e.key != me && e.value.ts >= ts) return true;
      }
    }
    return false;
  }

  static Widget ticks(BuildContext context, Event event) => StreamBuilder(
        stream: event.room.client.onSync.stream.where(
          (u) =>
              u.rooms?.join?[event.room.id]?.ephemeral?.any(
                (e) => e.type == 'm.receipt',
              ) ??
              false,
        ),
        builder: (context, _) => _ticks(event),
      );

  static Widget _ticks(Event event) {
    final gelesen = readByOthers(event);
    return Padding(
      padding: const EdgeInsets.only(left: 3),
      child: Icon(
        gelesen ? Icons.done_all : Icons.done,
        size: 15,
        color: gelesen ? const Color(0xFF62D48F) : const Color(0xFF9AA1B0),
      ),
    );
  }

  static Widget settingsTile(BuildContext context) {
    if (!isAdmin(context)) return const SizedBox.shrink();
    return ValueListenableBuilder<bool>(
      valueListenable: mode,
      builder: (context, on, _) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SwitchListTile.adaptive(
            secondary: const Icon(Icons.admin_panel_settings_outlined),
            title: const Text('Admin-Modus'),
            subtitle: Text(
              on ? 'Technische Ansichten sind sichtbar' : 'Mit PIN entsperren',
            ),
            value: on,
            onChanged: (v) async {
              if (!v) {
                mode.value = false;
                return;
              }
              final ok = await _askPin(context);
              if (ok) {
                mode.value = true;
              } else if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Falsche PIN')),
                );
              }
            },
          ),
          if (on)
            ListTile(
              leading: const Icon(Icons.dns_outlined),
              title: const Text('Server-Infos'),
              onTap: () => context.go('/rooms/settings/homeserver'),
            ),
          if (on)
            for (final room in Matrix.of(context).client.rooms
                .where(isServerAdminRoom))
              ListTile(
                leading: const Icon(Icons.terminal_outlined),
                title: const Text('Admin-Raum öffnen'),
                onTap: () => context.go('/rooms/${room.id}'),
              ),
        ],
      ),
    );
  }

  /// Einmal-Code: neuer Einladungscode, der nur fuer EINE Anmeldung gilt
  /// (7 Tage lang). Braucht Server-Admin-Rechte (nur Pat).
  static String einmalFehler = '';
  static Future<String?> einmalCode(Client client) async {
    einmalFehler = '';
    try {
      final r = await client.httpClient.post(
        client.homeserver!.resolve('/_synapse/admin/v1/registration_tokens/new'),
        headers: {
          'Authorization': 'Bearer ${client.accessToken}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'uses_allowed': 1,
          'expiry_time': DateTime.now().add(const Duration(days: 7)).millisecondsSinceEpoch,
        }),
      );
      if (r.statusCode != 200) {
        Logs().w('WhatsUp Einmal-Code', '${r.statusCode} ${r.body}');
        einmalFehler = '${r.statusCode} ${r.body.length > 120 ? r.body.substring(0, 120) : r.body}';
        return null;
      }
      final t = (jsonDecode(r.body) as Map)['token'];
      return t is String ? t : null;
    } catch (e) {
      Logs().w('WhatsUp Einmal-Code', e);
      einmalFehler = '$e';
      return null;
    }
  }

  /// Einladungscode: nur auf Pats Geraet gespeichert, nie im Code.
  static Future<String?> inviteCode(BuildContext context) async {
    const key = 'whatsup_invite_code';
    final stored = html.window.localStorage[key];
    if (stored != null && stored.isNotEmpty) {
      if (await _codeGueltig(context, stored) != false) return stored;
      html.window.localStorage.remove(key);
    }
    if (!context.mounted) return null;
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Einladungscode'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(
            hintText: 'Code einmalig eingeben',
          ),
          onSubmitted: (_) => Navigator.of(c).pop(true),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(false),
            child: const Text('Abbrechen'),
          ),
          TextButton(
            onPressed: () => Navigator.of(c).pop(true),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    final code = ctrl.text.trim();
    if (ok != true || code.isEmpty || !context.mounted) return null;
    if (await _codeGueltig(context, code) == false) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Dieser Einladungscode stimmt nicht. Bitte nochmal.'),
        ));
      }
      return null;
    }
    html.window.localStorage[key] = code;
    return code;
  }

  /// Fragt den Server, ob der Code stimmt (null = unbekannt).
  static Future<bool?> _codeGueltig(BuildContext context, String code) async {
    try {
      final client = Matrix.of(context).client;
      final r = await client.httpClient.get(client.homeserver!.resolve(
        '/_matrix/client/v1/register/m.login.registration_token/validity?token=${Uri.encodeComponent(code)}',
      ));
      if (r.statusCode != 200) return null;
      return r.body.contains('true');
    } catch (_) {
      return null;
    }
  }

  static Future<bool> _askPin(BuildContext context) async {
    final stored = html.window.localStorage[_pinKey];
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(
          stored == null ? 'Admin-PIN festlegen' : 'Admin-PIN eingeben',
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          obscureText: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            hintText: stored == null ? 'Mindestens 4 Ziffern' : 'PIN',
          ),
          onSubmitted: (_) => Navigator.of(c).pop(true),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(false),
            child: const Text('Abbrechen'),
          ),
          TextButton(
            onPressed: () => Navigator.of(c).pop(true),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    final pin = ctrl.text.trim();
    if (ok != true || pin.length < 4) return false;
    if (stored == null) {
      html.window.localStorage[_pinKey] = pin;
      return true;
    }
    return stored == pin;
  }
}
