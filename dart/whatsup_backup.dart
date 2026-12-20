// WhatsUp: Verschluesselung ohne Rueckfragen einrichten (wie Signal).
// Erstes Geraet: Schluessel werden still erzeugt. Weitere Geraete: keine
// Abfrage, das Geraet startet frisch (alte Nachrichten bleiben auf dem alten).
import 'package:fluffychat/widgets/matrix.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix/encryption.dart';
import 'package:matrix/matrix.dart';
import 'package:material_ui/material_ui.dart';

class WhatsUpAutoBackup extends StatefulWidget {
  const WhatsUpAutoBackup({super.key});

  @override
  State<WhatsUpAutoBackup> createState() => _WhatsUpAutoBackupState();
}

class _WhatsUpAutoBackupState extends State<WhatsUpAutoBackup> {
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
      }
    } catch (_) {
      // Nicht schlimm: Chats funktionieren trotzdem.
    }
    if (mounted) context.go('/rooms');
  }

  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Center(child: CircularProgressIndicator.adaptive()),
      );
}
