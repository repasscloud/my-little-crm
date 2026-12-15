import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:iphone_duo/iphone_duo.dart';

import '../../core/date_format.dart';
import '../../core/reveal_selected.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/status_views.dart';
import '../../domain/crm_service.dart';
import '../../domain/models.dart';
import '../export/export_progress.dart';
import '../export/history_export_service.dart';
import '../interactions/interaction_editor.dart';
import '../interactions/timeline_meta.dart';
import '../../core/log.dart';

enum _PartyAction { rename, merge, delete }

class PartyHistoryScreen extends StatefulWidget {
  const PartyHistoryScreen({
    super.key,
    required this.service,
    required this.party,
    this.embedded = false,
    this.highlight,
    this.onPartyChanged,
  });
  final CrmService service;
  final Party party;

  /// Shown as the detail pane of a two-pane layout rather than as a route.
  final bool embedded;

  /// An interaction to mark as selected (two-pane home list).
  final InteractionId? highlight;

  /// Called with the merge target after a merge, or null after the party is
  /// deleted, so the host can change its selection. When given, the host also
  /// decides what happens to a pushed screen (the home shell, #64); otherwise
  /// a pushed screen closes or replaces itself.
  final ValueChanged<Party?>? onPartyChanged;
  @override
  State<PartyHistoryScreen> createState() => _PartyHistoryScreenState();
}

class _PartyHistoryScreenState extends State<PartyHistoryScreen> {
  CrmService get service => widget.service;
  late Party party = widget.party;
  late Future<List<Interaction>> _history = service.partyHistory(party.id);

