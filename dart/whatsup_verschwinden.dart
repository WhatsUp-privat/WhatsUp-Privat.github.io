// WhatsUp: selbstloeschende Nachrichten (wie bei Signal/WhatsApp).
// Die Einstellung liegt als Zustand im Chat, damit alle Mitglieder sie sehen.
// Abgelaufene Nachrichten werden sofort ausgeblendet und von der App
// geloescht (redacted), sobald ein Mitglied mit Loeschrecht WhatsUp offen hat.
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:matrix/matrix.dart';

abstract class WhatsUpVerschwinden {
  static const String typ = 'de.whatsup.verschwinden';

  static const Map<int, String> stufen = {
    0: 'Aus',
    3600: '1 Stunde',
    86400: '1 Tag',
    604800: '1 Woche',
    2419200: '4 Wochen',
  };

  static int sekunden(Room room) {
    final v = room.getState(typ)?.content['sekunden'];
    return v is int && v > 0 ? v : 0;
  }

  static bool aktiv(Room room) => sekunden(room) > 0;

  static bool _loeschbar(Event e) =>
      {EventTypes.Message, EventTypes.Sticker, EventTypes.Encrypted,
          EventTypes.Reaction, PollEventContent.startType}.contains(e.type) ||
      e.type.startsWith('org.matrix.msc4075.') ||
      e.type.startsWith('m.rtc.');

  /// Nachricht ist abgelaufen und soll nicht mehr angezeigt werden
  static bool abgelaufen(Event e) {
    final s = sekunden(e.room);
    if (s == 0 || !_loeschbar(e)) return false;
    return DateTime.now().difference(e.originServerTs).inSeconds > s;
  }

  static Timer? _timer;
  static bool _laeuft = false;

  static void start(Client client) {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(minutes: 2), (_) => _aufraeumen(client));
    Timer(const Duration(seconds: 20), () => _aufraeumen(client));
  }

  static Future<void> _aufraeumen(Client client) async {
    if (_laeuft || !client.isLogged()) return;
    _laeuft = true;
    try {
      for (final room in client.rooms) {
        if (room.membership != Membership.join || !aktiv(room)) continue;
        final grenze = DateTime.now().subtract(Duration(seconds: sekunden(room)));
        String? from;
        for (var seite = 0; seite < 5; seite++) {
          final resp = await client.getRoomEvents(
            room.id,
            Direction.b,
            from: from,
            limit: 100,
          );
          for (final raw in resp.chunk) {
            if (raw.originServerTs.isAfter(grenze)) continue;
            if (raw.stateKey != null) continue;
            if (raw.content.isEmpty) continue; // schon geloescht
            if (raw.unsigned?['redacted_because'] != null) continue;
            final eigene = raw.senderId == client.userID;
            if (!eigene && !room.canRedact) continue;
            final ev = Event.fromMatrixEvent(raw, room);
            if (!_loeschbar(ev)) continue;
            try {
              await room.redactEvent(raw.eventId, reason: 'Selbstlöschend');
            } catch (e) {
              Logs().w('[WhatsUp] Löschen fehlgeschlagen', e);
            }
          }
          from = resp.end;
          if (from == null || resp.chunk.isEmpty) break;
        }
      }
    } catch (e, s) {
      Logs().w('[WhatsUp] Aufräumen fehlgeschlagen', e, s);
    } finally {
      _laeuft = false;
    }
  }

  static Widget tile(BuildContext context, Room room) {
    final s = sekunden(room);
    final kannAendern = room.canChangeStateEvent(typ);
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        child: const Icon(Icons.timer_outlined),
      ),
      title: const Text('Selbstlöschende Nachrichten'),
      subtitle: Text(
        s == 0
            ? 'Aus. Nachrichten bleiben gespeichert.'
            : 'Nachrichten verschwinden nach ${stufen[s] ?? '$s Sekunden'}.',
      ),
      onTap: !kannAendern
          ? null
          : () async {
              final wahl = await showModalBottomSheet<int>(
                context: context,
                builder: (c) => SafeArea(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const ListTile(
                        title: Text(
                          'Nachrichten automatisch löschen nach …',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          'Gilt für alle in diesem Chat, auch für ältere Nachrichten.',
                        ),
                      ),
                      for (final e in stufen.entries)
                        ListTile(
                          title: Text(e.value),
                          trailing: e.key == s
                              ? const Icon(Icons.check, color: Color(0xFFD9A650))
                              : null,
                          onTap: () => Navigator.of(c).pop(e.key),
                        ),
                    ],
                  ),
                ),
              );
              if (wahl == null || wahl == s) return;
              try {
                await room.client.setRoomStateWithKey(
                  room.id,
                  typ,
                  '',
                  {'sekunden': wahl},
                );
                _aufraeumen(room.client);
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Konnte nicht gespeichert werden.')),
                  );
                }
              }
            },
    );
  }
}
