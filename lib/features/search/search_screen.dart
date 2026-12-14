import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/status_views.dart';
import '../../domain/crm_service.dart';
import '../../domain/models.dart';
import '../interactions/interaction_editor.dart';
import '../interactions/timeline_meta.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    required this.service,
    this.controller,
    this.focusNode,
  });
  final CrmService service;

  /// The search box's focus, owned by the caller (the shell focuses it for
  /// Command/Control+F, #71).
  final FocusNode? focusNode;

  /// The query text, owned by the caller so it outlives this screen (the home
  /// shell keeps it across layout and destination changes, #64).
  final TextEditingController? controller;
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  List<Interaction> _results = const [];
  int _generation = 0;
  String _query = '';
  String? _error;

  @override
  void initState() {
    super.initState();
    // Re-run the query after any edit, move, delete or undo.
    widget.service.revision.addListener(_rerun);
    // The caller can change the text too (Escape clears it, #71).
    widget.controller?.addListener(_onControllerText);
    final initial = widget.controller?.text ?? '';
    if (initial.trim().isNotEmpty) _search(initial);
  }

  @override
  void dispose() {
    widget.service.revision.removeListener(_rerun);
    widget.controller?.removeListener(_onControllerText);
    super.dispose();
  }

  void _onControllerText() {
    final text = widget.controller!.text;
    if (text != _query) _search(text);
  }

  void _rerun() => _search(_query);

  Future<void> _search(String value) async {
    _query = value;
    final generation = ++_generation;
    try {
      final results = value.trim().isEmpty
          ? <Interaction>[]
          : await widget.service.searchInteractions(value);
      if (mounted && generation == _generation) {
        setState(() {
          _results = results;
          _error = null;
        });
      }
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() {
          _results = const [];
          _error = 'Could not search. Please try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: TextField(
          controller: widget.controller,
          focusNode: widget.focusNode,
          autofocus: true,
          // A caller's controller is followed through its listener.
          onChanged: widget.controller == null ? _search : null,
          decoration: const InputDecoration(
            labelText: 'Search conversations',
            prefixIcon: Icon(Icons.search),
          ),
        ),
      ),
      if (_error != null)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.l),
          child: ErrorText(_error!),
        ),
      Expanded(
        child: _query.trim().isEmpty
            ? const EmptyView(
                icon: Icons.manage_search,
                title: 'Search your records',
                message:
                    'Find conversations by party, summary, contact, reference '
                    'number or commitment.',
              )
            : _results.isEmpty && _error == null
            ? EmptyView(
                icon: Icons.search_off,
                title: 'No matches',
                message:
                    'Nothing matches "${_query.trim()}". Check the '
                    'spelling or try fewer words.',
              )
            : ListView(
                // Room under the last row for the floating Add button.
                padding: const EdgeInsets.only(bottom: 96),
                children: [
                  for (final item in _results)
                    _Result(
                      key: ValueKey('${item.id}/${item.partyId}'),
                      item: item,
                      service: widget.service,
                    ),
                ],
              ),
      ),
    ],
  );
}

class _Result extends StatelessWidget {
  const _Result({super.key, required this.item, required this.service});
  final Interaction item;
  final CrmService service;
  @override
  Widget build(BuildContext context) => FutureBuilder<Party?>(
    future: service.parties.get(item.partyId),
    builder: (context, snapshot) => ListTile(
      // Party, then what was said, then when and how (#70).
      title: Text(
        snapshot.data?.name ?? 'Unknown party',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: AppSpace.xs),
          Text(
            item.summary,
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
          ),
          const SizedBox(height: AppSpace.xs),
          TimelineMeta(interaction: item),
        ],
      ),
      onTap: snapshot.data == null
          ? null
          : () => editInteraction(
              context,
              service,
              existing: item,
              partyName: snapshot.data!.name,
            ),
    ),
  );
}
