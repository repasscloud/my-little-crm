import 'package:flutter/material.dart';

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
      if (snapshot.hasError) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Could not load parties. Please try again.'),
              TextButton(onPressed: _refresh, child: const Text('Retry')),
            ],
          ),
        );
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snapshot.data!.isEmpty) {
        return const Center(child: Text('No parties yet'));
      }
      final parties = snapshot.data!;
      // Built lazily with stable keys (#87).
      return ListView.builder(
        itemCount: parties.length,
        findChildIndexCallback: (key) {
          final index = parties.indexWhere(
            (p) => p.id == (key as ValueKey<PartyId>).value,
          );
          return index < 0 ? null : index;
        },
        itemBuilder: (context, index) {
          final party = parties[index];
          return ListTile(
            key: ValueKey(party.id),
            title: Text(party.name),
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
          );
        },
      );
    },
  );
}
