// WhatsUp: Verschluesselung ohne Rueckfragen einrichten (wie Signal) und
// Chat-Backup mit eigenem Passwort (wie WhatsApp).
//
// Erstes Geraet: Schluessel werden still erzeugt. Hat die Person ein
// Backup-Passwort gesetzt (Account-Daten "de.whatsup.backup"), fragt ein neues
// Geraet einmal danach und holt damit alle alten Nachrichten zurueck.
// Ohne Passwort startet ein neues Geraet frisch.
import 'package:fluffychat/widgets/matrix.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix/encryption.dart';
import 'package:matrix/matrix.dart';
import 'package:material_ui/material_ui.dart';

const _backupTyp = 'de.whatsup.backup';

bool whatsupBackupGesetzt(Client client) =>
    client.accountData[_backupTyp]?.content['gesetzt'] == true;

class WhatsUpAutoBackup extends StatefulWidget {
  const WhatsUpAutoBackup({super.key});

  @override
  State<WhatsUpAutoBackup> createState() => _WhatsUpAutoBackupState();
}

class _WhatsUpAutoBackupState extends State<WhatsUpAutoBackup> {
  bool _fragen = false;
  bool _laeuft = false;
  String? _fehler;
  final _pw = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  Future<void> _run() async {
    try {
      final client = Matrix.of(context).client;
      final state = await client.getCryptoIdentityState();
      if (!state.initialized) {
        await client.initCryptoIdentity(passphrase: null);
      } else if (!state.connected && whatsupBackupGesetzt(client)) {
        if (mounted) setState(() => _fragen = true);
        return;
      }
    } catch (_) {
      // Nicht schlimm: Chats funktionieren trotzdem.
    }
    _weiter();
  }

  void _weiter() {
    if (mounted) context.go('/rooms');
  }

  Future<void> _wiederherstellen() async {
    final pw = _pw.text.trim();
    if (pw.isEmpty) return;
    setState(() {
      _laeuft = true;
      _fehler = null;
    });
    try {
      final client = Matrix.of(context).client;
      await client.restoreCryptoIdentity(pw);
      // Alte Schluessel im Hintergrund laden
      client.encryption?.keyManager.loadAllKeys().catchError((_) {});
      _weiter();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _laeuft = false;
        _fehler = 'Das Passwort stimmt nicht. Bitte nochmal versuchen.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_fragen) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator.adaptive()),
      );
    }
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.restore, size: 56, color: theme.colorScheme.secondary),
                  const SizedBox(height: 16),
                  const Text(
                    'Chats wiederherstellen',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Gib dein Backup-Passwort ein. Dann sind alle alten Nachrichten auch auf diesem Handy lesbar.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _pw,
                    obscureText: true,
                    autofocus: true,
                    enabled: !_laeuft,
                    onSubmitted: (_) => _wiederherstellen(),
                    decoration: InputDecoration(
                      labelText: 'Backup-Passwort',
                      errorText: _fehler,
                      prefixIcon: const Icon(Icons.lock_outline),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _laeuft ? null : _wiederherstellen,
                    child: _laeuft
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator.adaptive(strokeWidth: 2),
                          )
                        : const Text('Wiederherstellen'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _laeuft ? null : _weiter,
                    child: const Text('Überspringen (ohne alte Nachrichten)'),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Das Passwort kennst nur du. Niemand sonst kann deine Nachrichten lesen, auch nicht der Server.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Eintrag in den Einstellungen: Backup-Passwort festlegen oder aendern.
class WhatsUpBackupTile extends StatefulWidget {
  const WhatsUpBackupTile({super.key});

  @override
  State<WhatsUpBackupTile> createState() => _WhatsUpBackupTileState();
}

class _WhatsUpBackupTileState extends State<WhatsUpBackupTile> {
  @override
  Widget build(BuildContext context) {
    final client = Matrix.of(context).client;
    final aktiv = whatsupBackupGesetzt(client);
    return ListTile(
      leading: const Icon(Icons.backup_outlined),
      title: const Text('Chat-Backup'),
      subtitle: Text(
        aktiv
            ? 'Aktiv. Beim Handywechsel mit deinem Backup-Passwort alles zurückholen.'
            : 'Aus. Tippe hier, damit du beim Handywechsel alte Nachrichten behältst.',
      ),
      trailing: Icon(
        aktiv ? Icons.check_circle : Icons.chevron_right,
        color: aktiv ? const Color(0xFF62D48F) : null,
      ),
      onTap: () => _einrichten(context, client, aktiv),
    );
  }

  Future<void> _einrichten(BuildContext context, Client client, bool aktiv) async {
    final pw1 = TextEditingController();
    final pw2 = TextEditingController();
    String? fehler;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setSt) => AlertDialog(
          title: Text(aktiv ? 'Backup-Passwort ändern' : 'Chat-Backup einrichten'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Lege ein Backup-Passwort fest (mindestens 8 Zeichen). '
                  'Damit holst du auf einem neuen Handy alle alten Nachrichten zurück.\n\n'
                  'Merk es dir gut: Niemand kann es zurücksetzen, auch Pat nicht. '
                  'Ohne Passwort startet ein neues Handy ohne alte Nachrichten.',
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: pw1,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Backup-Passwort'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: pw2,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: 'Passwort wiederholen',
                    errorText: fehler,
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
              onPressed: () {
                if (pw1.text.trim().length < 8) {
                  setSt(() => fehler = 'Mindestens 8 Zeichen.');
                  return;
                }
                if (pw1.text.trim() != pw2.text.trim()) {
                  setSt(() => fehler = 'Die Passwörter sind nicht gleich.');
                  return;
                }
                Navigator.of(c).pop(true);
              },
              child: const Text('Speichern'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    final pw = pw1.text.trim();
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (c) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator.adaptive(),
            SizedBox(width: 16),
            Expanded(child: Text('Backup wird eingerichtet …')),
          ],
        ),
      ),
    );
    var erfolg = false;
    try {
      await client.initCryptoIdentity(passphrase: pw);
      await client.setAccountData(client.userID!, _backupTyp, {'gesetzt': true});
      client.accountData[_backupTyp] =
          BasicEvent(type: _backupTyp, content: {'gesetzt': true});
      erfolg = true;
    } catch (e) {
      Logs().w('WhatsUp Backup', e);
    }
    if (!context.mounted) return;
    Navigator.of(context, rootNavigator: true).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          erfolg
              ? 'Chat-Backup ist aktiv. Deine Nachrichten werden verschlüsselt gesichert.'
              : 'Das hat nicht geklappt. Bitte später nochmal versuchen.',
        ),
      ),
    );
    if (mounted) setState(() {});
  }
}
