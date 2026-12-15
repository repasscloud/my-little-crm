import 'dart:typed_data';

/// A browser has no other apps to hand a file to.
const canOpenAttachments = false;

Future<bool> openAttachmentFile(String key, String name, Uint8List bytes) =>
    Future.value(false);

Future<void> clearOpenedAttachments() => Future.value();
