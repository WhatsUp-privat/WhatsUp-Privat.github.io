// WhatsUp: meldet das Geraet beim Matrix-Server fuer Benachrichtigungen an.
// Den Push-Schluessel legt push/whatsup-push.js in localStorage ab.
import 'dart:async';
import 'dart:convert';

import 'package:matrix/matrix.dart';
import 'package:universal_html/html.dart' as html;

abstract class WhatsUpPush {
  static const String gateway =
      'https://push.5-75-152-158.sslip.io/_matrix/push/v1/notify';
  static const String _base = 'https://push.5-75-152-158.sslip.io';

  static Future<void> _post(Client client, String path, Map<String, Object?> body) async {
    final r = await client.httpClient.post(
      Uri.parse('$_base$path'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );
    if (r.statusCode != 200) throw Exception('WhatsUp-Push $path: ${r.statusCode}');
  }

  // Dieses Geraet dem eigenen Konto zuordnen, damit Anrufe hier klingeln
  static Future<void> _wer(Client client, String key) async {
    final doneKey = 'whatsup_wer_v1_${client.userID}_${client.deviceID}';
    if (html.window.localStorage[doneKey] == key) return;
    final openId = await client.requestOpenIdToken(client.userID!, {});
    await _post(client, '/push/wer', {
      'pushkey': key,
      'openid_token': openId.accessToken,
    });
    html.window.localStorage[doneKey] = key;
  }

  /// Beim Anrufen: die Handys der Angerufenen klingeln lassen
  static Future<void> ring(Room room, List<String> userIds, {bool video = false}) async {
    try {
      final client = room.client;
      final to = userIds.where((u) => u != client.userID).toList();
      if (to.isEmpty) return;
      final openId = await client.requestOpenIdToken(client.userID!, {});
      final me = await client.fetchOwnProfile();
      await _post(client, '/push/ring', {
        'openid_token': openId.accessToken,
        'room_id': room.id,
        'to': to,
        'name': me.displayName ?? client.userID,
        'video': video,
      });
    } catch (e, s) {
      Logs().w('[WhatsUpPush] Klingeln fehlgeschlagen', e, s);
    }
  }
  static Timer? _timer;
  static bool _busy = false;

  static void start(Client client) {
    _timer?.cancel();
    _check(client);
    _timer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _check(client),
    );
  }

  static int _tick = 0;

  // Chatnamen nur lokal ablegen, damit die Benachrichtigung zeigt, wer schreibt
  static void _namen(Client client) {
    try {
      final map = <String, Object>{};
      for (final room in client.rooms) {
        if (room.membership != Membership.join) continue;
        map[room.id] = {
          'n': room.getLocalizedDisplayname(),
          'g': !room.isDirectChat,
        };
      }
      final j = jsonEncode(map);
      if (html.window.localStorage['whatsup_chatnamen'] != j) {
        html.window.localStorage['whatsup_chatnamen'] = j;
      }
    } catch (_) {}
  }

  static Future<void> _check(Client client) async {
    if (!client.isLogged()) return;
    if (_tick++ % 6 == 0) _namen(client);
    if (_busy) return;
    final key = html.window.localStorage['whatsup_push_id'];
    if (key == null || key.isEmpty) return;
    final doneKey = 'whatsup_pusher_v2_${client.userID}_${client.deviceID}';
    if (html.window.localStorage[doneKey] == key) {
      if (_tick % 12 == 1) {
        _busy = true;
        try {
          await _wer(client, key);
        } catch (e) {
          Logs().w('[WhatsUpPush] Zuordnung fehlgeschlagen', e);
        } finally {
          _busy = false;
        }
      }
      return;
    }
    _busy = true;
    try {
      await client.postPusher(
        Pusher(
          pushkey: key,
          appId: 'de.whatsup.web',
          appDisplayName: 'WhatsUp',
          deviceDisplayName: 'WhatsUp Web',
          lang: 'de',
          data: PusherData(
            url: Uri.parse(gateway),
          ),
          kind: 'http',
        ),
        append: true,
      );
      html.window.localStorage[doneKey] = key;
      Logs().i('[WhatsUpPush] Geraet angemeldet');
    } catch (e, s) {
      Logs().w('[WhatsUpPush] Anmeldung fehlgeschlagen', e, s);
    } finally {
      _busy = false;
    }
  }
}
