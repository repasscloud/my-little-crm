// Picks the settings store for the platform by conditional export, so the
// web build never sees dart:io (#30).
export 'settings_store_io.dart'
    if (dart.library.js_interop) 'settings_store_web.dart';
