// The web build is always the demo and writes nothing to the browser.
import '../../domain/settings.dart';

Future<SettingsStore> createSettingsStore({required bool demo}) async =>
    MemorySettingsStore();