  /// Set while this screen merges or deletes its own party, so the change
  /// notification does not also close it; and once it has closed.
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    service.revision.addListener(_refresh);
  }

  @override
  void didUpdateWidget(covariant PartyHistoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.party.id != widget.party.id ||
        oldWidget.party.name != widget.party.name) {
      party = widget.party;
      _history = service.partyHistory(party.id);
    }
  }

  @override
  void dispose() {
    service.revision.removeListener(_refresh);
    super.dispose();
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    setState(() {
      _history = service.partyHistory(party.id);
    });
    try {
      final current = await service.parties.get(party.id);
      if (!mounted) return;
      if (current == null) {
        if (!_leaving) _leave(null);
      } else if (current.name != party.name) {
        setState(() => party = current);
      }
    } catch (error, stackTrace) {
      logError('party_history_screen: _refresh failed', error, stackTrace);
      // The history FutureBuilder reports storage failures with Retry.
    }
  }

  /// The party was merged away or deleted: show [next] or close.
  void _leave(Party? next) {
    _leaving = true;
    if (widget.embedded || widget.onPartyChanged != null) {
      widget.onPartyChanged?.call(next);
    } else if (next == null) {
      Navigator.of(context).maybePop();
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => PartyHistoryScreen(service: service, party: next),
        ),
      );
    }
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _export(BuildContext context, String format) async {
    final exporter = HistoryExportService(
      service,
      clock: service.clock,
      dateFormat: AppDateFormat.of(context),
    );
    try {
      final document = format == 'PDF'
          ? await withExportProgress(
              context,
              'Creating PDF…',
              () => exporter.exportPdf(party.id),
            )
          : await exporter.exportJson(party.id);
      final saved = await exporter.save(document);
      if (context.mounted && saved) _message('History exported');
    } catch (error, stackTrace) {
      logError('party_history_screen: _export failed', error, stackTrace);
      _message(switch (error) {
        StateError(:final message)
            when message == HistoryExportService.unsupportedPdfTextMessage =>
          message,
        PdfPageLimitException(:final message) => message,
        _ => 'Could not export history. Please try again.',
      });
    }
  }

  Future<void> _onAction(_PartyAction action) => switch (action) {
    _PartyAction.rename => _rename(),
    _PartyAction.merge => _chooseMergeTarget(),
    _PartyAction.delete => _delete(),
  };

  Future<void> _rename() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _RenameDialog(initial: party.name),
    );
    if (name == null || name.trim().isEmpty || name.trim() == party.name) {
      return;
    }
    try {
      final renamed = await service.renameParty(party.id, name);
      if (mounted) setState(() => party = renamed);
      _message('Renamed to ${renamed.name}');
    } on PartyNameConflict catch (conflict) {
      if (!mounted) return;
      final merge = await _confirm(
        title: '"${conflict.existing.name}" already exists',
        body:
            'Merge "${party.name}" into "${conflict.existing.name}" instead? '
            'All of its interactions will move there.',
        action: 'Merge',
      );
      if (merge) await _merge(conflict.existing);
    } catch (error, stackTrace) {
      logError('party_history_screen: _rename failed', error, stackTrace);
      _message('Could not rename. Please try again.');
    }
  }

  Future<void> _chooseMergeTarget() async {
    final List<Party> others;
    try {
      others = (await service.parties.list())
          .where((p) => p.id != party.id)
          .toList();
    } catch (error, stackTrace) {
      logError(
        'party_history_screen: _chooseMergeTarget failed',
        error,
        stackTrace,
      );
      _message('Could not load parties. Please try again.');
      return;
    }
    if (!mounted) return;
    if (others.isEmpty) {
      _message('There is no other party to merge into.');
      return;
    }
    final target = await showDialog<Party>(
      context: context,
      builder: (_) => _MergeTargetDialog(source: party, parties: others),
    );
    if (target == null || !mounted) return;
    final int count;
    try {
      count = await service.partyInteractionCount(party.id);
    } catch (error, stackTrace) {
      logError('party_history_screen: merge count failed', error, stackTrace);
      _message('Could not merge. Please try again.');
      return;
    }
    if (!mounted) return;
    final ok = await _confirm(
      title: 'Merge into "${target.name}"?',
      body:
          '${_interactions(count)} will move from "${party.name}" to '
          '"${target.name}", and "${party.name}" will be removed.',
      action: 'Merge',
    );
    if (ok) await _merge(target);
  }

  /// Shows [text] with an Undo action (#81). The messenger outlives this
  /// screen, so Undo still works after it has closed.
  void _offerUndo(String text, Future<void> Function() undo) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    void say(String text) =>
        messenger.showSnackBar(SnackBar(content: Text(text)));
    messenger.showSnackBar(
      SnackBar(
        content: Text(text),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () async {
            try {
              await undo();
              say('Undone');
            } on StateError catch (error, stackTrace) {
              logError('party_history_screen: undo refused', error, stackTrace);
              say(error.message);
            } catch (error, stackTrace) {
              logError('party_history_screen: undo failed', error, stackTrace);
              say('Could not undo. Please try again.');
            }
          },
        ),
      ),
    );
  }

  Future<void> _merge(Party target) async {
    // Undo runs after this screen has closed: it must not touch the State.
    final service = this.service;
    _leaving = true;
    try {
      final record = await service.mergeParties(
        source: party.id,
        target: target.id,
      );
      _offerUndo('Merged into ${target.name}', () => service.undoMerge(record));
      if (mounted) _leave(target);
    } catch (error, stackTrace) {
      logError('party_history_screen: _merge failed', error, stackTrace);
      _leaving = false;
      _message('Could not merge. Please try again.');
    }
  }

  Future<void> _delete() async {
    // Undo runs after this screen has closed: it must not touch the State.
    final service = this.service;
    final party = this.party;
    final int count;
    try {
      count = await service.partyInteractionCount(party.id);
    } catch (error, stackTrace) {
      logError('party_history_screen: _delete failed', error, stackTrace);
      _message('Could not delete. Please try again.');
      return;
    }
    final ok = await _confirm(
      title: 'Delete "${party.name}"?',
      body: count == 0
          ? 'This party has no interactions. You can undo this for a few '
                'seconds.'
          : 'This also deletes ${_interactions(count)}. You can undo this for '
                'a few seconds.',
      action: count == 0 ? 'Delete party' : 'Delete party and $count',
    );
    if (!ok) return;
    _leaving = true;
    try {
      final archive = await service.deleteParty(party.id);
      if (archive != null) {
        _offerUndo(
          'Deleted ${party.name}',
          () => service.undoDeleteParty(archive),
        );
      } else {
        _message('Deleted ${party.name}');
      }
      if (mounted) _leave(null);
    } catch (error, stackTrace) {
      logError('party_history_screen: _delete failed', error, stackTrace);
      _leaving = false;
      _message('Could not delete. Please try again.');
    }
  }

  static String _interactions(int count) =>
      count == 1 ? '1 interaction' : '$count interactions';

  Future<bool> _confirm({
    required String title,
    required String body,
    required String action,
  }) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // In the iPhone Duo's status bar column (#65) Back and the party's
      // actions stand under the clock, as iOS draws them.
      appBar: !widget.embedded && SideToolbar.show(context)
          ? DuoAppBar(
              title: Text(party.name),
              menu: [
                for (final format in ['PDF', 'JSON'])
                  DuoMenuItem(
                    title: 'Export $format',
                    icon: const Icon(Icons.ios_share),
                    systemImage: 'square.and.arrow.up',
                    onSelected: () => _export(context, format),
                  ),
                DuoMenuItem(
                  title: 'Rename',
                  icon: const Icon(Icons.edit_outlined),
                  systemImage: 'pencil',
                  onSelected: () => _onAction(_PartyAction.rename),
                ),
                DuoMenuItem(
                  title: 'Merge into another party',
                  icon: const Icon(Icons.merge_type),
                  systemImage: 'arrow.triangle.merge',
                  onSelected: () => _onAction(_PartyAction.merge),
                ),
                DuoMenuItem(
                  title: 'Delete party',
                  icon: const Icon(Icons.delete_outline),
                  systemImage: 'trash',
                  destructive: true,
                  onSelected: () => _onAction(_PartyAction.delete),
                ),
              ],
            )
          : AppBar(
              automaticallyImplyLeading: !widget.embedded,
              title: Text(party.name),
              actions: [
                PopupMenuButton<String>(
                  tooltip: 'Export history',
                  icon: const Icon(Icons.ios_share),
                  onSelected: (format) => _export(context, format),
                  itemBuilder: (_) => [
                    for (final format in ['PDF', 'JSON'])
                      PopupMenuItem(
                        value: format,
                        child: Text('Export $format'),
                      ),
                  ],
                ),
                PopupMenuButton<_PartyAction>(
                  tooltip: 'Party actions',
                  onSelected: _onAction,
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: _PartyAction.rename,
                      child: ListTile(
                        leading: Icon(Icons.edit_outlined),
                        title: Text('Rename'),
                      ),
                    ),
                    PopupMenuItem(
                      value: _PartyAction.merge,
                      child: ListTile(
                        leading: Icon(Icons.merge_type),
                        title: Text('Merge into another party'),
                      ),
                    ),
                    PopupMenuItem(
                      value: _PartyAction.delete,
                      child: ListTile(
                        leading: Icon(Icons.delete_outline),
                        title: Text('Delete party'),
                      ),
                    ),
                  ],
                ),
              ],
            ) as PreferredSizeWidget,
      body: SafeArea(
        top: false,
        bottom: false,
        child: FutureBuilder<List<Interaction>>(
          future: _history,
          builder: (context, snapshot) => StateSwitcher(
            child: Builder(
              key: ValueKey(
                snapshot.hasError
                    ? 'error'
                    : !snapshot.hasData
                    ? 'loading'
                    : snapshot.data!.isEmpty
                    ? 'empty'
                    : 'list',
              ),
              builder: (context) => _historyView(context, snapshot),
            ),
          ),
        ),
      ),
    );
  }

  Widget _historyView(
    BuildContext context,
    AsyncSnapshot<List<Interaction>> snapshot,
  ) {
    if (snapshot.hasError) {
      return ErrorView(
        message: 'Could not load history. Please try again.',
        onRetry: _refresh,
      );
    }
    if (!snapshot.hasData) {
      return const LoadingView(label: 'Loading history');
    }
    if (snapshot.data!.isEmpty) {
      return const EmptyView(
        icon: Icons.history,
        title: 'No interactions with this party',
        message:
            'Interactions recorded with this party, or moved to it, '
            'appear here.',
      );
    }
    return _HistoryList(
      items: snapshot.data!,
      highlight: widget.highlight,
      // Lazy rows (D1 #87); the highlighted one is built first and
      // stays in view when the width changes (C2 #66).
      itemBuilder: (context, item) => RevealSelected(
        selected: item.id == widget.highlight,
        child: ListTile(
          selected: item.id == widget.highlight,
          onTap: () => editInteraction(
            context,
            service,
            existing: item,
            partyName: party.name,
          ),
          // What was said first, then when and how, then the
          // details and the follow-up (#70).
          title: Text(
            item.summary,
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(fontWeight: FontWeight.w500),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppSpace.xs),
              TimelineMeta(interaction: item),
              if (item.contactName != null ||
                  item.referenceNumbers.isNotEmpty ||
                  item.commitment != null) ...[
                const SizedBox(height: AppSpace.xs),
                Text(
                  [
                    if (item.contactName != null) item.contactName!,
                    ...item.referenceNumbers,
                    if (item.commitment != null) item.commitment!,
                  ].join('\n'),
                ),
              ],
              if (item.followUp != null) ...[
                const SizedBox(height: AppSpace.xs),
                FollowUpLine(
                  followUp: item.followUp!,
                  now: service.clock.now(),
                ),
              ],
            ],
          ),
          trailing: const Icon(Icons.edit_outlined, semanticLabel: 'Edit'),
        ),
      ),
    );
  }
}

