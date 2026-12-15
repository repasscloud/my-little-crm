import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_crm/app.dart';
import 'package:my_little_crm/data/local/attachment_opener_io.dart';
import 'package:my_little_crm/domain/crm_service.dart';
import 'package:my_little_crm/domain/models.dart';
import 'package:my_little_crm/features/attachments/attachments_field.dart';
import 'package:my_little_crm/features/interactions/interaction_editor.dart';

final class _File extends PlatformFile {
  _File(this.name, this.bytes, {this.size});
  @override
  final String name;
  final Uint8List bytes;
  final int? size;
  int reads = 0;
  @override
  Uri get uri => Uri.file('/picked/$name');
  @override
  Never get xFile => throw UnimplementedError();
  @override
  int? lengthSync() => size ?? bytes.length;
  @override
  Future<int?> length() async => lengthSync();
  @override
  Future<Uint8List> readAsBytes() async {
    reads++;
    return bytes;
  }

  @override
  Stream<Uint8List> readAsByteStream() => Stream.value(bytes);
}

class _Picker extends FilePickerPlatform {
  List<PlatformFile> picks = [];
  final saved = <(String, Uint8List)>[];

  @override
  Future<List<PlatformFile>> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async => picks;

  @override
  Future<Uri?> saveFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    String? dialogTitle,
    String? initialDirectory,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileSaving,
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    saved.add((fileName, bytes));
    return Uri.file('/saved/$fileName');
  }
}

Uint8List _bytes(String text) => utf8.encode(text);

void main() {
  late _Picker picker;
  setUp(() {
    final previous = FilePickerPlatform.instance;
    picker = _Picker();
    FilePickerPlatform.instance = picker;
    addTearDown(() => FilePickerPlatform.instance = previous);
  });

  Future<CrmService> pump(WidgetTester tester, Size size) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    final service = CrmService.inMemory();
    await tester.pumpWidget(
      MyLittleCrmApp(service: service, dateLocale: 'en_US'),
    );
    await tester.pumpAndSettle();
    return service;
  }

  Future<void> openEditor(
    WidgetTester tester,
    CrmService service, [
    Interaction? existing,
  ]) async {
    editInteraction(
      tester.element(find.byType(Scaffold).first),
      service,
      existing: existing,
      partyName: 'Acme',
    );
    await tester.pumpAndSettle();
  }

  for (final size in const [Size(390, 844), Size(1280, 800)]) {
    testWidgets('attach, save, reopen, save a copy and remove at $size', (
      tester,
    ) async {
      final service = await pump(tester, size);
      await openEditor(tester, service);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'What was discussed?'),
        'Sent the invoice',
      );
      picker.picks = [
        _File('invoice.pdf', _bytes('pdf')),
        _File('photo.jpg', _bytes('jpg')),
      ];
      await tester.tap(find.text('Attach files'));
      await tester.pumpAndSettle();
      expect(find.text('invoice.pdf').hitTestable(), findsOneWidget);
      expect(find.text('photo.jpg').hitTestable(), findsOneWidget);
      await tester.tap(find.text('Save interaction'));
      await tester.pumpAndSettle();
      expect(find.byType(InteractionEditor), findsNothing);

      final saved = (await service.searchInteractions('invoice')).single;
      expect(saved.attachments.map((a) => a.name), [
        'invoice.pdf',
        'photo.jpg',
      ]);
      // The timeline shows how many files there are.
      expect(find.byIcon(Icons.attach_file), findsWidgets);

      await openEditor(tester, service, saved);
      await tester.ensureVisible(find.text('photo.jpg'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Save a copy of invoice.pdf'));
      await tester.pumpAndSettle();
      expect(picker.saved.single.$1, 'invoice.pdf');
      expect(picker.saved.single.$2, _bytes('pdf'));

      await tester.tap(find.byTooltip('Remove photo.jpg'));
      await tester.pumpAndSettle();
      // Nothing is removed until the editor saves.
      expect(await service.attachmentContent(saved.attachments.last.id), [
        ..._bytes('jpg'),
      ]);
      await tester.tap(find.text('Save interaction'));
      await tester.pumpAndSettle();
      final after = (await service.searchInteractions('invoice')).single;
      expect(after.attachments.map((a) => a.name), ['invoice.pdf']);
    });
  }

  testWidgets('a new file counts as an unsaved change', (tester) async {
    final service = await pump(tester, const Size(1280, 800));
    await openEditor(tester, service);
    picker.picks = [_File('a.txt', _bytes('a'))];
    await tester.tap(find.text('Attach files'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
  });

  testWidgets('a file over the limit is refused without being read', (
    tester,
  ) async {
    final service = await pump(tester, const Size(390, 844));
    await openEditor(tester, service);
    final huge = _File('film.mov', Uint8List(0), size: Attachment.maxBytes + 1);
    picker.picks = [huge, _File('ok.txt', _bytes('ok'))];
    await tester.tap(find.text('Attach files'));
    await tester.pumpAndSettle();
    expect(huge.reads, 0);
    expect(
      find.textContaining('film.mov').hitTestable(),
      findsOneWidget,
    ); // the reason
    expect(find.text('ok.txt'), findsOneWidget);
  });

  testWidgets('opening hands over the content, and says when nothing can', (
    tester,
  ) async {
    final opened = <(String, Uint8List)>[];
    var works = true;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AttachmentsField(
            service: CrmService.inMemory(),
            files: [
              EditorAttachment.pending(
                NewAttachment(name: 'a.txt', bytes: _bytes('hello')),
              ),
            ],
            onAdd: (_) {},
            onRemove: (_) {},
            canOpen: true,
            open: (key, name, bytes) async {
              opened.add((name, bytes));
              return works;
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('a.txt'));
    await tester.pumpAndSettle();
    expect(opened.single.$1, 'a.txt');
    expect(opened.single.$2, _bytes('hello'));
    expect(find.textContaining('open a.txt'), findsNothing);
    works = false;
    await tester.tap(find.text('a.txt'));
    await tester.pumpAndSettle();
    expect(find.textContaining('a.txt'), findsNWidgets(2));
  });

  test('temporary file names are safe to hand to any platform', () {
    expect(safeAttachmentName('Müller & Co.pdf'), 'Müller _ Co.pdf');
    expect(safeAttachmentName(r'..\..\x" & calc.exe'), 'x_ _ calc.exe');
    expect(safeAttachmentName('../../etc/passwd'), 'passwd');
    expect(safeAttachmentName('%PATH%^|.txt'), '_PATH_.txt');
    expect(safeAttachmentName('...'), 'file');
    final long = safeAttachmentName('${'あ' * 300}.docx');
    expect(long, endsWith('.docx'));
    expect(long.length, lessThanOrEqualTo(80));
  });
}
