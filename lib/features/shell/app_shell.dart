import 'package:flutter/material.dart';

import '../../domain/crm_service.dart';
import '../../domain/models.dart';
import '../export/ledger_transfer.dart';
import '../follow_ups/follow_ups_screen.dart';
import '../interactions/interaction_editor.dart';
import '../interactions/recent_interactions_list.dart';
import '../parties/party_history_screen.dart';
import '../parties/party_list_screen.dart';
import '../search/search_screen.dart';
import 'pane_layout.dart';
import 'shell_state.dart';
import 'window_size.dart';

/// The home navigation shell: Interactions, Follow-ups, Parties and Search.
///
/// Compact windows get a bottom navigation bar, wider ones a rail, and
/// expanded ones show the selected party history next to its list. The
/// layout follows the window's actual width and may change at any time
/// (#64), so everything the user would notice losing lives in [ShellState]
/// and in [GlobalKey]ed subtrees that keep their State when they move:
///
/// * Narrow → expanded while a party history is pushed over the shell: the
///   pushed route is removed and the same party (and interaction) is shown in
///   the detail pane.
/// * Expanded → narrow with a selection: the history is pushed again, so the
///   user keeps looking at the same record and Back returns to the list
///   (clearing the selection), exactly as if it had been opened there. If
///   something (an editor) is open above the shell, the push waits until it
///   closes. There is never more than one pushed history.
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.service});
  final CrmService service;
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  CrmService get service => widget.service;
  late final ShellState _state = ShellState(service);
  int _overdue = 0;

  // Each destination keeps its State (loaded rows, scroll position, focus,
  // results) when the layout around it changes.
  final _interactionsKey = GlobalKey(debugLabel: 'interactions');
  final _followUpsKey = GlobalKey(debugLabel: 'follow-ups');
  final _partiesKey = GlobalKey(debugLabel: 'parties');
  final _searchKey = GlobalKey(debugLabel: 'search');

  _ShellLayout? _layout;

  /// Whether the selected history shows beside its list rather than pushed.
  bool get _twoPane => _layout?.twoPane ?? false;

  /// The party history pushed over the shell in narrow windows.
  Route<void>? _historyRoute;
  ShellDestination? _historyDestination;

  /// Set when the window narrows with a selection: push its history as soon
  /// as the shell is the current route.
  bool _pushWhenCurrent = false;
  bool _reconcileScheduled = false;

  @override
  void initState() {
    super.initState();
    service.revision.addListener(_onRevision);
    _state.addListener(_onStateChanged);
    _refreshOverdue();
  }

  @override
  void dispose() {
    service.revision.removeListener(_onRevision);
    _state.removeListener(_onStateChanged);
    _state.dispose();
    super.dispose();
  }

  void _onStateChanged() {
    if (mounted) setState(() {});
  }

  void _onRevision() {
    _refreshOverdue();
    _state.verifySelections(
      displayed: {if (_twoPane) _state.destination, ?_historyDestination},
    );
  }

  Future<void> _refreshOverdue() async {
    try {
      final count = await service.overdueFollowUpCount();
      if (mounted && count != _overdue) setState(() => _overdue = count);
    } catch (_) {
      // The badge is a hint; the follow-ups screen reports load failures.
    }
  }

  void _openInteraction(InteractionEntry entry) {
    _state.selectInteraction(entry.party, entry.interaction.id);
    if (!_twoPane) _pushHistory(ShellDestination.interactions);
  }

  void _openParty(Party party) {
    _state.selectParty(party);
    if (!_twoPane) _pushHistory(ShellDestination.parties);
  }

  /// A history screen's party was merged into [next], or deleted (null).
  void _detailPartyChanged(ShellDestination destination, Party? next) {
    _state.setDetailParty(destination, next);
    if (next == null && _historyDestination == destination) _closeHistory();
  }

  void _pushHistory(ShellDestination destination) {
    if (_historyRoute != null) return; // never stack a second history
    Party? shown;
    final route = MaterialPageRoute<void>(
      // The shell is not laid out while this opaque route covers it, so the
      // route reports the window width itself.
      builder: (_) => LayoutBuilder(
        builder: (context, constraints) {
          _updateLayout(context, constraints.maxWidth);
          return ListenableBuilder(
            listenable: _state,
            builder: (context, _) {
              // Keep showing the last party while the route animates away.
              shown = _state.detailParty(destination) ?? shown;
              return PageStorage(
                bucket: _state.bucket,
                child: _history(shown!, destination, embedded: false),
              );
            },
          );
        },
      ),
    );
    _historyRoute = route;
    _historyDestination = destination;
    Navigator.of(context).push(route).then((_) {
      if (_historyRoute != route) return; // closed by the shell itself
      // Back: the list is shown again, with nothing selected.
      _historyRoute = null;
      _historyDestination = null;
      if (mounted) _state.setDetailParty(destination, null);
    });
  }

  /// Closes the pushed history; [animate] pops it when it is on top.
  void _closeHistory({bool animate = true}) {
    final route = _historyRoute;
    if (route == null) return;
    _historyRoute = null;
    _historyDestination = null;
    final navigator = route.navigator;
    if (navigator == null || !route.isActive) return;
    if (animate && route.isCurrent) {
      navigator.pop();
    } else {
      navigator.removeRoute(route);
    }
  }

  /// Follows the window's actual width (a `LayoutBuilder`'s constraints),
  /// its insets and any fold, never the device model or orientation.
  void _updateLayout(BuildContext context, double width) {
    final previous = _layout;
    final next = _ShellLayout.of(context, width);
    _layout = next;
    if (previous == null || previous.twoPane == next.twoPane) return;
    if (next.twoPane) {
      // The detail pane takes over from the pushed history.
      _pushWhenCurrent = false;
      if (_historyRoute != null) _scheduleReconcile();
    } else if (_state.detailParty(_state.destination) != null) {
      _pushWhenCurrent = true;
    }
  }

  void _scheduleReconcile() {
    if (_reconcileScheduled) return;
    _reconcileScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _reconcileScheduled = false;
      if (!mounted) return;
      if (_twoPane) {
        _closeHistory(animate: false);
        return;
      }
      if (!_pushWhenCurrent) return;
      if (_state.detailParty(_state.destination) == null) {
        _pushWhenCurrent = false;
      } else if (ModalRoute.isCurrentOf(context) ?? true) {
        _pushWhenCurrent = false;
        _pushHistory(_state.destination);
      }
    });
  }

  Widget _history(
    Party party,
    ShellDestination destination, {
    required bool embedded,
  }) => PartyHistoryScreen(
    // One key for the pane and the pushed route, so they share a scroll offset.
    key: PageStorageKey('history/${party.id}'),
    service: service,
    party: party,
    embedded: embedded,
    highlight: destination == ShellDestination.interactions
        ? _state.selectedInteraction
        : null,
    onPartyChanged: (next) => _detailPartyChanged(destination, next),
  );

  Widget _panes({
    required Widget list,
    required Widget? detail,
    required String placeholder,
  }) => _ListDetail(
    list: list,
    detail:
        detail ??
        Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(placeholder, textAlign: TextAlign.center),
          ),
        ),
  );

  Widget _content() {
    final expanded = _twoPane;
    switch (_state.destination) {
      case ShellDestination.followUps:
        return KeyedSubtree(
          key: _followUpsKey,
          child: FollowUpsScreen(
            key: const PageStorageKey('follow-ups'),
            service: service,
          ),
        );
      case ShellDestination.parties:
        final list = KeyedSubtree(
          key: _partiesKey,
          child: PartyListScreen(
            key: const PageStorageKey('parties'),
            service: service,
            selectedId: expanded ? _state.selectedParty?.id : null,
            onSelect: _openParty,
            showChevron: !expanded,
          ),
        );
        if (!expanded) return list;
        final party = _state.selectedParty;
        return _panes(
          list: list,
          placeholder: 'Select a party to see its history',
          detail: party == null
              ? null
              : _history(party, ShellDestination.parties, embedded: true),
        );
      case ShellDestination.search:
        return KeyedSubtree(
          key: _searchKey,
          child: SearchScreen(
            key: const PageStorageKey('search'),
            service: service,
            controller: _state.searchQuery,
          ),
        );
      case ShellDestination.interactions:
        final list = KeyedSubtree(
          key: _interactionsKey,
          child: RecentInteractionsList(
            key: const PageStorageKey('interactions'),
            service: service,
            selectedId: expanded ? _state.selectedInteraction : null,
            onOpen: _openInteraction,
          ),
        );
        if (!expanded) return list;
        final party = _state.interactionParty;
        return _panes(
          list: list,
          placeholder: 'Select an interaction to see it in its party history',
          detail: party == null
              ? null
              : _history(party, ShellDestination.interactions, embedded: true),
        );
    }
  }

  Widget _followUpIcon(IconData icon) => _overdue == 0
      ? Icon(icon)
      : Semantics(
          label: '$_overdue overdue',
          child: ExcludeSemantics(
            child: Badge(label: Text('$_overdue'), child: Icon(icon)),
          ),
        );

  List<({Widget icon, String label})> get _destinations => [
    (icon: const Icon(Icons.forum_outlined), label: 'Interactions'),
    (icon: _followUpIcon(Icons.checklist_outlined), label: 'Follow-ups'),
    (icon: const Icon(Icons.people_outline), label: 'Parties'),
    (icon: const Icon(Icons.search), label: 'Search'),
  ];

  void _select(int index) =>
      _state.destination = ShellDestination.values[index];

  @override
  Widget build(BuildContext context) {
    // Registers for changes, so a deferred push runs once the shell is on top.
    ModalRoute.isCurrentOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        _updateLayout(context, constraints.maxWidth);
        if (_pushWhenCurrent) _scheduleReconcile();
        return _scaffold(_layout!);
      },
    );
  }

  Widget _scaffold(_ShellLayout layout) {
    final compact = layout.sizeClass == WindowSizeClass.compact;
    final extended = layout.extendedRail;
    final transfer = LedgerTransfer(service);
    final content = PageStorage(bucket: _state.bucket, child: _content());
    final selectedIndex = _state.destination.index;
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Little CRM'),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'More options',
            onSelected: (value) => switch (value) {
              'export' => transfer.exportEverything(context),
              'export-pdf' => transfer.exportEverythingPdf(context),
              _ => transfer.importExport(context),
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'export',
                child: ListTile(
                  leading: Icon(Icons.download_outlined),
                  title: Text('Export everything (JSON)'),
                  subtitle: Text('Not encrypted'),
                ),
              ),
              PopupMenuItem(
                value: 'export-pdf',
                child: ListTile(
                  leading: Icon(Icons.picture_as_pdf_outlined),
                  title: Text('Export everything (PDF)'),
                  subtitle: Text(
                    'Readable report · not encrypted or importable',
                  ),
                ),
              ),
              PopupMenuItem(
                value: 'import',
                child: ListTile(
                  leading: Icon(Icons.upload_outlined),
                  title: Text('Import an export'),
                  subtitle: Text('Into an empty ledger only'),
                ),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => editInteraction(context, service),
        icon: const Icon(Icons.add),
        label: const Text('Add interaction'),
      ),
      body: compact
          ? content
          : Row(
              children: [
                NavigationRail(
                  selectedIndex: selectedIndex,
                  onDestinationSelected: _select,
                  extended: extended,
                  // Two panes are planned around an 80 px rail, so labels
                  // (whose width depends on font and text size) only show
                  // when the rail is extended or the content is one pane.
                  labelType: extended || layout.twoPane
                      ? NavigationRailLabelType.none
                      : NavigationRailLabelType.all,
                  destinations: [
                    for (final d in _destinations)
                      NavigationRailDestination(
                        icon: d.icon,
                        label: Text(d.label),
                      ),
                  ],
                ),
                const VerticalDivider(width: 1),
                // Keep the content clear of a trailing notch or rounded
                // corner (the rail already pads the leading side).
                Expanded(
                  child: SafeArea(
                    top: false,
                    bottom: false,
                    left: Directionality.of(context) == TextDirection.rtl,
                    right: Directionality.of(context) == TextDirection.ltr,
                    child: content,
                  ),
                ),
              ],
            ),
      bottomNavigationBar: compact
          ? NavigationBar(
              selectedIndex: selectedIndex,
              onDestinationSelected: _select,
              destinations: [
                for (final d in _destinations)
                  NavigationDestination(icon: d.icon, label: d.label),
              ],
            )
          : null,
    );
  }
}

