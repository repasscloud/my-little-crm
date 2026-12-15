import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/date_format.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/status_views.dart';
import '../../domain/models.dart';
import '../../domain/crm_service.dart';
import 'communication_method_icon.dart';
import 'editor_fold.dart';
import '../../core/log.dart';

/// Windows at least this wide use a dialog instead of a bottom sheet (#31).
const editorDialogMinWidth = 600.0;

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
              ? _dialog(animation, child)
              : _sheet(context, animation, child),
        ),
      );
    },
  );

  Widget _dialog(Animation<double> animation, Widget child) => FadeTransition(
    opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
    child: SafeArea(
      child: Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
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
        padding: EdgeInsets.only(left: sides.left, right: sides.right),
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

class _InteractionEditorState extends State<InteractionEditor> {
  final form = GlobalKey<FormState>();
  final _partyFocus = FocusNode();
  final _summaryFocus = FocusNode();
  late final party = TextEditingController(text: widget.partyName);
  late final summary = TextEditingController(text: widget.existing?.summary);
  late final contact = TextEditingController(
    text: widget.existing?.contactName,
  );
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
  bool reopeningFollowUp = false;
  bool saving = false;

  /// The fields as opened, to tell whether anything has changed.
  late final List<Object?> _initial = _values;
  List<Object?> get _values => [
    party.text.trim(),
    summary.text,
    contact.text,
    references.text,
    commitment.text,
    timestamp,
    due,
    dueHasTime,
    method,
    // Re-picking a completed follow-up's date reopens it on save (#71).
    _followUpStatus,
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
        title: const Text('Discard changes?'),
        content: const Text('Your changes to this interaction are not saved.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep editing'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Discard'),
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
      if (existing == null) {
        await widget.service.createInteraction(
          CreateInteractionCommand(
            partyName: party.text,
            summary: summary.text,
            timestamp: timestamp.toUtc(),
            method: method,
            contactName: contact.text,
            referenceNumbers: referenceNumbers,
            commitment: commitment.text,
            followUpDueAt: followUp?.dueAt,
            followUpHasTime: dueHasTime,
          ),
        );
      } else {
        final partyText = party.text.trim();
        await widget.service.updateInteraction(
          UpdateInteractionCommand(
            summary: summary.text,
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
              ? interactionGoneMessage
              : 'Could not save. Please try again.';
        });
      }
    }
  }

  Future<void> _delete() async {
    final existing = widget.existing!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this interaction?'),
        content: const Text(
          'It will be removed from the party history and from search.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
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
          content: const Text('Interaction deleted'),
          action: SnackBarAction(
            label: 'Undo',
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
                  const SnackBar(
                    content: Text('Could not restore the interaction.'),
                  ),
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
          error = 'Could not delete. Please try again.';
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

  Widget _methodField() => DropdownButtonFormField<CommunicationMethod>(
    initialValue: method,
    isExpanded: true,
    decoration: const InputDecoration(labelText: 'Method'),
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
                child: Text(value.label, overflow: TextOverflow.ellipsis),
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
    decoration: const InputDecoration(labelText: 'Contact name (optional)'),
  );

  Widget _saveButton() => FilledButton(
    onPressed: saving ? null : save,
    child: const Text('Save interaction'),
  );

  Widget _deleteButton(BuildContext context) => TextButton.icon(
    onPressed: saving ? null : _delete,
    icon: const Icon(Icons.delete_outline),
    label: const Text('Delete interaction'),
    style: TextButton.styleFrom(
      foregroundColor: Theme.of(context).colorScheme.error,
    ),
  );

  Widget _form(BuildContext context, AppDateFormat format) {
    final now = widget.service.clock.now().toLocal();
    // A dialog keeps Save and Delete in view below the scrolling fields.
    // With the keyboard up, the keyboard bar has Save instead.
    final pinActions = widget.inDialog && !widget.keyboardUp;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        24,
        24,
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
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      widget.existing == null
                          ? 'New interaction'
                          : 'Edit interaction',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: AppSpace.l),
                    RawAutocomplete<Party>(
                      textEditingController: party,
                      focusNode: _partyFocus,
                      displayStringForOption: (value) => value.name,
                      optionsBuilder: (value) => value.text.trim().isEmpty
                          ? const Iterable<Party>.empty()
                          : _parties.where(
                              (p) => p.name.toLowerCase().contains(
                                value.text.trim().toLowerCase(),
                              ),
                            ),
                      fieldViewBuilder:
                          (context, controller, focusNode, onSubmitted) =>
                              TextFormField(
                                key: const Key('party-name'),
                                controller: controller,
                                focusNode: focusNode,
                                decoration: InputDecoration(
                                  labelText: 'Company or person',
                                  helperText: widget.existing == null
                                      ? null
                                      : 'Change this to move the interaction '
                                            'to another party',
                                ),
                                validator: (s) => s == null || s.trim().isEmpty
                                    ? 'Enter a company or person'
                                    : null,
                              ),
                      optionsViewBuilder: (context, onSelected, options) =>
                          Align(
                            alignment: Alignment.topLeft,
                            child: Material(
                              elevation: 4,
                              // As wide as the field and only as tall as its rows
                              // (at most a third of the window), not a fixed box (#84).
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxHeight:
                                      MediaQuery.sizeOf(context).height / 3,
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
                    ),
                    const SizedBox(height: AppSpace.l),
                    TextFormField(
                      key: const Key('summary'),
                      controller: summary,
                      focusNode: _summaryFocus,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'What was discussed?',
                      ),
                      validator: (s) => s == null || s.trim().isEmpty
                          ? 'Enter a discussion summary'
                          : null,
                    ),
                    const SizedBox(height: AppSpace.l),
                    // Side by side in a dialog, so the form fits more windows
                    // without scrolling; stacked for large text.
                    if (widget.inDialog &&
                        MediaQuery.textScalerOf(context).scale(1) <= 1.3)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: _methodField()),
                          const SizedBox(width: AppSpace.l),
                          Expanded(child: _contactField()),
                        ],
                      )
                    else ...[
                      _methodField(),
                      const SizedBox(height: AppSpace.l),
                      _contactField(),
                    ],
                    const SizedBox(height: AppSpace.l),
                    TextFormField(
                      controller: references,
                      decoration: const InputDecoration(
                        labelText: 'Reference numbers (comma separated)',
                      ),
                    ),
                    const SizedBox(height: AppSpace.l),
                    TextFormField(
                      controller: commitment,
                      decoration: const InputDecoration(
                        labelText: 'Agreement or promise (optional)',
                      ),
                    ),
                    const SizedBox(height: AppSpace.s),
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
                            'Occurred: ${format.dateTime(timestamp)}',
                          ),
                        ),
                        TextButton(
                          onPressed: _pickFollowUpDate,
                          child: Text(
                            due == null
                                ? 'Add follow-up date'
                                : 'Follow-up: ${dueHasTime ? format.dateTime(due!) : format.date(due!)}',
                          ),
                        ),
                      ],
                    ),
                    if (timestamp.isAfter(now))
                      const _Hint(
                        key: Key('future-date-hint'),
                        'This date is in the future. You can still save it.',
                      ),
                    if (due != null)
                      Wrap(
                        alignment: WrapAlignment.center,
                        children: [
                          TextButton(
                            key: const Key('follow-up-time'),
                            onPressed: _pickDueTime,
                            child: Text(
                              dueHasTime
                                  ? 'Change due time'
                                  : 'Add due time (optional)',
                            ),
                          ),
                          if (dueHasTime)
                            TextButton(
                              onPressed: () => setState(() {
                                due = DateTime(due!.year, due!.month, due!.day);
                                dueHasTime = false;
                                reopeningFollowUp = true;
                              }),
                              child: const Text('Remove time'),
                            ),
                          TextButton(
                            onPressed: () => setState(() {
                              due = null;
                              dueHasTime = false;
                              reopeningFollowUp = true;
                            }),
                            child: const Text('Remove follow-up'),
                          ),
                        ],
                      ),
                    if (due != null &&
                        DateUtils.dateOnly(due!)
                            .isBefore(DateUtils.dateOnly(timestamp)))
                      const _Hint(
                        key: Key('follow-up-before-hint'),
                        'The follow-up is before the interaction date.',
                      ),
                    if (due != null && !dueHasTime)
                      Text(
                        'Without a time, it is due by the end of that day.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    if (widget.existing?.followUp?.status ==
                            FollowUpStatus.completed &&
                        !reopeningFollowUp)
                      const Text(
                        'This follow-up is completed. Choose a date to reopen it.',
                      ),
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
                padding: const EdgeInsets.symmetric(vertical: AppSpace.l),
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
            label: const Text('Done'),
          ),
          TextButton.icon(
            onPressed: onFollowUp,
            icon: const Icon(Icons.event_outlined),
            label: const Text('Follow-up'),
          ),
          FilledButton.icon(
            onPressed: saving ? null : onSave,
            icon: const Icon(Icons.check),
            label: const Text('Save'),
          ),
        ],
      ),
    ),
  );
}
