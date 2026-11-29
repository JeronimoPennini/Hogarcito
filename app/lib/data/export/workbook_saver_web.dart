import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

const _mimeType =
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

Future<void> saveWorkbookPlatform({
  required Uint8List bytes,
  required String fileName,
  required String subject,
  required String text,
}) async {
  final blob = web.Blob(
    <JSAny>[bytes.toJS].toJS,
    web.BlobPropertyBag(type: _mimeType),
  );
  final url = web.URL.createObjectURL(blob);
  final anchor = web.document.createElement('a') as web.HTMLAnchorElement;
  anchor.href = url;
  anchor.download = fileName;
  anchor.style.display = 'none';
  web.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  // Safari necesita unos segundos antes de que liberemos la URL del blob.
  await Future<void>.delayed(const Duration(seconds: 2));
  web.URL.revokeObjectURL(url);
}