/// The shell's layout for one window size: navigation style and whether the
/// list and detail fit side by side (#66).
class _ShellLayout {
  const _ShellLayout({
    required this.sizeClass,
    required this.extendedRail,
    required this.twoPane,
  });

  /// Lays out a window [width] wide. The panes are planned with the rail's
  /// nominal width; [_ListDetail] then splits the space actually left.
  factory _ShellLayout.of(BuildContext context, double width) {
    final sizeClass = WindowSizeClass.of(width);
    if (sizeClass != WindowSizeClass.expanded) {
      return _ShellLayout(
        sizeClass: sizeClass,
        extendedRail: false,
        twoPane: false,
      );
    }
    final padding = MediaQuery.paddingOf(context);
    final fold = verticalFold(MediaQuery.displayFeaturesOf(context));
    final rtl = Directionality.of(context) == TextDirection.rtl;
    bool fits(double rail) {
      final contentWidth = width - padding.horizontal - rail;
      final contentLeft = rtl ? padding.left : padding.left + rail;
      return splitPanes(
            contentWidth,
            fold: fold == null
                ? null
                : _leading(fold, contentLeft, contentWidth, rtl),
          ) !=
          null;
    }

    if (fits(extendedRailWidth)) {
      return _ShellLayout(
        sizeClass: sizeClass,
        extendedRail: true,
        twoPane: true,
      );
    }
    return _ShellLayout(
      sizeClass: sizeClass,
      extendedRail: false,
      twoPane: fits(railWidth),
    );
  }

