import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/date_format.dart';
import '../../core/reveal_selected.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/status_views.dart';
import '../../domain/crm_service.dart';
import '../../domain/models.dart';
import 'party_history_screen.dart';

class PartyListScreen extends StatefulWidget {
  const PartyListScreen({
    super.key,
    required this.service,
    this.onSelect,
    this.selectedId,
    this.showChevron,
    this.debounce = const Duration(milliseconds: 250),
  });
  final CrmService service;

  /// Report the tapped party instead of pushing its history.
  final ValueChanged<Party>? onSelect;
  final PartyId? selectedId;

  /// Whether rows show a chevron (they open a page); defaults to whether
  /// [onSelect] is null.
  final bool? showChevron;

  /// How long typing in the filter must pause before the list reloads.
  final Duration debounce;
  @override
  State<PartyListScreen> createState() => _PartyListScreenState();
}

class _PartyListScreenState extends State<PartyListScreen> {
  CrmService get service => widget.service;
  final _filter = TextEditingController();
  Timer? _debounce;

  /// The filter the shown list was loaded with.
  String _applied = '';
  late Future<List<PartySummary>> _parties = service.partySummaries();

  @override
  void initState() {
    super.initState();
    service.revision.addListener(_refresh);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    service.revision.removeListener(_refresh);
    _filter.dispose();
    super.dispose();
  }

  /// Reloads with the current filter text. FutureBuilder only shows the
  /// latest future, so a slower earlier load can never replace it.
  void _refresh() {
    if (!mounted) return;
    _debounce?.cancel();
    setState(() {
      _applied = _filter.text.trim();
      _parties = service.partySummaries(filter: _applied);
    });
  }

  void _onFilterChanged(String value) {
    _debounce?.cancel();
    if (value.trim().isEmpty) {
      _refresh(); // clearing is immediate
    } else {
      setState(() {}); // shows the clear button
      _debounce = Timer(widget.debounce, _refresh);
    }
  }

  void _clearFilter() {
    _filter.clear();
    _refresh();
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _delete(Party party) async {
    final ok =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('Delete "${party.name}"?'),
            content: const Text(
              'This party has no interactions. This cannot be undone.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Delete party'),
              ),
            ],
          ),
        ) ??
        false;
    if (!ok) return;
    try {
      // An interaction may have been added since the list loaded.
      if (await service.partyInteractionCount(party.id) > 0) {
        _message('${party.name} has interactions now, so it was kept.');
        _refresh();
        return;
      }
      await service.deleteParty(party.id);
      _message('Deleted ${party.name}');
    } catch (_) {
      _message('Could not delete. Please try again.');
    }
  }

  void _open(Party party) {
    if (widget.onSelect != null) {
      widget.onSelect!(party);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PartyHistoryScreen(service: service, party: party),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: TextField(
          controller: _filter,
          onChanged: _onFilterChanged,
          decoration: InputDecoration(
            labelText: 'Filter parties',
            prefixIcon: const Icon(Icons.filter_list),
            border: const OutlineInputBorder(),
            suffixIcon: _filter.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear filter',
                    icon: const Icon(Icons.clear),
                    onPressed: _clearFilter,
                  ),
          ),
        ),
      ),
      Expanded(child: _list(context)),
    ],
  );

  Widget _list(BuildContext context) => FutureBuilder<List<PartySummary>>(
    future: _parties,
    builder: (context, snapshot) {
      final Widget body;
      if (snapshot.hasError) {
        body = ErrorView(
          key: const ValueKey('error'),
          message: 'Could not load parties. Please try again.',
          onRetry: _refresh,
        );
      } else if (!snapshot.hasData) {
        body = const LoadingView(
          key: ValueKey('loading'),
          label: 'Loading parties',
        );
      } else if (snapshot.data!.isEmpty) {
        body = _applied.isEmpty
            ? const EmptyView(
                key: ValueKey('empty'),
                icon: Icons.people_outline,
                title: 'No parties yet',
                message:
                    'A party is a company or person you deal with. It appears '
                    'here when you record an interaction with it.',
              )
            : EmptyView(
                key: const ValueKey('no-match'),
                icon: Icons.search_off,
                title: 'No parties match "$_applied".',
              );
      } else {
        body = KeyedSubtree(
          key: const ValueKey('list'),
          child: _rows(context, snapshot.data!),
        );
      }
      return StateSwitcher(child: body);
    },
  );

  Widget _rows(BuildContext context, List<PartySummary> parties) {
    final format = AppDateFormat.of(context);
    final chevron = widget.showChevron ?? widget.onSelect == null;
    // Built lazily with stable keys (#87).
    return ListView.builder(
      // Room under the last row for the floating Add button.
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s,
        AppSpace.s,
        AppSpace.s,
        96,
      ),
      itemCount: parties.length,
      findChildIndexCallback: (key) {
        final index = parties.indexWhere(
          (p) => p.party.id == (key as ValueKey<PartyId>).value,
        );
        return index < 0 ? null : index;
      },
      itemBuilder: (context, index) {
        final summary = parties[index];
        final party = summary.party;
        final count = summary.interactionCount;
        final counted = count == 1 ? '1 interaction' : '$count interactions';
        final last = summary.lastContact == null
            ? null
            : 'Last contact ${format.date(summary.lastContact!)}';
        // Keeps the selected row in view across resizes (C2 #66).
        return RevealSelected(
          key: ValueKey(party.id),
          selected: party.id == widget.selectedId,
          child: ListTile(
            selected: party.id == widget.selectedId,
            leading: ExcludeSemantics(
              child: CircleAvatar(
                child: Text(
                  party.name.isEmpty
                      ? '?'
                      : party.name.characters.first.toUpperCase(),
                ),
              ),
            ),
            // One spoken label: name, count and last contact.
            title: Text(
              party.name,
              style: Theme.of(context).textTheme.titleMedium,
              semanticsLabel: [
                party.name,
                if (count == 0) 'No interactions' else counted,
                ?last?.toLowerCase(),
              ].join(', '),
            ),
            subtitle: ExcludeSemantics(
              child: Text(count == 0 ? 'No interactions' : '$counted · $last'),
            ),
            trailing: count == 0 || chevron
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (count == 0)
                        IconButton(
                          tooltip: 'Delete ${party.name}',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _delete(party),
                        ),
                      if (chevron) const Icon(Icons.chevron_right),
                    ],
                  )
                : null,
            onTap: () => _open(party),
          ),
        );
      },
    );
  }
}
