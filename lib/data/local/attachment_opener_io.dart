import 'dart:io';
import 'dart:typed_data';

import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

const canOpenAttachments = true;

/// Temporary copies handed to other apps, in the app's private cache.
Future<Directory> _folder() async =>
    Directory('${(await getTemporaryDirectory()).path}/opened-attachments');

/// [name] as a file name that is safe on every platform and means nothing
/// special to a command line (Windows opens files through `cmd`). Keeps the
/// extension, which decides the app that opens it.
String safeAttachmentName(String name) {
  final safe = name
      .split(RegExp(r'[/\\]'))
      .last
      .replaceAll(RegExp(r'[^\p{L}\p{M}\p{N}._ ()-]+', unicode: true), '_')
      .replaceAll(RegExp(r'^[-. ]+|[. ]+$'), '');
  if (safe.isEmpty) return 'file';
  const longest = 80;
  if (safe.length <= longest) return safe;
  final dot = safe.lastIndexOf('.');
  final extension = dot > 0 && safe.length - dot <= 12
      ? safe.substring(dot)
      : '';
  final stem = String.fromCharCodes(
    safe.runes.take(longest - extension.length),
  );
  return '$stem$extension';
}

/// Writes a temporary copy of the attachment and opens it in the device's app
/// for its type. Edits made there are not saved back. Returns whether an app
/// took it.
Future<bool> openAttachmentFile(
  String key,
  String name,
  Uint8List bytes,
) async {
  final folder = Directory('${(await _folder()).path}/$key');
  await folder.create(recursive: true);
  final file = File('${folder.path}/${safeAttachmentName(name)}');
  await file.writeAsBytes(bytes, flush: true);
  final result = await OpenFilex.open(file.path);
  return result.type == ResultType.done;
}

/// Deletes the temporary copies of earlier runs.
Future<void> clearOpenedAttachments() async {
  final folder = await _folder();
  if (await folder.exists()) await folder.delete(recursive: true);
}
