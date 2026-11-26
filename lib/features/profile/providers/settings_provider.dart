import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden');
});

class SettingsState {
  const SettingsState({
    this.themeMode = ThemeMode.system,
    this.userName = 'Friend',
  });

  final ThemeMode themeMode;
  final String userName;

  SettingsState copyWith({
    ThemeMode? themeMode,
    String? userName,
  }) {
    return SettingsState(
      themeMode: themeMode ?? this.themeMode,
      userName: userName ?? this.userName,
    );
  }
}

class SettingsNotifier extends Notifier<SettingsState> {
  static const _themeKey = 'mindspace_theme_mode';
  static const _nameKey = 'mindspace_user_name';

  @override
  SettingsState build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final themeIndex = prefs.getInt(_themeKey) ?? ThemeMode.system.index;
    final name = prefs.getString(_nameKey) ?? 'Friend';
    return SettingsState(
      themeMode: ThemeMode.values[themeIndex.clamp(0, 2)],
      userName: name,
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setInt(_themeKey, mode.index);
    state = state.copyWith(themeMode: mode);
  }

  Future<void> setUserName(String name) async {
    final clean = name.trim().isEmpty ? 'Friend' : name.trim();
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(_nameKey, clean);
    state = state.copyWith(userName: clean);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, SettingsState>(
  SettingsNotifier.new,
);
