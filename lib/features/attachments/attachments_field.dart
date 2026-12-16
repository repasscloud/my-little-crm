import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../core/l10n.dart';
import '../../core/log.dart';
import '../../core/theme/app_theme.dart';
import '../../data/local/attachment_opener.dart';
import '../../domain/crm_service.dart';
import '../../domain/models.dart';

/// A file in the editor: one already saved, or one waiting to be saved.
class EditorAttachment {
  EditorAttachment.saved(Attachment attachment)
    : id = attachment.id,
      name = attachment.name,
      size = attachment.size,
      pending = null;
  EditorAttachment.pending(NewAttachment file)
    : id = const Uuid().v4(),
      name = file.name,
      size = file.bytes.length,
      pending = file;

  final String id;
  final String name;
  final int size;

  /// The file itself while it is not saved yet; null once it is.
  final NewAttachment? pending;
}

/// Opens a file outside the app; replaced in tests.
typedef OpenAttachment = Future<bool> Function(
  String key,
  String name,
  Uint8List bytes,
);

/// "312 KB", "4.2 MB": whole numbers below a megabyte.
String attachmentSize(AppLocalizations l10n, int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).round()} KB';
  // The decimal mark of the app's language: 4.2 or 4,2.
  final megabytes = NumberFormat(
    '0.0',
    l10n.localeName,
  ).format(bytes / (1024 * 1024));
  return '$megabytes MB';
}

IconData attachmentIcon(String name) =>
    switch (name.split('.').last.toLowerCase()) {
      'jpg' ||
      'jpeg' ||
      'png' ||
      'gif' ||
      'webp' ||
      'heic' ||
      'bmp' ||
      'tif' ||
      'tiff' ||
      'svg' => Icons.image_outlined,
      'pdf' => Icons.picture_as_pdf_outlined,
      'mp3' ||
      'm4a' ||
      'wav' ||
      'aac' ||
      'ogg' ||
      'flac' => Icons.audio_file_outlined,
      'mp4' || 'mov' || 'avi' || 'mkv' || 'webm' => Icons.video_file_outlined,
      'zip' || 'gz' || 'rar' || '7z' => Icons.folder_zip_outlined,
      'xls' || 'xlsx' || 'csv' || 'numbers' => Icons.table_chart_outlined,
      'doc' ||
      'docx' ||
      'txt' ||
      'rtf' ||
      'pages' ||
      'md' => Icons.description_outlined,
      _ => Icons.insert_drive_file_outlined,
    };

/// The editor's files: attach, open, save a copy and remove. Nothing is
/// stored or deleted here; the editor does that when it saves.
class AttachmentsField extends StatefulWidget {
  const AttachmentsField({
    super.key,
    required this.service,
    required this.files,
    required this.onAdd,
    required this.onRemove,
    this.enabled = true,
    this.open = openAttachmentFile,
    this.canOpen = canOpenAttachments,
  });
  final CrmService service;
  final List<EditorAttachment> files;
  final ValueChanged<List<EditorAttachment>> onAdd;
  final ValueChanged<EditorAttachment> onRemove;
  final bool enabled;
  final OpenAttachment open;

  /// Whether files can be handed to another app; if not, opening one saves a
  /// copy instead (the web demo).
  final bool canOpen;

  @override
  State<AttachmentsField> createState() => AttachmentsFieldState();
}

class AttachmentsFieldState extends State<AttachmentsField> with L10nState {
  /// One dialog or file at a time.
  bool _busy = false;

  /// Shown here, not as a snack bar, which the dialog's barrier would cover.
  String? _problem;

  Future<void> _run(String failure, Future<String?> Function() work) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _problem = null;
    });
    String? problem;
    try {
      problem = await work();
    } catch (error, stackTrace) {
      logError('attachments_field: failed', error, stackTrace);
      problem = failure;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _problem = problem;
    });
  }

  /// Asks for files to attach, then scrolls to show them (or what went
  /// wrong): the button is at the top of the editor.
  Future<void> attach() async {
    await _pick();
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Scrollable.ensureVisible(
          context,
          alignment: 1,
          duration: const Duration(milliseconds: 200),
        );
      }
    });
  }

  Future<void> _pick() => _run(l10n.attachFailed, () async {
    final picked = await FilePicker.pickFiles(dialogTitle: l10n.attachFile);
    final added = <EditorAttachment>[];
    final tooLarge = <String>[];
    for (final file in picked) {
      // Checked before reading, so a huge file never fills the memory.
      if ((await file.length() ?? 0) > Attachment.maxBytes) {
        tooLarge.add(l10n.attachmentTooLarge(file.name));
        continue;
      }
      final bytes = await file.readAsBytes();
      if (bytes.length > Attachment.maxBytes) {
        tooLarge.add(l10n.attachmentTooLarge(file.name));
        continue;
      }
      added.add(
        EditorAttachment.pending(NewAttachment(name: file.name, bytes: bytes)),
      );
    }
    if (mounted && added.isNotEmpty) widget.onAdd(added);
    return tooLarge.isEmpty ? null : tooLarge.join('\n');
  });

  Future<Uint8List> _bytes(EditorAttachment file) async =>
      file.pending?.bytes ??
      await widget.service.attachmentContent(file.id) ??
      (throw StateError(attachmentMissingMessage));

  Future<void> _open(EditorAttachment file) => widget.canOpen
      ? _run(l10n.attachmentOpenFailed(file.name), () async {
          final opened = await widget.open(
            file.id,
            file.name,
            await _bytes(file),
          );
          return opened ? null : l10n.attachmentOpenFailed(file.name);
        })
      : _saveCopy(file);

  Future<void> _saveCopy(EditorAttachment file) =>
      _run(l10n.attachmentSaveFailed, () async {
        await FilePicker.saveFile(
          dialogTitle: l10n.attachmentSaveCopy(file.name),
          fileName: file.name,
          bytes: await _bytes(file),
          mimeType: 'application/octet-stream',
        );
        return null;
      });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final enabled = widget.enabled && !_busy;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.files.isNotEmpty || _problem != null)
          const SizedBox(height: AppSpace.l),
        for (final file in widget.files)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s),
            child: Material(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                key: ValueKey(file.id),
                dense: true,
                contentPadding: const EdgeInsetsDirectional.only(
                  start: AppSpace.m,
                ),
                leading: Icon(attachmentIcon(file.name)),
                title: Text(
                  file.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(attachmentSize(l10n, file.size)),
                onTap: enabled ? () => _open(file) : null,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: l10n.attachmentSaveCopy(file.name),
                      icon: const Icon(Icons.download_outlined),
                      onPressed: enabled ? () => _saveCopy(file) : null,
                    ),
                    IconButton(
                      tooltip: l10n.attachmentRemove(file.name),
                      icon: const Icon(Icons.close),
                      onPressed: enabled ? () => widget.onRemove(file) : null,
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (_problem != null)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s),
            child: Semantics(
              liveRegion: true,
              child: Text(
                _problem!,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
          ),
      ],
    );
  }
}
