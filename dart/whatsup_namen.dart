// WhatsUp: eigene Namen fuer Kontakte (wie im Telefonbuch).
// Gespeichert in den privaten Kontodaten "de.whatsup.namen" -> nur fuer dich sichtbar,
// auf allen deinen Geraeten gleich.
import 'package:material_ui/material_ui.dart';
import 'package:matrix/matrix.dart';

const String whatsupNamenTyp = 'de.whatsup.namen';

String? whatsupSpitzname(Client client, String? userId) {
  if (userId == null) return null;
  final v = client.accountData[whatsupNamenTyp]?.content[userId];
  return v is String && v.trim().isNotEmpty ? v.trim() : null;
}

extension WhatsUpRoomName on Room {
  String whatsupName([
    MatrixLocalizations i18n = const MatrixDefaultLocalizations(),
  ]) {
    if (name.isEmpty || isDirectChat) {
      final n = whatsupSpitzname(client, directChatMatrixID);
      if (n != null) return n;
    }
    return getLocalizedDisplayname(i18n);
  }
}

extension WhatsUpUserName on User {
  String whatsupCalcName({
    bool? formatLocalpart,
    bool? mxidLocalPartFallback,
    MatrixLocalizations i18n = const MatrixDefaultLocalizations(),
  }) =>
      whatsupSpitzname(room.client, id) ??
      calcDisplayname(
        formatLocalpart: formatLocalpart,
        mxidLocalPartFallback: mxidLocalPartFallback,
        i18n: i18n,
      );
}

abstract class WhatsUpNamen {
  static Future<void> setzen(Client client, String userId, String? name) async {
    final alt = Map<String, Object?>.from(
      client.accountData[whatsupNamenTyp]?.content ?? {},
    );
    if (name == null || name.trim().isEmpty) {
      alt.remove(userId);
    } else {
      alt[userId] = name.trim();
    }
    await client.setAccountData(client.userID!, whatsupNamenTyp, alt);
  }

  /// Eintrag in den Chat-Details eines Einzelchats
  static Widget tile(BuildContext context, Room room) {
    final id = room.directChatMatrixID;
    if (id == null) return const SizedBox.shrink();
    final eigener = whatsupSpitzname(room.client, id);
    final original = room.unsafeGetUserFromMemoryOrFallback(id).calcDisplayname();
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        child: const Icon(Icons.badge_outlined),
      ),
      title: const Text('Namen ändern'),
      subtitle: Text(
        eigener == null
            ? 'Wie diese Person bei dir heißen soll. Nur du siehst das.'
            : '„$eigener“ (eigentlich: $original). Nur du siehst das.',
      ),
      onTap: () async {
        final c = TextEditingController(text: eigener ?? original);
        final neu = await showDialog<String>(
          context: context,
          builder: (d) => AlertDialog(
            title: const Text('Namen ändern'),
            content: TextField(
              controller: c,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                hintText: original,
                helperText: 'Leer lassen = Originalname',
              ),
              onSubmitted: (v) => Navigator.of(d).pop(v),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(d).pop(),
                child: const Text('Abbrechen'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(d).pop(c.text),
                child: const Text('Speichern'),
              ),
            ],
          ),
        );
        if (neu == null) return;
        try {
          await setzen(room.client, id, neu == original ? null : neu);
        } catch (_) {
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
