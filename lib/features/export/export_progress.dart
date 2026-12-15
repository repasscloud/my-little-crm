import 'dart:async';

import 'package:flutter/material.dart';

/// Runs [work] behind a modal progress dialog that cannot be dismissed, and
/// closes the dialog when [work] finishes or fails. Used while a PDF is laid
/// out off the UI thread (#52, #86).
Future<T> withExportProgress<T>(
  BuildContext context,
  String message,
  Future<T> Function() work,
) async {
  final navigator = Navigator.of(context);
  unawaited(
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AlertDialog(
          content: Row(
            children: [
              const CircularProgressIndicator(),
              const SizedBox(width: 24),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      ),
    ),
  );
  try {
    return await work();
  } finally {
    navigator.pop();
  }
}
