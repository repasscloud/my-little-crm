import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/date_format.dart';
import '../../core/l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/status_views.dart';
import '../../domain/models.dart';
import '../../domain/crm_service.dart';
import '../attachments/attachments_field.dart';
import 'communication_method_icon.dart';
import 'editor_fold.dart';
import '../../core/log.dart';

/// Windows at least this wide use a dialog instead of a bottom sheet (#31).
const editorDialogMinWidth = 600.0;

/// Windows lower than this (a phone on its side) get tighter spacing.
const _shortHeight = 480.0;

/// Opens the interaction editor: a dialog in windows at least
/// [editorDialogMinWidth] wide, a bottom sheet in narrower ones.
///
/// The choice is made on every layout, not once at launch, so an open editor
/// follows the window through a fold, rotation, Split View or resize and
/// keeps its unsaved fields and focus (#64).
Future<void> editInteraction(
  BuildContext context,
  CrmService service, {
  Interaction? existing,
  String? partyName,
}) async {
  // Back to the button, row or field that opened the editor once it closes,
  // for keyboard users (#71).
  final opener = FocusManager.instance.primaryFocus;
  await Navigator.of(context).push(
    _EditorRoute(
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      editor: (key, inDialog, keyboardUp) => InteractionEditor(
        key: key,
        keyboardUp: keyboardUp,
        service: service,
        existing: existing,
        partyName: partyName,
        inDialog: inDialog,
      ),
    ),
  );
  if (opener != null && opener.context != null && opener.canRequestFocus) {
    opener.requestFocus();
  }
}

/// One route that presents its editor as a dialog or as a bottom sheet,
/// whichever suits the current width, keeping the editor's State (by a
/// [GlobalKey]) when it switches.
class _EditorRoute extends PopupRoute<void> {
  _EditorRoute({required this.editor, required this.barrierLabel});
  final Widget Function(Key key, bool inDialog, bool keyboardUp) editor;
  final _editorKey = GlobalKey<_InteractionEditorState>(
    debugLabel: 'interaction editor',
  );

  @override
  final String barrierLabel;

  @override
  Color get barrierColor => Colors.black54;

