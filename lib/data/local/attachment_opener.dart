// Opens attachments in other apps: native files, or nothing on the web.
export 'attachment_opener_io.dart'
    if (dart.library.js_interop) 'attachment_opener_web.dart';
