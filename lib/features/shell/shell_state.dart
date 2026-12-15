import 'package:flutter/material.dart';

import '../../domain/crm_service.dart';
import '../../domain/models.dart';

/// The home destinations, in navigation order.
enum ShellDestination { interactions, followUps, parties, search }

/// Navigation state that has to outlive any one layout (#64).
///
/// The shell switches widget trees at the 600 and 840 breakpoints (a folded or
/// unfolded iPhone Duo, a rotation, Split View, a resized desktop window). It
/// owns one [ShellState] for its whole life, so the destination, the selected
/// records, the search query and the saved scroll offsets survive every
/// switch instead of living in widgets that are rebuilt from scratch.
class ShellState extends ChangeNotifier {
  ShellState(this.service);
  final CrmService service;

  /// The search box text; the search screen is handed this controller.
  final searchQuery = TextEditingController();

  /// The search box's focus, so Command/Control+F can focus it (#71).
  final searchFocus = FocusNode(debugLabel: 'search');

  /// Scroll offsets of the lists, kept across layout and destination changes
  /// (lists are keyed with [PageStorageKey]s).
  final bucket = PageStorageBucket();

  var _destination = ShellDestination.interactions;
  Party? _interactionParty;
  InteractionId? _selectedInteraction;
  Party? _selectedParty;
  var _verifying = 0;
  var _disposed = false;

  ShellDestination get destination => _destination;

  /// The party whose history shows the selected interaction.
  Party? get interactionParty => _interactionParty;

  /// The interaction selected on the Interactions destination.
  InteractionId? get selectedInteraction => _selectedInteraction;

  /// The party selected on the Parties destination.
  Party? get selectedParty => _selectedParty;

  /// The party whose history is the detail of [destination], if any.
  Party? detailParty(ShellDestination destination) => switch (destination) {
    ShellDestination.interactions => _interactionParty,
    ShellDestination.parties => _selectedParty,
    _ => null,
  };

  set destination(ShellDestination value) {
    if (value == _destination) return;
    _destination = value;
    notifyListeners();
  }

  void selectInteraction(Party party, InteractionId id) {
    _interactionParty = party;
    _selectedInteraction = id;
    notifyListeners();
  }

  void selectParty(Party party) {
    _selectedParty = party;
    notifyListeners();
  }

  /// Replaces the detail party of [destination]: the merge target after a
  /// merge, or null to clear the selection (deleted, or closed with Back).
  void setDetailParty(ShellDestination destination, Party? party) {
    switch (destination) {
      case ShellDestination.interactions:
        _interactionParty = party;
        if (party == null) _selectedInteraction = null;
      case ShellDestination.parties:
        _selectedParty = party;
      default:
        return;
    }
    notifyListeners();
  }

  /// Re-reads the selected records after a change to the ledger: deleted
  /// records are deselected and renamed parties pick up their new name.
  ///
  /// A party shown in a [displayed] detail is not deselected here, because its
  /// history screen reports its own deletion or merge (with the merge target)
  /// through [setDetailParty]; deselecting it first would lose the target.
  Future<void> verifySelections({
    Set<ShellDestination> displayed = const {},
  }) async {
    final generation = ++_verifying;
    final interactionParty = _interactionParty;
    final interaction = _selectedInteraction;
    final party = _selectedParty;
    final Interaction? currentInteraction;
    Party? currentInteractionParty;
    final Party? currentParty;
    try {
      currentInteraction = interaction == null
          ? null
          : await service.getInteraction(interaction);
      currentInteractionParty = interactionParty == null
          ? null
          : await service.parties.get(interactionParty.id);
      if (currentInteraction != null &&
          interactionParty != null &&
          currentInteraction.partyId != interactionParty.id) {
        // The interaction moved to another party (edited, or its party was
        // merged away): follow it, also while the detail is shown, so the
        // pane shows the history that holds the selected row.
        currentInteractionParty = await service.parties.get(
          currentInteraction.partyId,
        );
      }
      currentParty = party == null ? null : await service.parties.get(party.id);
    } catch (_) {
      return; // Keep the selection; the screens report storage failures.
    }
    if (_disposed || generation != _verifying) return;
    var changed = false;
    if (interaction != null &&
        currentInteraction == null &&
        _selectedInteraction == interaction) {
      _selectedInteraction = null;
      changed = true;
    }
    if (interactionParty != null &&
        identical(_interactionParty, interactionParty)) {
      final next = _refreshed(
        interactionParty,
        currentInteractionParty,
        keepMissing: displayed.contains(ShellDestination.interactions),
      );
      if (!identical(next, interactionParty)) {
        _interactionParty = next;
        if (next == null) _selectedInteraction = null;
        changed = true;
      }
    }
    if (party != null && identical(_selectedParty, party)) {
      final next = _refreshed(
        party,
        currentParty,
        keepMissing: displayed.contains(ShellDestination.parties),
      );
      if (!identical(next, party)) {
        _selectedParty = next;
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }

  static Party? _refreshed(
    Party selected,
    Party? current, {
    required bool keepMissing,
  }) {
    if (current == null) return keepMissing ? selected : null;
    if (current.id == selected.id && current.name == selected.name) {
      return selected;
    }
    return current;
  }

  @override
  void dispose() {
    _disposed = true;
    searchQuery.dispose();
    searchFocus.dispose();
    super.dispose();
  }
}