  final WindowSizeClass sizeClass;
  final bool extendedRail;
  final bool twoPane;
}

/// [fold] (window coordinates) relative to the leading edge of a content
/// area at [left] that is [width] wide.
Rect _leading(Rect fold, double left, double width, bool rtl) => rtl
    ? Rect.fromLTRB(
        left + width - fold.right,
        fold.top,
        left + width - fold.left,
        fold.bottom,
      )
    : fold.translate(-left, 0);

/// A list and its detail side by side, sized by [splitPanes] from the space
/// actually available, with the divider on a vertical fold or hinge.
class _ListDetail extends StatelessWidget {
  const _ListDetail({required this.list, required this.detail});
  final Widget list;
  final Widget detail;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      final window = MediaQuery.sizeOf(context).width;
      final padding = MediaQuery.paddingOf(context);
      final rtl = Directionality.of(context) == TextDirection.rtl;
      // The content area reaches the window's trailing safe edge.
      final left = rtl ? padding.left : window - padding.right - width;
      final windowFold = verticalFold(MediaQuery.displayFeaturesOf(context));
      final fold = windowFold == null
          ? null
          : _leading(windowFold, left, width, rtl);
      final split =
          splitPanes(width, fold: fold) ??
          splitPanes(width) ??
          // Narrower than planned (a wide rail at large text): share it.
          PaneSplit(
            listWidth: (width - paneDividerWidth) / 2,
            gap: paneDividerWidth,
          );
      return Row(
        children: [
          SizedBox(width: split.listWidth, child: list),
          VerticalDivider(width: split.gap),
          Expanded(child: detail),
        ],
      );
    },
  );
}