/// The history rows, built lazily (#87).
///
/// Rows vary in height, so a lazy list cannot jump to a far row without laying
/// out every row before it. Instead the highlighted row's index splits the
/// list in two around a centre sliver: the rows from the highlight on grow
/// down from a point near the top of the viewport, and the earlier rows grow
/// up above it. Only the rows on screen are ever built, and the highlight is
/// on screen however tall the rows before it are.
class _HistoryList extends StatefulWidget {
  const _HistoryList({
    required this.items,
    required this.highlight,
    required this.itemBuilder,
  });
  final List<Interaction> items;
  final InteractionId? highlight;
  final Widget Function(BuildContext context, Interaction item) itemBuilder;
  @override
  State<_HistoryList> createState() => _HistoryListState();
}

class _HistoryListState extends State<_HistoryList> {
  /// Where the highlighted row sits, as a fraction of the viewport height.
  static const _anchor = 0.3;

  final _controller = ScrollController();
  final _before = GlobalKey();
  var _center = GlobalKey();

  /// Set once the whole list is measured to fit on screen: then it is shown
  /// from the top, which also shows the highlight.
  var _fits = false;
  late Map<InteractionId, int> _indexOf = _index(widget.items);

  static Map<InteractionId, int> _index(List<Interaction> items) => {
    for (var i = 0; i < items.length; i++) items[i].id: i,
  };

