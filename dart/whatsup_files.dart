// WhatsUp: Dateiauswahl im Browser ohne file_picker.
// file_picker haelt auf dem iPhone die Auswahl oft fuer "abgebrochen",
// weil das Fenster den Fokus zurueckbekommt, bevor die Datei gemeldet wird.
import 'dart:async';
import 'dart:typed_data';

import 'package:cross_file/cross_file.dart';
import 'package:file_picker/file_picker.dart';
import 'package:universal_html/html.dart' as html;

Future<List<XFile>> whatsupPickFiles(FileType type, bool multiple) {
  final input = html.FileUploadInputElement()..multiple = multiple;
  switch (type) {
    case FileType.image:
      input.accept = 'image/*';
      break;
    case FileType.video:
      input.accept = 'video/*';
      break;
    case FileType.media:
      input.accept = 'image/*,video/*';
      break;
    case FileType.audio:
      input.accept = 'audio/*';
      break;
    default:
      break;
  }
  input.style.display = 'none';
  html.document.body!.append(input);
  final done = Completer<List<XFile>>();
  input.onChange.first.then((_) async {
    final out = <XFile>[];
    try {
      for (final f in input.files ?? <html.File>[]) {
        final reader = html.FileReader();
        reader.readAsArrayBuffer(f);
        await reader.onLoadEnd.first;
        final data = reader.result;
        final Uint8List bytes = data is ByteBuffer
            ? data.asUint8List()
            : data as Uint8List;
        out.add(
          XFile.fromData(
            bytes,
            name: f.name,
            mimeType: f.type.isEmpty ? null : f.type,
            length: f.size,
          ),
        );
      }
    } finally {
      input.remove();
      if (!done.isCompleted) done.complete(out);
    }
  });
  input.addEventListener('cancel', (_) {
    input.remove();
    if (!done.isCompleted) done.complete(<XFile>[]);
  });
  input.click();
  return done.future;
}
