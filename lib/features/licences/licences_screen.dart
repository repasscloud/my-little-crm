import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iphone_duo/iphone_duo.dart';

import '../../core/l10n.dart';
import '../../core/log.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/status_views.dart';
import 'licences.dart';

/// Lines stay readable on a wide window.
const _maxWidth = 760.0;

PreferredSizeWidget _bar(BuildContext context, String title) {
  if (SideToolbar.show(context)) return DuoAppBar(title: Text(title));
  return AppBar(title: Text(title));
}

/// Open Source Licences: what this version of the app is built with, from
/// files inside the app, so it works offline (#127).
class LicencesScreen extends StatefulWidget {
  const LicencesScreen({super.key, this.source});

  /// Replaces the app's licence registry in tests.
  final Stream<LicenseEntry> Function()? source;

  @override
  State<LicencesScreen> createState() => _LicencesScreenState();
}

class _LicencesScreenState extends State<LicencesScreen> {
  final _query = TextEditingController();
  late Future<List<PackageLicences>> _licences = _load();

  Future<List<PackageLicences>> _load() async {
    try {
      return await loadLicences(widget.source?.call());
    } catch (error, stack) {
      logError('Loading the licences failed', error, stack);
      rethrow;
    }
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _escape() =>
      _query.text.isEmpty ? Navigator.of(context).maybePop() : _query.clear();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): _escape},
      child: Focus(
        autofocus: true,
        skipTraversal: true,
        child: Scaffold(
          appBar: _bar(context, l10n.openSourceLicences),
          body: SafeArea(
            top: false,
            bottom: false,
            child: FutureBuilder(
              future: _licences,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return LoadingView(label: l10n.loadingLicences);
                }
                if (snapshot.hasError) {
                  return ErrorView(
                    message: l10n.loadLicencesFailed,
                    onRetry: () => setState(() {
                      _licences = _load();
                    }),
                  );
                }
                return _list(context, snapshot.requireData);
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _list(BuildContext context, List<PackageLicences> all) {
    final l10n = context.l10n;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxWidth),
        child: ValueListenableBuilder(
          valueListenable: _query,
          builder: (context, query, _) {
            final shown = filterLicences(all, query.text);
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpace.l),
                  child: TextField(
                    controller: _query,
                    autocorrect: false,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      labelText: l10n.searchLicences,
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: query.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: l10n.clearSearch,
                              icon: const Icon(Icons.clear),
                              onPressed: _query.clear,
                            ),
                    ),
                  ),
                ),
                Expanded(
                  child: shown.isEmpty
                      ? Semantics(
                          liveRegion: true,
                          child: EmptyView(
                            icon: Icons.search_off,
                            title: l10n.noMatches,
                            message: l10n.noMatchesBody(query.text.trim()),
                          ),
                        )
                      : ListView.builder(
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: EdgeInsets.only(
                            bottom:
                                AppSpace.l +
                                MediaQuery.paddingOf(context).bottom,
                          ),
                          itemCount: shown.length,
                          itemBuilder: (context, index) => ListTile(
                            title: Text(shown[index].name),
                            subtitle: Text(
                              l10n.licenceCount(shown[index].notices.length),
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    LicenceDetailScreen(licences: shown[index]),
                              ),
                            ),
                          ),
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The full, original text of every notice for one package.
class LicenceDetailScreen extends StatelessWidget {
  const LicenceDetailScreen({super.key, required this.licences});

  final PackageLicences licences;

  @override
  Widget build(BuildContext context) {
    // Some packages have hundreds of long notices: split them at blank lines
    // so only what is on screen is laid out. Null is the line between two.
    final blocks = <String?>[
      for (final (index, notice) in licences.notices.indexed) ...[
        if (index > 0) null,
        ...notice.split('\n\n'),
      ],
    ];
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            Navigator.of(context).maybePop(),
      },
      child: Focus(
        autofocus: true,
        skipTraversal: true,
        child: Scaffold(
          appBar: _bar(context, licences.name),
          body: SafeArea(
            top: false,
            bottom: false,
            child: SelectionArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _maxWidth),
                  child: ListView.builder(
                    primary: true,
                    padding: EdgeInsets.fromLTRB(
                      AppSpace.l,
                      AppSpace.l,
                      AppSpace.l,
                      AppSpace.l + MediaQuery.paddingOf(context).bottom,
                    ),
                    itemCount: blocks.length,
                    itemBuilder: (context, index) => switch (blocks[index]) {
                      null => const Divider(height: AppSpace.xxl),
                      // The blank line stays in the text, so it is copied too.
                      final text => Text(
                        '$text\n',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