  @override
  bool get barrierDismissible => true;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 250);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 200);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => LayoutBuilder(
    builder: (context, constraints) {
      final inDialog = constraints.maxWidth >= editorDialogMinWidth;
      // Read here, before the dialog or the fold frame takes the keyboard
      // out of the editor's view insets.
      final keyboardUp = MediaQuery.viewInsetsOf(context).bottom > 0;
      final child = editor(_editorKey, inDialog, keyboardUp);
      // Off the fold, where one is reported (#67); a Builder so the sheet
      // and dialog below read the frame's window, not the route's.
      return EditorFoldFrame(
        child: Builder(
          builder: (context) => inDialog
              ? _dialog(
                  animation,
                  child,
                  short:
                      constraints.maxHeight -
                          MediaQuery.viewInsetsOf(context).bottom <
                      _shortHeight,
                )
              : _sheet(context, animation, child),
        ),
      );
    },
  );

  Widget _dialog(
    Animation<double> animation,
    Widget child, {
    required bool short,
  }) => FadeTransition(
    opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
    child: SafeArea(
      child: Dialog(
        // A phone on its side needs every row it can get.
        insetPadding: EdgeInsets.symmetric(
          horizontal: short ? AppSpace.l : 40,
          vertical: short ? AppSpace.s : 24,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: child,
        ),
      ),
    ),
  );

  Widget _sheet(
    BuildContext context,
    Animation<double> animation,
    Widget child,
  ) {
    final sides = MediaQuery.paddingOf(context);
    return MediaQuery.removePadding(
      context: context,
      removeTop: true,
      // Keep the sheet out of a side inset: a landscape notch, or the
      // iPhone Duo's status bar column (#65).
      child: Padding(
        padding: EdgeInsets.only(
          left: sides.left,
          right: sides.right,
          // A full form still leaves a strip to tap to close it, below the
          // status bar; with the keyboard up it needs the room more.
          top:
              sides.top +
              (MediaQuery.viewInsetsOf(context).bottom > 0 ? 0 : AppSpace.xl),
        ),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: AnimatedBuilder(
            animation: animation,
            // Slides by the sheet's own height, so a drag tracks the finger.
            builder: (context, sheet) => FractionalTranslation(
              translation: Offset(0, 1 - animation.value),
              child: sheet,
            ),
            child: Semantics(
              scopesRoute: true,
              namesRoute: true,
              explicitChildNodes: true,
              label: MaterialLocalizations.of(context).bottomSheetLabel,
              child: BottomSheet(
                animationController: controller,
                onClosing: () {
                  if (!isCurrent) return;
                  final editor = _editorKey.currentState;
                  if (editor != null && editor.saving) {
                    // A save is in progress: it closes the editor itself.
                    controller!.forward();
                  } else if (editor != null && editor.dirty) {
                    // Unsaved changes: slide back up and ask first.
                    controller!.forward();
                    editor.confirmDiscard();
                  } else {
                    navigator?.pop();
                  }
                },
                builder: (_) => child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class InteractionEditor extends StatefulWidget {
  const InteractionEditor({
    super.key,
    required this.service,
    this.existing,
    this.partyName,
    this.inDialog = false,
    this.keyboardUp = false,
  });
  final CrmService service;
  final Interaction? existing;
  final String? partyName;

  /// A dialog already keeps clear of the keyboard and system bars.
  final bool inDialog;

  /// An on-screen keyboard is up (a hardware keyboard reports none).
  final bool keyboardUp;
  @override
  State<InteractionEditor> createState() => _InteractionEditorState();
}

class _InteractionEditorState extends State<InteractionEditor> with L10nState {
  final form = GlobalKey<FormState>();
  final _attachments = GlobalKey<AttachmentsFieldState>();
  final _partyFocus = FocusNode();
  final _summaryFocus = FocusNode();
  late final party = TextEditingController(text: widget.partyName);
  late final summary = TextEditingController(text: widget.existing?.summary);
  late final contact = TextEditingController(
    text: widget.existing?.contactName,
  );
  // Kept apart, so trying another method and going back loses nothing. Only
  // the one the chosen method uses is saved.
  late final phone = TextEditingController(
    text: widget.existing?.method.usesPhoneNumber ?? false
        ? widget.existing?.contactAddress
        : null,
  );
  late final email = TextEditingController(
    text: widget.existing?.method.usesEmailAddress ?? false
        ? widget.existing?.contactAddress
        : null,
  );

  /// The phone number or email address for the chosen method, if it has one.
  TextEditingController? get _address => method.usesPhoneNumber
      ? phone
      : method.usesEmailAddress
      ? email
      : null;
  late final references = TextEditingController(
    text: widget.existing?.referenceNumbers.join(', '),
  );
  late final commitment = TextEditingController(
    text: widget.existing?.commitment,
  );
  late DateTime timestamp =
      widget.existing?.timestamp.toLocal() ??
      widget.service.clock.now().toLocal();
  late DateTime? due = widget.existing?.followUp?.dueAt.toLocal();
  late bool dueHasTime = widget.existing?.followUp?.hasTime ?? false;
  late CommunicationMethod method =
      widget.existing?.method ?? CommunicationMethod.phone;
  late List<EditorAttachment> _files = [
    for (final a in widget.existing?.attachments ?? const <Attachment>[])
      EditorAttachment.saved(a),
  ];
  bool reopeningFollowUp = false;
  bool saving = false;

  /// The fields as opened, to tell whether anything has changed.
  late final List<Object?> _initial = _values;
  List<Object?> get _values => [
    party.text.trim(),
    summary.text,
    contact.text,
    _address?.text ?? '',
    references.text,
    commitment.text,
    timestamp,
    due,
    dueHasTime,
    method,
    // Re-picking a completed follow-up's date reopens it on save (#71).
    _followUpStatus,
    // New files have new IDs, so any change to the list shows here.
    _files.map((f) => f.id).join(' '),
  ];

  /// The status the follow-up gets on save.
  FollowUpStatus get _followUpStatus =>
      widget.existing?.followUp?.status == FollowUpStatus.completed &&
          !reopeningFollowUp
      ? FollowUpStatus.completed
      : FollowUpStatus.open;

  /// Closes this editor's own route once a save or delete is done, even if
  /// something was opened above it meanwhile.
  void _close() {
    final route = ModalRoute.of(context);
    if (route == null || !route.isActive) return;
    if (route.isCurrent) {
      Navigator.pop(context);
    } else {
      route.navigator!.removeRoute(route);
    }
  }

  /// Whether closing now would lose changes.
  bool get dirty {
    final values = _values;
    for (var i = 0; i < values.length; i++) {
      if (values[i] != _initial[i]) return true;
    }
    return false;
  }

  bool _confirming = false;

  /// Asks before throwing away unsaved changes, then closes if confirmed.
  Future<void> confirmDiscard() async {
    if (_confirming || saving) return;
    _confirming = true;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        // Fits a small window with large text and the keyboard up.
        scrollable: true,
        title: Text(l10n.discardTitle),
        content: Text(l10n.discardBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.keepEditing),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.discard),
          ),
        ],
      ),
    );
    _confirming = false;
    if (discard == true && mounted) Navigator.pop(context);
  }

  String? error;
  List<Party> _parties = const [];
  @override
  void initState() {
    super.initState();
    _initial; // Snapshot before any edit.
    _loadParties();
  }

  Future<void> _loadParties() async {
    try {
      final values = await widget.service.parties.list();
      if (mounted) setState(() => _parties = values);
    } catch (caught, stackTrace) {
      logError('interaction_editor: _loadParties failed', caught, stackTrace);
      // A failed suggestion lookup must not prevent manual entry or saving.
    }
  }

  @override
  void dispose() {
    for (final controller in [
      party,
      summary,
      contact,
      phone,
      email,
      references,
      commitment,
    ]) {
      controller.dispose();
    }
    _partyFocus.dispose();
    _summaryFocus.dispose();
    super.dispose();
  }

  Future<void> save() async {
    // One save at a time, whether from the form's button or the keyboard
    // bar (#67).
    if (saving) return;
    if (!form.currentState!.validate()) {
      // Bring the first field to fix into view (it may be under the
      // keyboard), with its message.
      if (party.text.trim().isEmpty) {
        _partyFocus.requestFocus();
      } else if (summary.text.trim().isEmpty) {
        _summaryFocus.requestFocus();
      }
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final existing = widget.existing;
      final followUp = due == null
          ? null
          : FollowUp(
              dueAt: due!.toUtc(),
              hasTime: dueHasTime,
              status: _followUpStatus,
            );
      final referenceNumbers = references.text.split(',');
      final newAttachments = [for (final f in _files) ?f.pending];
      if (existing == null) {
        await widget.service.createInteraction(
          CreateInteractionCommand(
            partyName: party.text,
            summary: summary.text,
            timestamp: timestamp.toUtc(),
            method: method,
            contactName: contact.text,
            contactAddress: _address?.text,
            referenceNumbers: referenceNumbers,
            commitment: commitment.text,
            followUpDueAt: followUp?.dueAt,
            followUpHasTime: dueHasTime,
            newAttachments: newAttachments,
          ),
        );
      } else {
        final partyText = party.text.trim();
        await widget.service.updateInteraction(
          UpdateInteractionCommand(
            summary: summary.text,
            keepAttachments: {
              for (final f in _files)
                if (f.pending == null) f.id,
            },
            newAttachments: newAttachments,
            // Changing the party of an existing record moves it (#33).
            targetPartyName: partyText == widget.partyName?.trim()
                ? null
                : partyText,
            interaction: Interaction(
              id: existing.id,
              partyId: existing.partyId,
              createdAt: existing.createdAt,
              timestamp: timestamp.toUtc(),
              summary: summary.text,
              method: method,
              contactName: contact.text,
              contactAddress: _address?.text,
              referenceNumbers: referenceNumbers,
              commitment: commitment.text,
              followUp: followUp,
            ),
          ),
        );
      }
      if (mounted) _close();
    } catch (caught, stackTrace) {
      logError('interaction_editor: save failed', caught, stackTrace);
      if (mounted) {
        setState(() {
          saving = false;
          error =
              caught is StateError && caught.message == interactionGoneMessage
              ? l10n.interactionGone
              : l10n.saveFailed;
        });
      }
    }
  }

  Future<void> _delete() async {
    final l10n = this.l10n;
    final existing = widget.existing!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteInteractionTitle),
        content: Text(l10n.deleteInteractionBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final service = widget.service;
    // Closing is blocked until the delete is done, as for a save.
    setState(() => saving = true);
    try {
      final deleted = await service.deleteInteraction(existing.id);
      if (mounted) _close();
      if (deleted == null) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.interactionDeleted),
          action: SnackBarAction(
            label: l10n.undo,
            onPressed: () async {
              try {
                await service.restoreInteraction(deleted);
              } catch (error, stackTrace) {
                logError(
                  'interaction_editor: undoing a delete failed',
                  error,
                  stackTrace,
                );
                messenger.showSnackBar(
                  SnackBar(content: Text(l10n.restoreInteractionFailed)),
                );
              }
            },
          ),
        ),
      );
    } catch (caught, stackTrace) {
      logError('interaction_editor: _delete failed', caught, stackTrace);
      if (mounted) {
        setState(() {
          saving = false;
          error = l10n.deleteFailed;
        });
      }
    }
  }

  Future<void> _pickFollowUpDate() async {
    final value = await date(due ?? widget.service.clock.now().toLocal());
    if (value != null && mounted) {
      setState(() {
        // Keep a chosen time when only the day changes.
        due = dueHasTime
            ? DateTime(
                value.year,
                value.month,
                value.day,
                due!.hour,
                due!.minute,
              )
            : value;
        reopeningFollowUp = true;
      });
    }
  }

  Future<void> _pickDueTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: dueHasTime
          ? TimeOfDay.fromDateTime(due!)
          : const TimeOfDay(hour: 9, minute: 0),
    );
    if (time != null && mounted) {
      setState(() {
        due = DateTime(due!.year, due!.month, due!.day, time.hour, time.minute);
        dueHasTime = true;
        reopeningFollowUp = true;
      });
    }
  }

  Future<DateTime?> date(DateTime initial) => showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: DateTime(1900),
    lastDate: DateTime(2200),
  );
  @override
  Widget build(BuildContext context) {
    final format = AppDateFormat.of(context);
    // Back, Escape, the barrier and system back all ask first when there are
    // unsaved changes; Save and Delete close it directly (#71).
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        // While a save or delete is in progress nothing closes the editor;
        // it closes itself when done.
        if (didPop || saving) return;
        if (dirty) {
          confirmDiscard();
        } else {
          Navigator.pop(context);
        }
      },
      // Escape closes (or first hides the party suggestions), also from a
      // text field, which on macOS would otherwise keep the key (#71).
      child: Shortcuts(
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.escape): DismissIntent(),
        },
        child: _form(context, format),
      ),
    );
  }

  /// The text fields. In a dialog they sit side by side where there is
  /// room, so the whole form shows without scrolling; a sheet, or large
  /// text, stacks them. One keyed [Wrap] either way, so a resize or fold
  /// moves fields without losing what is focused or typed.
  ///
  /// The key matters: what stands before and after it in the form changes
  /// as the keyboard rises. Without it the fields were rebuilt then, which
  /// lost the focus and closed the keyboard at once.
  Widget _fields(BuildContext context) => LayoutBuilder(
    key: const ValueKey('form-fields'),
    builder: (context, constraints) {
      final full = constraints.maxWidth;
      final sideBySide =
          widget.inDialog &&
          full >= 480 &&
          MediaQuery.textScalerOf(context).scale(1) <= 1.3;
      final half = sideBySide
          ? ((full - AppSpace.l) / 2).floorToDouble()
          : full;
      // These two have long labels.
      final lastRow = full >= 640 ? half : full;
      final address = _address;
      Widget field(String name, double width, Widget child) =>
          SizedBox(key: ValueKey('field-$name'), width: width, child: child);
      final summaryField = field('summary', full, _summaryField(context));
      return Wrap(
        spacing: AppSpace.l,
        runSpacing: _compact(context) ? AppSpace.m : AppSpace.l,
        children: [
          field('party', half, _partyField()),
          if (!sideBySide) summaryField,
          field('method', half, _methodField()),
          if (sideBySide) summaryField,
          field('contact', address == null ? full : half, _contactField()),
          if (address != null) field('address', half, _addressField(address)),
          field('references', lastRow, _referencesField()),
          field('commitment', lastRow, _commitmentField()),
        ],
      );
    },
  );

  Widget _partyField() => RawAutocomplete<Party>(
    textEditingController: party,
    focusNode: _partyFocus,
    displayStringForOption: (value) => value.name,
    optionsBuilder: (value) => value.text.trim().isEmpty
        ? const Iterable<Party>.empty()
        : _parties.where(
            (p) =>
                p.name.toLowerCase().contains(value.text.trim().toLowerCase()),
          ),
    fieldViewBuilder: (context, controller, focusNode, onSubmitted) =>
        TextFormField(
          key: const Key('party-name'),
          controller: controller,
          focusNode: focusNode,
          decoration: InputDecoration(
            labelText: l10n.partyField,
            helperMaxLines: 2,
            helperText: widget.existing == null ? null : l10n.partyFieldHelp,
          ),
          validator: (s) =>
              s == null || s.trim().isEmpty ? l10n.partyRequired : null,
        ),
    optionsViewBuilder: (context, onSelected, options) => Align(
      alignment: Alignment.topLeft,
      child: Material(
        elevation: 4,
        // As wide as the field and only as tall as its rows
        // (at most a third of the window), not a fixed box (#84).
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height / 3,
          ),
          child: ListView(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            children: [
              for (final option in options)
                ListTile(
                  title: Text(option.name),
                  onTap: () => onSelected(option),
                ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _summaryField(BuildContext context) => TextFormField(
    key: const Key('summary'),
    controller: summary,
    focusNode: _summaryFocus,
    // Grows with the text, and starts taller where there is room.
    minLines: widget.inDialog && MediaQuery.sizeOf(context).height >= 720
        ? 5
        : 3,
    maxLines: 8,
    decoration: InputDecoration(
      labelText: l10n.summaryField,
      alignLabelWithHint: true,
    ),
    validator: (s) =>
        s == null || s.trim().isEmpty ? l10n.summaryRequired : null,
  );

  Widget _referencesField() => TextFormField(
    controller: references,
    decoration: InputDecoration(labelText: l10n.referencesField),
  );

  Widget _commitmentField() => TextFormField(
    controller: commitment,
    decoration: InputDecoration(labelText: l10n.commitmentField),
  );

  Widget _methodField() => DropdownButtonFormField<CommunicationMethod>(
    initialValue: method,
    isExpanded: true,
    decoration: InputDecoration(labelText: l10n.methodField),
    items: [
      for (final value in CommunicationMethod.values)
        DropdownMenuItem(
          value: value,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(value.icon, size: 20),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  value.labelIn(l10n),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
    ],
    onChanged: (v) => setState(() {
      method = v!;
    }),
  );

  Widget _contactField() => TextFormField(
    controller: contact,
    decoration: InputDecoration(labelText: l10n.contactField),
  );

  Widget _addressField(TextEditingController address) => TextFormField(
    key: ValueKey(address == email ? 'email-address' : 'phone-number'),
    controller: address,
    keyboardType: address == email
        ? TextInputType.emailAddress
        : TextInputType.phone,
    autocorrect: false,
    decoration: InputDecoration(
      labelText: address == email ? l10n.emailField : l10n.phoneField,
    ),
  );

  Widget _saveButton() => FilledButton(
    onPressed: saving ? null : save,
    child: Text(l10n.saveInteraction),
  );

  Widget _deleteButton(BuildContext context) => TextButton.icon(
    onPressed: saving ? null : _delete,
    icon: const Icon(Icons.delete_outline),
    // Short beside Save in a sheet, so the two share a row.
    label: Text(
      widget.inDialog ? l10n.deleteInteraction : l10n.delete,
      semanticsLabel: l10n.deleteInteraction,
    ),
    style: TextButton.styleFrom(
      foregroundColor: Theme.of(context).colorScheme.error,
    ),
  );

  /// Phones, either way up, and whenever the keyboard is up: less space
  /// around things, more for the fields.
  bool _compact(BuildContext context) =>
      !widget.inDialog ||
      widget.keyboardUp ||
      MediaQuery.sizeOf(context).height < _shortHeight;

  Widget _header(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpace.s),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          widget.existing == null ? l10n.newInteraction : l10n.editInteraction,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        TextButton.icon(
          onPressed: saving ? null : () => _attachments.currentState?.attach(),
          icon: const Icon(Icons.attach_file),
          label: Text(l10n.attachFile),
        ),
      ],
    ),
  );

  Widget _form(BuildContext context, AppDateFormat format) {
    final now = widget.service.clock.now().toLocal();
    // Save and Delete stay in view below the scrolling fields, except in a
    // sheet on a short screen (a phone on its side), which needs the room.
    // With the keyboard up, the keyboard bar has Save instead.
    final pinActions =
        !widget.keyboardUp &&
        (widget.inDialog || MediaQuery.sizeOf(context).height >= _shortHeight);
    final header = _header(context);
    final compact = _compact(context);
    final side = compact ? AppSpace.l : 24.0;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        side,
        compact ? AppSpace.m : 24,
        side,
        // Keep clear of the keyboard and, on edge-to-edge Android, the system
        // navigation bar (#22). When the keyboard is up it already covers the
        // nav bar, so take whichever is larger rather than summing them.
        widget.inDialog
            ? 0
            : math.max(
                MediaQuery.viewInsetsOf(context).bottom,
                MediaQuery.viewPaddingOf(context).bottom,
              ),
      ),
      child: Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Outside the scrolling fields, so a sheet can always be dragged
            // down by it.
            if (!widget.keyboardUp) header,
            Flexible(
              key: const ValueKey('fields'),
              child: SingleChildScrollView(
                // Room for the first field's label, which sits on its border.
                padding: EdgeInsets.only(
                  top: AppSpace.s,
                  bottom: compact ? AppSpace.s : 24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.keyboardUp) header,
                    _fields(context),
                    AttachmentsField(
                      key: _attachments,
                      service: widget.service,
                      files: _files,
                      enabled: !saving,
                      onAdd: (files) =>
                          setState(() => _files = [..._files, ...files]),
                      onRemove: (file) => setState(
                        () => _files = [
                          for (final f in _files)
                            if (f.id != file.id) f,
                        ],
                      ),
                    ),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: AppSpace.s,
                      children: [
                        TextButton(
                          onPressed: () async {
                            final value = await date(timestamp);
                            if (value != null && context.mounted) {
                              final time = await showTimePicker(
                                context: context,
                                initialTime: TimeOfDay.fromDateTime(timestamp),
                              );
                              if (!mounted) return;
                              // Cancelling the time keeps the new day at the old
                              // time, rather than dropping the day (#89).
                              final at =
                                  time ?? TimeOfDay.fromDateTime(timestamp);
                              setState(() {
                                timestamp = DateTime(
                                  value.year,
                                  value.month,
                                  value.day,
                                  at.hour,
                                  at.minute,
                                );
                              });
                            }
                          },
                          child: Text(
                            l10n.occurredAt(format.dateTime(timestamp)),
                          ),
                        ),
                        TextButton(
                          onPressed: _pickFollowUpDate,
                          child: Text(
                            due == null
                                ? l10n.addFollowUpDate
                                : l10n.followUpAt(
                                    dueHasTime
                                        ? format.dateTime(due!)
                                        : format.date(due!),
                                  ),
                          ),
                        ),
                      ],
                    ),
                    if (timestamp.isAfter(now))
                      _Hint(
                        key: const Key('future-date-hint'),
                        l10n.futureDateHint,
                      ),
                    if (due != null)
                      Wrap(
                        alignment: WrapAlignment.center,
                        children: [
                          TextButton(
                            key: const Key('follow-up-time'),
                            onPressed: _pickDueTime,
                            child: Text(
                              dueHasTime ? l10n.changeDueTime : l10n.addDueTime,
                            ),
                          ),
                          if (dueHasTime)
                            TextButton(
                              onPressed: () => setState(() {
                                due = DateTime(due!.year, due!.month, due!.day);
                                dueHasTime = false;
                                reopeningFollowUp = true;
                              }),
                              child: Text(l10n.removeTime),
                            ),
                          TextButton(
                            onPressed: () => setState(() {
                              due = null;
                              dueHasTime = false;
                              reopeningFollowUp = true;
                            }),
                            child: Text(l10n.removeFollowUp),
                          ),
                        ],
                      ),
                    if (due != null &&
                        DateUtils.dateOnly(due!)
                            .isBefore(DateUtils.dateOnly(timestamp)))
                      _Hint(
                        key: const Key('follow-up-before-hint'),
                        l10n.followUpBeforeHint,
                      ),
                    if (due != null && !dueHasTime)
                      Text(
                        l10n.noTimeHint,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    if (widget.existing?.followUp?.status ==
                            FollowUpStatus.completed &&
                        !reopeningFollowUp)
                      Text(l10n.completedHint),
                    if (!pinActions) ...[
                      if (error != null) ErrorText(error!),
                      const SizedBox(height: AppSpace.s),
                      _saveButton(),
                      if (widget.existing != null) ...[
                        const SizedBox(height: AppSpace.s),
                        _deleteButton(context),
                      ],
                    ],
                  ],
                ),
              ),
            ),
            if (pinActions)
              Padding(
                padding: EdgeInsets.symmetric(
                  vertical: compact ? AppSpace.s : AppSpace.l,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (error != null) ErrorText(error!),
                    OverflowBar(
                      alignment: widget.existing == null
                          ? MainAxisAlignment.end
                          : MainAxisAlignment.spaceBetween,
                      overflowAlignment: OverflowBarAlignment.end,
                      spacing: AppSpace.s,
                      overflowSpacing: AppSpace.s,
                      children: [
                        if (widget.existing != null) _deleteButton(context),
                        _saveButton(),
                      ],
                    ),
                  ],
                ),
              ),
            // Above an on-screen keyboard, which hides the form's own Save
            // (#67). Not with a hardware keyboard: nothing is hidden then.
            if (widget.keyboardUp)
              _KeyboardBar(
                saving: saving,
                onSave: save,
                onFollowUp: _pickFollowUpDate,
                onDone: () => FocusScope.of(context).unfocus(),
              ),
          ],
        ),
      ),
    );
  }
}

