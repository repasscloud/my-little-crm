import 'package:flutter/material.dart';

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
  });
  final CrmService service;

  /// Report the tapped party instead of pushing its history.
  final ValueChanged<Party>? onSelect;
  final PartyId? selectedId;

  /// Whether rows show a chevron (they open a page); defaults to whether
  /// [onSelect] is null.
  final bool? showChevron;
  @override
  State<PartyListScreen> createState() => _PartyListScreenState();
}

class _PartyListScreenState extends State<PartyListScreen> {
  late Future<List<Party>> _parties = widget.service.parties.list();
  CrmService get service => widget.service;

  @override
  void initState() {
    super.initState();
    service.revision.addListener(_refresh);
  }

  @override
  void dispose() {
    service.revision.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (!mounted) return;
    setState(() {
      _parties = service.parties.list();
    });
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Party>>(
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
        body = const EmptyView(
          key: ValueKey('empty'),
          icon: Icons.people_outline,
          title: 'No parties yet',
          message:
              'A party is a company or person you deal with. It appears here '
              'when you record an interaction with it.',
        );
      } else {
        body = KeyedSubtree(
          key: const ValueKey('list'),
          child: _list(context, snapshot.data!),
        );
      }
      return StateSwitcher(child: body);
    },
  );

  Widget _list(BuildContext context, List<Party> parties) => ListView(
    // Room under the last row for the floating Add button.
    padding: const EdgeInsets.fromLTRB(AppSpace.s, AppSpace.s, AppSpace.s, 96),
    children: [
      for (final party in parties)
        RevealSelected(
          selected: party.id == widget.selectedId,
          child: ListTile(
            leading: ExcludeSemantics(
              child: CircleAvatar(
                child: Text(
                  party.name.isEmpty
                      ? '?'
                      : party.name.characters.first.toUpperCase(),
                ),
              ),
            ),
            title: Text(
              party.name,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            selected: party.id == widget.selectedId,
            trailing: widget.showChevron ?? widget.onSelect == null
                ? const Icon(Icons.chevron_right)
                : null,
            onTap: () {
              if (widget.onSelect != null) {
                widget.onSelect!(party);
                return;
              }
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      PartyHistoryScreen(service: service, party: party),
                ),
              );
            },
          ),
        ),
    ],
  );
}
