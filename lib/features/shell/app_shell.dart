import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/l10n.dart';

import 'package:iphone_duo/iphone_duo.dart';

import '../../core/widgets/status_views.dart';
import '../../domain/crm_service.dart';
import '../../domain/models.dart';
import '../export/backup_restore.dart';
import '../export/ledger_transfer.dart';
import '../follow_ups/follow_up_ticker.dart';
import '../follow_ups/follow_ups_screen.dart';
import '../interactions/interaction_editor.dart';
import '../interactions/recent_interactions_list.dart';
import '../parties/party_history_screen.dart';
import '../parties/party_list_screen.dart';
import '../search/search_screen.dart';
import '../settings/settings.dart';
import 'pane_layout.dart';
import 'shell_shortcuts.dart';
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

class _AppShellState extends State<AppShell> with L10nState {
  CrmService get service => widget.service;
  late final ShellState _state = ShellState(service);
  int _overdue = 0;

  /// Drives the overdue badge and the follow-ups screen together (#68).
  late final FollowUpTicker _followUps;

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
    _followUps = FollowUpTicker.forService(service)
      ..addListener(_refreshOverdue);
  }

  @override
  void dispose() {
    service.revision.removeListener(_onRevision);
    _state.removeListener(_onStateChanged);
    _state.dispose();
    _followUps.dispose();
    super.dispose();
  }

  void _onStateChanged() {
    if (mounted) setState(() {});
  }

  void _onRevision() {
    _state.verifySelections(
      displayed: {if (_twoPane) _state.destination, ?_historyDestination},
    );
  }

  // The badge is a hint; the follow-ups screen reports load failures.
  void _refreshOverdue() {
    final count = _followUps.overdueCount;
    if (count != _overdue) setState(() => _overdue = count);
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
              return _keyboard(
                PageStorage(
                  bucket: _state.bucket,
                  child: _history(shown!, destination, embedded: false),
                ),
                pushed: true,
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
  }) => ListDetailPanes(
    // Taken here, above the content's SafeArea, which removes the trailing
    // inset from the MediaQuery the panes see.
    windowPadding: MediaQuery.paddingOf(context),
    list: list,
    detail:
        detail ??
        EmptyView(icon: Icons.view_agenda_outlined, title: placeholder),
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
            ticker: _followUps,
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
          placeholder: l10n.selectPartyHint,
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
            focusNode: _state.searchFocus,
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
          placeholder: l10n.selectInteractionHint,
          detail: party == null
              ? null
              : _history(party, ShellDestination.interactions, embedded: true),
        );
    }
  }

  Widget _followUpIcon(IconData icon) => _overdue == 0
      ? Icon(icon)
      : Semantics(
          label: l10n.overdueCount(_overdue),
          child: ExcludeSemantics(
            child: Badge(label: Text('$_overdue'), child: Icon(icon)),
          ),
        );

  List<({Widget icon, String label})> get _destinations => [
    (icon: const Icon(Icons.forum_outlined), label: l10n.navInteractions),
    (icon: _followUpIcon(Icons.checklist_outlined), label: l10n.navFollowUps),
    (icon: const Icon(Icons.people_outline), label: l10n.navParties),
    (icon: const Icon(Icons.search), label: l10n.navSearch),
  ];

  void _select(int index) =>
      _state.destination = ShellDestination.values[index];

  /// Set while an editor opened from the shell is open, so a second click,
  /// tap or Command/Control+N does not open another.
  bool _editing = false;

  Future<void> _add() async {
    if (_editing) return;
    _editing = true;
    try {
      await editInteraction(context, service);
    } finally {
      _editing = false;
    }
  }

  /// Leaves a pushed history as Back would, before a shortcut moves on.
  void _leaveHistory() {
    final destination = _historyDestination;
    if (destination == null) return;
    _closeHistory();
    _state.setDetailParty(destination, null);
  }

  void _goTo(int index) {
    _leaveHistory();
    _select(index);
  }

  void _find() {
    _goTo(ShellDestination.search.index);
    // The search screen may only be built in the next frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _state.searchFocus.requestFocus();
    });
  }

  /// What Escape closes on the shell, nearest first: the search text, then
  /// the detail pane's selection. Null when there is nothing to close.
  VoidCallback? get _escape {
    final destination = _state.destination;
    if (destination == ShellDestination.search &&
        _state.searchQuery.text.isNotEmpty) {
      return _state.searchQuery.clear;
    }
    if (_twoPane && _state.detailParty(destination) != null) {
      return () => _state.setDetailParty(destination, null);
    }
    return null;
  }

  /// The shell's keyboard shortcuts around [child] (#71). Also wraps a
  /// pushed history, where Escape goes back.
  Widget _keyboard(Widget child, {bool pushed = false}) => Shortcuts(
    shortcuts: shellShortcuts(defaultTargetPlatform),
    child: Actions(
      actions: {
        NewInteractionIntent: CallbackAction<NewInteractionIntent>(
          onInvoke: (_) => _add(),
        ),
        FindIntent: CallbackAction<FindIntent>(onInvoke: (_) => _find()),
        GoToDestinationIntent: CallbackAction<GoToDestinationIntent>(
          onInvoke: (intent) => _goTo(intent.index),
        ),
        ShellEscapeIntent: _EscapeAction(
          () => pushed ? _historyRoute?.navigator?.maybePop : _escape,
        ),
      },
      // Something in the shell holds focus, so the shortcuts work before
      // anything has been clicked or tabbed to.
      child: Focus(autofocus: true, child: child),
    ),
  );

  /// The keyboard shortcuts, for the overflow menu on desktops.
  void _showShortcuts() {
    final platform = defaultTargetPlatform;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.keyboardShortcuts),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (keys, action) in [
              (shortcutHint(platform, 'N'), l10n.addInteraction),
              (shortcutHint(platform, 'F'), l10n.navSearch),
              (
                l10n.shortcutRange(
                  shortcutHint(platform, '1'),
                  shortcutHint(platform, '4'),
                ),
                l10n.shortcutSections,
              ),
              ('Esc', l10n.shortcutEscape),
            ])
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(action),
                trailing: Text(keys),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.close),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Registers for changes, so a deferred push runs once the shell is on top.
    ModalRoute.isCurrentOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        // While the pushed history covers the shell, the shell can still be
        // rebuilt (an inherited change) with its last, stale constraints;
        // the route reports the window then.
        if (_historyRoute == null || _layout == null) {
          _updateLayout(context, constraints.maxWidth);
        }
        if (_pushWhenCurrent) _scheduleReconcile();
        return _keyboard(_scaffold(_layout!));
      },
    );
  }

  /// The body without a rail. The lists keep out of a side inset (a notch, or
  /// the iPhone Duo's status bar column); in the column, the side tabs float
  /// over that inset, so they wrap the [SafeArea] rather than sit inside it.
  Widget _railFreeBody(
    Widget content, {
    required bool column,
    required int selectedIndex,
  }) {
    final safe = SafeArea(top: false, bottom: false, child: content);
    if (!column) return safe;
    return SideTabBar(
      tabs: [
        for (final (index, d) in _destinations.indexed)
          SideTab(
            icon: d.icon,
            // The side tabs read only their label, so it carries the count.
            label: index == ShellDestination.followUps.index && _overdue > 0
                ? l10n.followUpsOverdue(_overdue)
                : d.label,
          ),
      ],
      currentIndex: selectedIndex,
      onTap: _select,
      // The tabs stay at the foot of the column, under the keyboard; moved
      // up with the page they would cover New and the overflow.
      child: Builder(
        builder: (context) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: MediaQuery.removeViewInsets(
            context: context,
            removeBottom: true,
            child: safe,
          ),
        ),
      ),
    );
  }

  Widget _scaffold(_ShellLayout layout) {
    final compact = layout.sizeClass == WindowSizeClass.compact;
    final extended = layout.extendedRail;
    // The status bar runs down a side (the iPhone Duo closed, or open on its
    // side): the tabs, New and the overflow move into that column, under the
    // clock, as iOS does (#65, #113). Everywhere else the bars stay as they
    // were.
    final column = layout.column;
    final transfer = LedgerTransfer(service);
    final backup = BackupRestore(service);
    final settings = SettingsScope.maybeOf(context);
    final content = PageStorage(bucket: _state.bucket, child: _content());
    final selectedIndex = _state.destination.index;
    void add() => _add();
    final hints = showsShortcutHints(defaultTargetPlatform);
    final platform = defaultTargetPlatform;
    return Scaffold(
      resizeToAvoidBottomInset: !column, // see _railFreeBody
      appBar: column
          ? _ColumnAppBar(
              addTooltip: l10n.addInteraction,
              onAdd: add,
              menu: [
                DuoMenuItem(
                  title: l10n.menuExportJsonLong,
                  icon: const Icon(Icons.download_outlined),
                  systemImage: 'square.and.arrow.down',
                  onSelected: () => transfer.exportEverything(context),
                ),
                DuoMenuItem(
                  title: l10n.menuExportPdfLong,
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  systemImage: 'doc.richtext',
                  onSelected: () => transfer.exportEverythingPdf(context),
                ),
                DuoMenuItem(
                  title: l10n.menuImportLong,
                  icon: const Icon(Icons.upload_outlined),
                  systemImage: 'square.and.arrow.up',
                  onSelected: () => transfer.importExport(context),
                ),
                DuoMenuItem(
                  title: l10n.menuBackupLong,
                  icon: const Icon(Icons.backup_outlined),
                  systemImage: 'externaldrive',
                  onSelected: () => backup.backUp(context),
                ),
                DuoMenuItem(
                  title: l10n.menuRestoreLong,
                  icon: const Icon(Icons.settings_backup_restore),
                  systemImage: 'arrow.counterclockwise',
                  onSelected: () => backup.restore(context),
                ),
                if (settings != null)
                  DuoMenuItem(
                    title: l10n.settings,
                    icon: const Icon(Icons.settings_outlined),
                    systemImage: 'gearshape',
                    onSelected: () => showSettingsDialog(context, settings),
                  ),
              ],
            )
          : AppBar(
              title: const _AppTitle(),
              actions: [
                PopupMenuButton<String>(
                  tooltip: l10n.moreOptions,
                  onSelected: (value) => switch (value) {
                    'export' => transfer.exportEverything(context),
                    'export-pdf' => transfer.exportEverythingPdf(context),
                    'backup' => backup.backUp(context),
                    'restore' => backup.restore(context),
                    'settings' => showSettingsDialog(context, settings!),
                    'new' => add(),
                    'find' => _find(),
                    'shortcuts' => _showShortcuts(),
                    _ => transfer.importExport(context),
                  },
                  itemBuilder: (_) => [
                    if (hints) ...[
                      PopupMenuItem(
                        value: 'new',
                        child: ListTile(
                          leading: const Icon(Icons.add),
                          title: Text(l10n.addInteraction),
                          trailing: Text(shortcutHint(platform, 'N')),
                        ),
                      ),
                      PopupMenuItem(
                        value: 'find',
                        child: ListTile(
                          leading: const Icon(Icons.search),
                          title: Text(l10n.navSearch),
                          trailing: Text(shortcutHint(platform, 'F')),
                        ),
                      ),
                      const PopupMenuDivider(),
                    ],
                    PopupMenuItem(
                      value: 'export',
                      child: ListTile(
                        leading: Icon(Icons.download_outlined),
                        title: Text(l10n.menuExportJson),
                        subtitle: Text(l10n.menuExportJsonNote),
                      ),
                    ),
                    PopupMenuItem(
                      value: 'export-pdf',
                      child: ListTile(
                        leading: Icon(Icons.picture_as_pdf_outlined),
                        title: Text(l10n.menuExportPdf),
                        subtitle: Text(l10n.menuExportPdfNote),
                      ),
                    ),
                    PopupMenuItem(
                      value: 'import',
                      child: ListTile(
                        leading: Icon(Icons.upload_outlined),
                        title: Text(l10n.menuImport),
                        subtitle: Text(l10n.menuImportNote),
                      ),
                    ),
                    PopupMenuItem(
                      value: 'backup',
                      child: ListTile(
                        leading: Icon(Icons.backup_outlined),
                        title: Text(l10n.menuBackup),
                        subtitle: Text(l10n.menuBackupNote),
                      ),
                    ),
                    PopupMenuItem(
                      value: 'restore',
                      child: ListTile(
                        leading: Icon(Icons.settings_backup_restore),
                        title: Text(l10n.menuRestore),
                        subtitle: Text(l10n.menuRestoreNote),
                      ),
                    ),
                    if (settings != null)
                      PopupMenuItem(
                        value: 'settings',
                        child: ListTile(
                          leading: Icon(Icons.settings_outlined),
                          title: Text(l10n.settings),
                        ),
                      ),
                    if (hints) ...[
                      const PopupMenuDivider(),
                      PopupMenuItem(
                        value: 'shortcuts',
                        child: ListTile(
                          leading: Icon(Icons.keyboard_outlined),
                          title: Text(l10n.keyboardShortcuts),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
      floatingActionButton: column
          ? null
          : FloatingActionButton.extended(
              onPressed: add,
              tooltip: hints
                  ? l10n.addInteractionShortcut(shortcutHint(platform, 'N'))
                  : null,
              icon: const Icon(Icons.add),
              label: Text(l10n.addInteraction),
            ),
      body: compact || column
          ? _railFreeBody(content, column: column, selectedIndex: selectedIndex)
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
      bottomNavigationBar: compact && !column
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
    required this.column,
  });

  /// Lays out a window [width] wide. The panes are planned with the rail's
  /// nominal width; [ListDetailPanes] then splits the space actually left.
  factory _ShellLayout.of(BuildContext context, double width) {
    final sizeClass = WindowSizeClass.of(width);
    final column =
        SideTabBar.show(context) &&
        (sizeClass == WindowSizeClass.compact ||
            MediaQuery.sizeOf(context).height >= _columnMinHeight);
    if (sizeClass != WindowSizeClass.expanded) {
      return _ShellLayout(
        sizeClass: sizeClass,
        extendedRail: false,
        twoPane: false,
        column: column,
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
                : foldFromLeadingEdge(
                    fold,
                    contentLeft,
                    contentWidth,
                    rtl: rtl,
                  ),
          ) !=
          null;
    }

    if (column) {
      return _ShellLayout(
        sizeClass: sizeClass,
        extendedRail: false,
        twoPane: fits(0),
        column: true,
      );
    }
    if (fits(extendedRailWidth)) {
      return _ShellLayout(
        sizeClass: sizeClass,
        extendedRail: true,
        twoPane: true,
        column: false,
      );
    }
    return _ShellLayout(
      sizeClass: sizeClass,
      extendedRail: false,
      twoPane: fits(railWidth),
      column: false,
    );
  }

  final WindowSizeClass sizeClass;
  final bool extendedRail;
  final bool twoPane;

  /// Navigation and actions stand in the status bar's column, not in a rail
  /// or bottom bar.
  final bool column;

  /// Room for the clock, New, the overflow and the four tabs in the column.
  static const _columnMinHeight = 560.0;
}

/// The title across the top, with New and the overflow in the status bar's
/// column. [DuoAppBar] does the same but cannot colour a button, and New is
/// the main action here.
class _ColumnAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _ColumnAppBar({
    required this.addTooltip,
    required this.onAdd,
    required this.menu,
  });
  final String addTooltip;
  final VoidCallback onAdd;
  final List<DuoMenuItem> menu;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SideToolbar(
      items: [
        SideToolbarButton(
          icon: const Icon(Icons.add),
          iconSize: 24,
          tooltip: addTooltip,
          onPressed: onAdd,
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
        ),
        SideToolbarMenuButton(items: menu),
      ],
      child: AppBar(
        title: const Text('My Little CRM'),
        automaticallyImplyLeading: false,
        centerTitle: false,
      ),
    );
  }
}

/// Escape on the shell: enabled only when [target] has something to close,
/// so otherwise the key goes on to whatever is above (#71).
class _EscapeAction extends Action<ShellEscapeIntent> {
  _EscapeAction(this.target);
  final VoidCallback? Function() target;

  @override
  bool isEnabled(ShellEscapeIntent intent) => target() != null;

  @override
  Object? invoke(ShellEscapeIntent intent) {
    target()?.call();
    return null;
  }
}

/// The app's name, with its logo in the desktop apps, whose windows don't
/// otherwise show it. Phones keep the plain name.
class _AppTitle extends StatelessWidget {
  const _AppTitle();

  @override
  Widget build(BuildContext context) {
    const name = Text('My Little CRM', overflow: TextOverflow.ellipsis);
    final desktop =
        !kIsWeb &&
        switch (defaultTargetPlatform) {
          TargetPlatform.macOS ||
          TargetPlatform.windows ||
          TargetPlatform.linux => true,
          _ => false,
        };
    if (!desktop) return name;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/logo.png',
          height: 28,
          filterQuality: FilterQuality.medium,
          excludeFromSemantics: true, // the name says it
        ),
        const SizedBox(width: 10),
        const Flexible(child: name),
      ],
    );
  }
}
