import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/app_version.dart';
import '../../core/l10n.dart';
import '../../core/support.dart';

import '../../domain/settings.dart';
import '../licences/licences_screen.dart';

/// The current [AppSettings], loaded from and saved to a [SettingsStore].
/// A change applies at once; if it cannot be saved, it lasts for this run
/// and [saveFailed] says so.
///
/// Saves run one at a time. Changes made while one is running are coalesced
/// into a single save of the latest value, so the stored settings always end
/// up matching the last change.
class SettingsController extends ValueNotifier<AppSettings> {
  SettingsController(this.store) : super(AppSettings.defaults);

  final SettingsStore store;

  Future<void>? _saving;

  /// What the store holds, as far as this controller knows.
  AppSettings _stored = AppSettings.defaults;

  /// Whether the last save failed, so the current settings last only until
  /// the app closes.
  bool get saveFailed => _saveFailed;
  var _saveFailed = false;

  void _setFailed(bool failed) {
    if (failed == _saveFailed) return;
    _saveFailed = failed;
    notifyListeners();
  }

  Future<void> load() async {
    try {
      value = _stored = await store.load();
    } catch (error) {
      debugPrint('Could not load settings: $error');
    }
  }

  /// Applies [next] and saves it. The future completes once the latest
  /// value has been saved (or a save failed); it never throws.
  Future<void> update(AppSettings next) {
    value = next;
    final running = _saving;
    if (running != null) return running; // it saves the latest value
    if (value == _stored) {
      _setFailed(false);
      return Future.value();
    }
    // [_saving] is set before the save loop runs at all, and the loop clears
    // it in the same synchronous step as its last check, so a change can
    // never land between the two and go unsaved.
    final done = Completer<void>();
    _saving = done.future;
    _saveLatest(done);
    return done.future;
  }

  Future<void> _saveLatest(Completer<void> done) async {
    try {
      while (value != _stored) {
        final target = value;
        try {
          await store.save(target);
        } catch (error) {
          debugPrint('Could not save settings: $error');
          _setFailed(true);
          break; // the next change tries again
        }
        _stored = target;
        _setFailed(false);
      }
    } finally {
      _saving = null;
      done.complete();
    }
  }
}

/// Makes the settings available to the app's menus.
class SettingsScope extends InheritedNotifier<SettingsController> {
  const SettingsScope({
    super.key,
    required SettingsController settings,
    required super.child,
  }) : super(notifier: settings);

  /// The settings, without rebuilding the caller when they change.
  static SettingsController? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<SettingsScope>()?.notifier;
}

Future<void> showSettingsDialog(
  BuildContext context,
  SettingsController settings,
) => showDialog<void>(
  context: context,
  builder: (_) => SettingsDialog(settings: settings),
);

class SettingsDialog extends StatelessWidget {
  const SettingsDialog({super.key, required this.settings});

  final SettingsController settings;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<AppSettings>(
    valueListenable: settings,
    builder: (context, value, _) => AlertDialog(
      scrollable: true,
      title: Text(context.l10n.settings),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<String?>(
            key: const Key('settings-language'),
            initialValue: appLanguages.containsKey(value.language)
                ? value.language
                : null,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: context.l10n.settingsLanguage,
              prefixIcon: const Icon(Icons.language),
            ),
            items: [
              DropdownMenuItem(
                value: null,
                child: Text(
                  context.l10n.settingsLanguageSystem,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              for (final MapEntry(key: code, value: name)
                  in appLanguages.entries)
                DropdownMenuItem(value: code, child: Text(name)),
            ],
            onChanged: (code) => settings.update(value.withLanguage(code)),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<AppAppearance>(
            key: const Key('settings-appearance'),
            initialValue: value.appearance,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: context.l10n.settingsAppearance,
              prefixIcon: const Icon(Icons.brightness_6_outlined),
            ),
            items: [
              for (final appearance in AppAppearance.values)
                DropdownMenuItem(
                  value: appearance,
                  child: Text(switch (appearance) {
                    AppAppearance.system =>
                      context.l10n.settingsAppearanceSystem,
                    AppAppearance.light => context.l10n.settingsAppearanceLight,
                    AppAppearance.dark => context.l10n.settingsAppearanceDark,
                  }),
                ),
            ],
            onChanged: (appearance) =>
                settings.update(value.copyWith(appearance: appearance)),
          ),
          const SizedBox(height: 16),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(context.l10n.settingsReminderDetails),
            subtitle: Text(context.l10n.settingsReminderDetailsNote),
            value: value.showReminderDetails,
            onChanged: (show) =>
                settings.update(value.copyWith(showReminderDetails: show)),
          ),
          const SizedBox(height: 8),
          Text(
            context.l10n.settingsReminderHelp,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const Divider(height: 32),
          const _About(),
          if (settings.saveFailed) ...[
            const SizedBox(height: 8),
            Text(
              context.l10n.settingsSaveFailed,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.done),
        ),
      ],
    ),
  );
}

/// Contact support, and the version to quote when doing so.
class _About extends StatefulWidget {
  const _About();

  @override
  State<_About> createState() => _AboutState();
}

class _AboutState extends State<_About> {
  var _failed = false;

  Future<void> _contact() async {
    final opened = await openSupportEmail();
    if (mounted) setState(() => _failed = !opened);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final [version, build] = appVersion.split('+');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            context.l10n.settingsAbout,
            style: theme.textTheme.titleMedium,
          ),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.mail_outline),
          title: Text(context.l10n.contactSupport),
          subtitle: const Text(supportEmail),
          onTap: _contact,
        ),
        if (_failed)
          Semantics(
            liveRegion: true,
            child: SelectableText(
              context.l10n.contactSupportFailed(supportEmail),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
        const SizedBox(height: 8),
        Semantics(
          header: true,
          child: Text(
            context.l10n.settingsLegal,
            style: theme.textTheme.titleSmall,
          ),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.description_outlined),
          title: Text(context.l10n.openSourceLicences),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const LicencesScreen()),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          context.l10n.settingsVersion('$version ($build)'),
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}
