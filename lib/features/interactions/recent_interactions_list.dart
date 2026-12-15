import 'package:flutter/material.dart';

import '../../core/reveal_selected.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/status_views.dart';
import '../../domain/crm_service.dart';
import '../../domain/models.dart';
import 'communication_method_icon.dart';
import 'timeline_meta.dart';
import '../../core/log.dart';

/// The home list: newest interactions first, loaded a page at a time from
/// SQLite as the user scrolls, instead of the whole ledger (#39).
class RecentInteractionsList extends StatefulWidget {
  const RecentInteractionsList({
    super.key,
    required this.service,
    required this.onOpen,
    this.onCreate,
    this.selectedId,
    this.pageSize = 50,
  });
  final CrmService service;
  final ValueChanged<InteractionEntry> onOpen;

  /// Opens the editor for a first record, from the empty state.
  final VoidCallback? onCreate;
  final InteractionId? selectedId;
  final int pageSize;
  @override
  State<RecentInteractionsList> createState() => _RecentInteractionsListState();
}

class _RecentInteractionsListState extends State<RecentInteractionsList> {
  final List<InteractionEntry> _entries = [];
  bool _loading = false;
  bool _hasMore = true;
  bool _loaded = false;
  String? _error;

  /// A later page failed: no automatic retry until the user asks (#83).
  bool _pageFailed = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    widget.service.revision.addListener(_reload);
    _reload();
  }

  @override
  void dispose() {
    widget.service.revision.removeListener(_reload);
    super.dispose();
  }

  /// Reloads from the top, keeping as many rows as were already shown.
  Future<void> _reload() async {
    final generation = ++_generation;
    final limit = _entries.length > widget.pageSize
        ? _entries.length
        : widget.pageSize;
    _loading = true; // may run from initState; no rebuild needed yet
    try {
      final page = await widget.service.recentInteractions(limit: limit);
      if (!mounted || generation != _generation) return;
      setState(() {
        _entries
          ..clear()
          ..addAll(page);
        _hasMore = page.length == limit;
        _loaded = true;
        _loading = false;
        _error = null;
        _pageFailed = false;
      });
    } catch (error, stackTrace) {
      logError('recent_interactions_list: _reload failed', error, stackTrace);
      if (mounted && generation == _generation) {
        setState(() {
          _loading = false;
          _error = 'Could not load interactions. Please try again.';
        });
      }
    }
  }

  Future<void> _loadMore() async {
    if (_loading || !_hasMore || _entries.isEmpty || _pageFailed) return;
    final generation = ++_generation;
    setState(() => _loading = true);
    try {
      final page = await widget.service.recentInteractions(
        limit: widget.pageSize,
        after: RecentCursor.after(_entries.last.interaction),
      );
      if (!mounted || generation != _generation) return;
      setState(() {
        _entries.addAll(page);
        _hasMore = page.length == widget.pageSize;
        _loading = false;
      });
    } catch (error, stackTrace) {
      logError('recent_interactions_list: _loadMore failed', error, stackTrace);
      if (mounted && generation == _generation) {
        setState(() {
          _loading = false;
          _pageFailed = true;
        });
      }
    }
  }

  void _retryMore() {
    setState(() => _pageFailed = false);
    _loadMore();
  }

  @override
  Widget build(BuildContext context) => StateSwitcher(
    child: KeyedSubtree(key: ValueKey(_state), child: _body()),
  );

  String get _state => _error != null && _entries.isEmpty
      ? 'error'
      : !_loaded
      ? 'loading'
      : _entries.isEmpty
      ? 'empty'
      : 'list';

  Widget _body() {
    switch (_state) {
      case 'error':
        return ErrorView(message: _error!, onRetry: _reload);
      case 'loading':
        return const LoadingView(label: 'Loading interactions');
      case 'empty':
        return EmptyView(
          icon: Icons.forum_outlined,
          title: 'No interactions yet',
          message:
              'Record a call, email or visit, with any promise or follow-up '
              'that came out of it.',
          action: widget.onCreate == null
              ? null
              : FilledButton.icon(
                  onPressed: widget.onCreate,
                  icon: const Icon(Icons.add),
                  label: const Text('Record your first interaction'),
                ),
        );
    }
    final theme = Theme.of(context);
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.metrics.extentAfter < 600) _loadMore();
        return false;
      },
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.l,
          AppSpace.l,
          AppSpace.l,
          96,
        ),
        itemCount: _entries.length + (_hasMore ? 1 : 0),
        separatorBuilder: (context, index) =>
            const SizedBox(height: AppSpace.s),
        itemBuilder: (_, index) {
          if (index == _entries.length) {
            if (_pageFailed) {
              return Padding(
                padding: const EdgeInsets.all(AppSpace.s),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpace.s,
                  children: [
                    const ErrorText("Couldn't load more"),
                    TextButton(
                      onPressed: _retryMore,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              );
            }
            // Also covers a first page too short to scroll.
            WidgetsBinding.instance.addPostFrameCallback((_) => _loadMore());
            return const Padding(
              padding: EdgeInsets.all(AppSpace.l),
              child: LoadingView(label: 'Loading more interactions'),
            );
          }
          final entry = _entries[index];
          final selected = entry.interaction.id == widget.selectedId;
          return RevealSelected(
            selected: selected,
            child: Card(
              color: selected ? theme.colorScheme.secondaryContainer : null,
              child: ListTile(
                selected: selected,
                leading: ExcludeSemantics(
                  child: CircleAvatar(
                    backgroundColor: theme.colorScheme.primaryContainer,
                    foregroundColor: theme.colorScheme.onPrimaryContainer,
                    child: Icon(entry.interaction.method.icon, size: 20),
                  ),
                ),
                onTap: () => widget.onOpen(entry),
                // Party first, then what was said, then when and how (#70).
                title: Text(
                  entry.party.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: selected
                        ? theme.colorScheme.onSecondaryContainer
                        : null,
                  ),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: AppSpace.xs),
                    Text(
                      entry.interaction.summary,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: selected
                            ? theme.colorScheme.onSecondaryContainer
                            : theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: AppSpace.s),
                    TimelineMeta(interaction: entry.interaction),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
