import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

const _mimeType =
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

Future<void> saveWorkbookPlatform({
  required Uint8List bytes,
  required String fileName,
  required String subject,
  required String text,
}) async {
  final directory = await getTemporaryDirectory();
  final file = File('${directory.path}/$fileName');
  await file.writeAsBytes(bytes, flush: true);
  await SharePlus.instance.share(
    ShareParams(
      subject: subject,
      text: text,
      files: [XFile(file.path, mimeType: _mimeType)],
    ),
  );
}