/// A non-blocking warning: an icon and words, not an error (#89).
class _Hint extends StatelessWidget {
  const _Hint(this.message, {super.key});
  final String message;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      liveRegion: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.info_outline, size: 18, color: theme.colorScheme.tertiary),
          const SizedBox(width: 8),
          Flexible(child: Text(message, style: theme.textTheme.bodySmall)),
        ],
      ),
    );
  }
}

/// Save, Follow-up and Done just above the on-screen keyboard (#67). Each
/// runs the editor's own handler: Save validates and saves once.
class _KeyboardBar extends StatelessWidget {
  const _KeyboardBar({
    required this.saving,
    required this.onSave,
    required this.onFollowUp,
    required this.onDone,
  });
  final bool saving;
  final VoidCallback onSave;
  final VoidCallback onFollowUp;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) => Material(
    key: const Key('editor-keyboard-bar'),
    color: Theme.of(context).colorScheme.surfaceContainerHigh,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Wrap(
        alignment: WrapAlignment.end,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          TextButton.icon(
            onPressed: onDone,
            icon: const Icon(Icons.keyboard_hide_outlined),
            label: Text(context.l10n.done),
          ),
          TextButton.icon(
            onPressed: onFollowUp,
            icon: const Icon(Icons.event_outlined),
            label: Text(context.l10n.followUp),
          ),
          FilledButton.icon(
            onPressed: saving ? null : onSave,
            icon: const Icon(Icons.check),
            label: Text(context.l10n.save),
          ),
        ],
      ),
    ),
  );
}
