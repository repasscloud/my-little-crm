import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/status_views.dart';
import '../../domain/crm_service.dart';
import '../../domain/models.dart';
import '../interactions/interaction_editor.dart';
import '../interactions/timeline_meta.dart';
import '../../core/log.dart';

enum _Status { initial, loading, results, noMatches, cleared, error }

/// Searches as the user types: input is debounced, every keystroke discards
/// outstanding requests, and results arrive a page at a time already joined
/// with their party (#69).
class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    required this.service,
    this.controller,
    this.pageSize = 50,
    this.debounce = const Duration(milliseconds: 250),
    this.focusNode,
  });
  final CrmService service;

  /// The search box's focus, owned by the caller (the shell focuses it for
  /// Command/Control+F, #71).
  final FocusNode? focusNode;

  /// The query text, owned by the caller so it outlives this screen (the home
  /// shell keeps it across layout and destination changes, #64).
  final TextEditingController? controller;
  final int pageSize;

  /// How long typing must pause before the query runs.
  final Duration debounce;
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  TextEditingController? _ownController;
  TextEditingController get _controller =>
      widget.controller ?? (_ownController ??= TextEditingController());

  final List<SearchEntry> _entries = [];
  _Status _status = _Status.initial;

  /// The query the shown results (or message) belong to.
  String _query = '';

  /// Bumped by every keystroke, retry and refresh: a response is only shown
  /// if no newer request has started since it was sent.
  int _generation = 0;
  Timer? _debounce;
  bool _hasMore = false;
  bool _loadingMore = false;
  bool _loadMoreFailed = false;

  /// Set while a refresh replaces the shown rows: their cursor is stale, so
  /// no further page may start from it until the new rows arrive.
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    // Re-run the query after any edit, move, delete or undo.
    widget.service.revision.addListener(_refresh);
    // Typing and the caller's own edits (Escape clears it, #71) both arrive
    // through the controller.
    _controller.addListener(_onControllerText);
    final initial = _text = _controller.text;
    if (initial.trim().isNotEmpty) {
      _status = _Status.loading;
      _run(initial, ++_generation);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    widget.service.revision.removeListener(_refresh);
    _controller.removeListener(_onControllerText);
    _ownController?.dispose();
    super.dispose();
  }

  /// The text last seen, so selection-only changes are ignored.
  String _text = '';

  void _onControllerText() {
    final text = _controller.text;
    if (text == _text) return;
    _text = text;
    _onChanged(text);
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    final generation = ++_generation;
    if (value.trim().isEmpty) {
      setState(() {
        _entries.clear();
        _status = _status == _Status.initial
            ? _Status.initial
            : _Status.cleared;
        _query = '';
        _hasMore = _loadingMore = _loadMoreFailed = _refreshing = false;
      });
      return;
    }
    setState(() => _status = _Status.loading);
    _debounce = Timer(widget.debounce, () => _run(value, generation));
  }

  /// Runs the current query again at once, keeping as many rows as are shown.
  void _refresh() {
    final text = _controller.text;
    if (text.trim().isEmpty) return;
    _debounce?.cancel();
    _refreshing = true;
    final limit = _entries.length > widget.pageSize
        ? _entries.length
        : widget.pageSize;
    _run(text, ++_generation, limit: limit);
  }

  void _retry() {
    setState(() => _status = _Status.loading);
    _refresh();
  }

  Future<void> _run(String query, int generation, {int? limit}) async {
    final size = limit ?? widget.pageSize;
    try {
      final page = await widget.service.searchPage(query, limit: size);
      if (!mounted || generation != _generation) return;
      setState(() {
        _entries
          ..clear()
          ..addAll(page);
        _query = query;
        _status = page.isEmpty ? _Status.noMatches : _Status.results;
        _hasMore = page.length == size;
        _loadingMore = _loadMoreFailed = _refreshing = false;
      });
    } catch (error, stackTrace) {
      logError('search_screen: search failed', error, stackTrace);
      if (!mounted || generation != _generation) return;
      setState(() {
        _entries.clear();
        _query = query;
        _status = _Status.error;
        _hasMore = _loadingMore = _loadMoreFailed = _refreshing = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_status != _Status.results ||
        _refreshing ||
        !_hasMore ||
        _loadingMore ||
        _loadMoreFailed) {
      return;
    }
    final generation = _generation;
    setState(() => _loadingMore = true);
    try {
      final page = await widget.service.searchPage(
        _query,
        limit: widget.pageSize,
        after: SearchCursor.after(_entries.last),
      );
      if (!mounted || generation != _generation) return;
      setState(() {
        _entries.addAll(page);
        _hasMore = page.length == widget.pageSize;
        _loadingMore = false;
      });
    } catch (error, stackTrace) {
      logError('search_screen: load more failed', error, stackTrace);
      if (!mounted || generation != _generation) return;
      setState(() {
        _loadingMore = false;
        _loadMoreFailed = true;
      });
    }
  }

  void _retryMore() {
    setState(() => _loadMoreFailed = false);
    _loadMore();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: TextField(
          controller: _controller,
          focusNode: widget.focusNode,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Search conversations',
            prefixIcon: Icon(Icons.search),
            border: OutlineInputBorder(),
          ),
        ),
      ),
      // Refining a query keeps the previous rows until the new ones arrive.
      if (_status == _Status.loading && _entries.isNotEmpty)
        const LinearProgressIndicator(semanticsLabel: 'Searching'),
      Expanded(child: _body(context)),
    ],
  );

  Widget _body(BuildContext context) {
    switch (_status) {
      case _Status.initial:
        return const EmptyView(
          icon: Icons.manage_search,
          title: 'Search your records',
          message: 'Search by party, contact, summary or reference number.',
        );
      case _Status.cleared:
        return Semantics(
          liveRegion: true,
          child: const EmptyView(
            icon: Icons.manage_search,
            title: 'Search your records',
            message: 'Search cleared. Type to search again.',
          ),
        );
      case _Status.noMatches:
        return Semantics(
          liveRegion: true,
          child: EmptyView(
            icon: Icons.search_off,
            title: 'No matches',
            message:
                'Nothing matches "${_query.trim()}". Check the spelling or '
                'try fewer words.',
          ),
        );
      case _Status.error:
        return ErrorView(
          message: 'Could not search. Please try again.',
          onRetry: _retry,
        );
      case _Status.loading when _entries.isEmpty:
        return const _Message(progress: true, text: 'Searching…');
      case _Status.loading:
      case _Status.results:
        return _results(context);
    }
  }

  Widget _results(BuildContext context) {
    final theme = Theme.of(context);
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.metrics.extentAfter < 600) _loadMore();
        return false;
      },
      child: ListView.builder(
        // Room under the last row for the floating Add button.
        padding: const EdgeInsets.only(bottom: 96),
        itemCount: _entries.length + (_hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == _entries.length) return _moreRow();
          final entry = _entries[index];
          final item = entry.interaction;
          return ListTile(
            key: ValueKey(item.id),
            // Party, then what was said, then when and how (#70).
            title: Text(entry.party.name, style: theme.textTheme.titleMedium),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: AppSpace.xs),
                Text(
                  item.summary,
                  style: TextStyle(color: theme.colorScheme.onSurface),
                ),
                const SizedBox(height: AppSpace.xs),
                TimelineMeta(interaction: item),
              ],
            ),
            onTap: () => editInteraction(
              context,
              widget.service,
              existing: item,
              partyName: entry.party.name,
            ),
          );
        },
      ),
    );
  }

  Widget _moreRow() {
    if (_loadMoreFailed) {
      return _Message(
        text: 'Could not load more results.',
        action: TextButton(onPressed: _retryMore, child: const Text('Retry')),
      );
    }
    // Also covers a first page too short to scroll.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadMore();
    });
    return const Padding(
      padding: EdgeInsets.all(16),
      child: Center(
        child: CircularProgressIndicator(
          semanticsLabel: 'Loading more results',
        ),
      ),
    );
  }
}

/// A centred status line, announced to screen readers when it changes.
class _Message extends StatelessWidget {
  const _Message({required this.text, this.action, this.progress = false});
  final String text;
  final Widget? action;
  final bool progress;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (progress) ...[
            const CircularProgressIndicator(),
            const SizedBox(height: 12),
          ],
          Semantics(
            liveRegion: true,
            child: Text(text, textAlign: TextAlign.center),
          ),
          ?action,
        ],
      ),
    ),
  );
}
