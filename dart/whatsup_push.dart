// WhatsUp: meldet das Geraet beim Matrix-Server fuer Benachrichtigungen an.
// Den Push-Schluessel legt push/whatsup-push.js in localStorage ab.
import 'dart:async';

import 'package:matrix/matrix.dart';
import 'package:universal_html/html.dart' as html;

abstract class WhatsUpPush {
  static const String gateway =
      'https://push.5-75-152-158.sslip.io/_matrix/push/v1/notify';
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

  static Future<void> _check(Client client) async {
    if (_busy || !client.isLogged()) return;
    final key = html.window.localStorage['whatsup_push_id'];
    if (key == null || key.isEmpty) return;
    final doneKey = 'whatsup_pusher_${client.userID}_${client.deviceID}';
    if (html.window.localStorage[doneKey] == key) return;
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
            format: 'event_id_only',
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