  @override
  void initState() {
    super.initState();
    _settle(reset: false);
  }

  @override
  void didUpdateWidget(covariant _HistoryList oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldIndex = _indexOf[oldWidget.highlight];
    if (!identical(oldWidget.items, widget.items)) {
      _indexOf = _index(widget.items);
    }
    if (oldWidget.highlight != widget.highlight ||
        _indexOf[widget.highlight] != oldIndex ||
        (_fits && widget.items.length > oldWidget.items.length)) {
      // A new highlight, or it moved, or a list that fitted has grown.
      _center = GlobalKey();
      _fits = false;
      _settle(reset: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// After the next layout: start from the (new) highlight if [reset], then
  /// close any gap above the first row or below the last.
  void _settle({required bool reset}) {
    if (widget.highlight == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_controller.hasClients) return;
      final position = _controller.position;
      if (reset && position.pixels != 0) {
        position.jumpTo(0);
        _settle(reset: false);
        return;
      }
      if (_fits || (_indexOf[widget.highlight] ?? 0) == 0) return;
      double? extent(GlobalKey key) =>
          (key.currentContext?.findRenderObject() as RenderSliver?)
              ?.geometry
              ?.scrollExtent;
      // Each extent is exact whenever it is shorter than the space it has.
      final before = extent(_before);
      final after = extent(_center);
      if (before == null || after == null) return;
      final viewport = position.viewportDimension;
      final above = viewport * _anchor;
      if (before + after <= viewport) {
        setState(() => _fits = true);
        _settle(reset: true);
      } else if (before < above) {
        position.jumpTo(above - before);
      } else if (after < viewport - above) {
        position.jumpTo(after - (viewport - above));
      }
    });
  }

  Widget _row(BuildContext context, int index) {
    final item = widget.items[index];
    return KeyedSubtree(
      key: ValueKey(item.id),
      child: widget.itemBuilder(context, item),
    );
  }

  int? _findChild(Key key, {required int start, required bool up}) {
    final index = _indexOf[(key as ValueKey<InteractionId>).value];
    if (index == null) return null;
    final offset = up ? start - 1 - index : index - start;
    return offset < 0 ? null : offset;
  }

  @override
  Widget build(BuildContext context) {
    final start = _fits ? 0 : _indexOf[widget.highlight] ?? 0;
    return CustomScrollView(
      controller: _controller,
      center: _center,
      anchor: start > 0 ? _anchor : 0,
      slivers: [
        SliverList.builder(
          key: _before,
          itemCount: start,
          findChildIndexCallback: (key) =>
              _findChild(key, start: start, up: true),
          itemBuilder: (context, i) => _row(context, start - 1 - i),
        ),
        SliverList.builder(
          key: _center,
          itemCount: widget.items.length - start,
          findChildIndexCallback: (key) =>
              _findChild(key, start: start, up: false),
          itemBuilder: (context, i) => _row(context, start + i),
        ),
        // The screen's SafeArea leaves the bottom inset (the home indicator)
        // to the list, as ListView did, so the last row scrolls clear of it.
        SliverToBoxAdapter(
          child: SizedBox(height: MediaQuery.paddingOf(context).bottom),
        ),
      ],
    );
  }
}

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.initial});
  final String initial;
  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final _controller = TextEditingController(text: widget.initial);
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Rename party'),
    content: TextField(
      key: const Key('rename-party'),
      controller: _controller,
      autofocus: true,
      decoration: const InputDecoration(labelText: 'Company or person'),
      onSubmitted: (value) => Navigator.pop(context, value),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _controller.text),
        child: const Text('Rename'),
      ),
    ],
  );
}

class _MergeTargetDialog extends StatefulWidget {
  const _MergeTargetDialog({required this.source, required this.parties});
  final Party source;
  final List<Party> parties;
  @override
  State<_MergeTargetDialog> createState() => _MergeTargetDialogState();
}

class _MergeTargetDialogState extends State<_MergeTargetDialog> {
  String _filter = '';
  @override
  Widget build(BuildContext context) {
    final matches = widget.parties
        .where((p) => p.name.toLowerCase().contains(_filter.toLowerCase()))
        .toList();
    return AlertDialog(
      // Scrolls as a whole when a small window or large text leaves no room.
      scrollable: true,
      title: Text('Merge "${widget.source.name}" into…'),
      // Sized from the window, so it fits a small or zoomed screen (#84).
      content: SizedBox(
        width: double.maxFinite, // as wide as the dialog allows
        height: math.min(360, MediaQuery.sizeOf(context).height * 0.5),
        child: Column(
          children: [
            TextField(
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Find a party',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) => setState(() => _filter = value.trim()),
            ),
            Expanded(
              child: ListView(
                children: [
                  for (final party in matches)
                    ListTile(
                      title: Text(party.name),
                      onTap: () => Navigator.pop(context, party),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}
