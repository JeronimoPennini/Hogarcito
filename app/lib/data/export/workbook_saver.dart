import 'dart:typed_data';

import 'workbook_saver_io.dart'
    if (dart.library.js_interop) 'workbook_saver_web.dart';

/// Guarda la planilla y la comparte.
///
/// En Android/iOS la escribe en un archivo temporal y abre la hoja de
/// compartir; en la web la descarga el navegador.
Future<void> saveWorkbook({
  required Uint8List bytes,
  required String fileName,
  required String subject,
  required String text,
}) {
  return saveWorkbookPlatform(
    bytes: bytes,
    fileName: fileName,
    subject: subject,
    text: text,
  );
}
