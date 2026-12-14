import 'package:flutter/material.dart';

import '../../domain/settings.dart';

/// The current [AppSettings], loaded from and saved to a [SettingsStore].
/// A change applies at once; if it cannot be saved, it lasts for this run.
class SettingsController extends ValueNotifier<AppSettings> {
  SettingsController(this.store) : super(AppSettings.defaults);

  final SettingsStore store;

  Future<void> load() async {
    try {
      value = await store.load();
    } catch (error) {
      debugPrint('Could not load settings: $error');
    }
  }

  Future<void> update(AppSettings next) async {
    if (next == value) return;
    value = next;
    try {
      await store.save(next);
    } catch (error) {
      debugPrint('Could not save settings: $error');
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
      title: const Text('Settings'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Show details in reminders'),
            subtitle: const Text('Party name and summary'),
            value: value.showReminderDetails,
            onChanged: (show) =>
                settings.update(value.copyWith(showReminderDetails: show)),
          ),
          const SizedBox(height: 8),
          Text(
            'Reminders can appear on the lock screen. When this is off, they '
            'say only "Follow-up due". Reminders already shown keep the text '
            'they had.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Done'),
        ),
      ],
    ),
  );
}
