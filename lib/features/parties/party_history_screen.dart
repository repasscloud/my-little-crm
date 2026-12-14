import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:iphone_duo/iphone_duo.dart';

import '../../core/date_format.dart';
import '../../core/reveal_selected.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/status_views.dart';
import '../../domain/crm_service.dart';
import '../../domain/models.dart';
import '../export/history_export_service.dart';
import '../interactions/interaction_editor.dart';
import '../interactions/timeline_meta.dart';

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
    } catch (_) {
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
      dateFormat: AppDateFormat.of(context),
    );
    try {
      final document = format == 'PDF'
          ? await exporter.exportPdf(party.id)
          : await exporter.exportJson(party.id);
      final saved = await exporter.save(document);
      if (context.mounted && saved) _message('History exported');
    } catch (error) {
      _message(
        error is StateError &&
                error.message == HistoryExportService.unsupportedPdfTextMessage
            ? HistoryExportService.unsupportedPdfTextMessage
            : 'Could not export history. Please try again.',
      );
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
    } catch (_) {
      _message('Could not rename. Please try again.');
    }
  }

  Future<void> _chooseMergeTarget() async {
    final List<Party> others;
    try {
      others = (await service.parties.list())
          .where((p) => p.id != party.id)
          .toList();
    } catch (_) {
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
    final count = await service.partyInteractionCount(party.id);
    final ok = await _confirm(
      title: 'Merge into "${target.name}"?',
      body:
          '${_interactions(count)} will move from "${party.name}" to '
          '"${target.name}", and "${party.name}" will be removed.',
      action: 'Merge',
    );
    if (ok) await _merge(target);
  }

  Future<void> _merge(Party target) async {
    _leaving = true;
    try {
      await service.mergeParties(source: party.id, target: target.id);
      _message('Merged into ${target.name}');
      if (mounted) _leave(target);
    } catch (_) {
      _leaving = false;
      _message('Could not merge. Please try again.');
    }
  }

  Future<void> _delete() async {
    final int count;
    try {
      count = await service.partyInteractionCount(party.id);
    } catch (_) {
      _message('Could not delete. Please try again.');
      return;
    }
    final ok = await _confirm(
      title: 'Delete "${party.name}"?',
      body: count == 0
          ? 'This party has no interactions. This cannot be undone.'
          : 'This also deletes ${_interactions(count)}. This cannot be undone.',
      action: count == 0 ? 'Delete party' : 'Delete party and $count',
    );
    if (!ok) return;
    _leaving = true;
    try {
      await service.deleteParty(party.id);
      _message('Deleted ${party.name}');
      if (mounted) _leave(null);
    } catch (_) {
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
              builder: (context) {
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
                return ListView(
                  // Lay out every row of a highlighted history (one party's, so
                  // bounded) so the highlighted one can be scrolled into view
                  // wherever it is (#66).
                  scrollCacheExtent: widget.highlight == null
                      ? null
                      : const ScrollCacheExtent.pixels(100000),
                  children: [
                    for (final item in snapshot.data!)
                      RevealSelected(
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
                                    if (item.contactName != null)
                                      item.contactName!,
                                    ...item.referenceNumbers,
                                    if (item.commitment != null)
                                      item.commitment!,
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
                          trailing: const Icon(
                            Icons.edit_outlined,
                            semanticLabel: 'Edit',
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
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
