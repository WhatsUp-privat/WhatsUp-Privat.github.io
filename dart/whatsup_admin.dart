// WhatsUp: technische Ansichten nur im Admin-Modus (mit PIN) anzeigen.
// Hinweis: Das ist eine Sichtsperre fuer die Oberflaeche, kein Sicherheitsmerkmal.
import 'package:fluffychat/widgets/matrix.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix/matrix.dart';
import 'package:matrix/matrix.dart' as sdk;
import 'package:material_ui/material_ui.dart';
import 'package:universal_html/html.dart' as html;
import 'whatsup_version.dart';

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

  /// Einladungscode: nur auf Pats Geraet gespeichert, nie im Code.
  static Future<String?> inviteCode(BuildContext context) async {
    const key = 'whatsup_invite_code';
    final stored = html.window.localStorage[key];
    if (stored != null && stored.isNotEmpty) return stored;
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
    if (ok != true || code.isEmpty) return null;
    html.window.localStorage[key] = code;
    return code;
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
