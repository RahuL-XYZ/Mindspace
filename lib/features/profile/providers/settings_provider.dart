import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden');
});

class SettingsState {
  const SettingsState({
    this.themeMode = ThemeMode.system,
    this.userName = '',
    this.hasCompletedOnboarding = false,
  });

  final ThemeMode themeMode;
  final String userName;
  final bool hasCompletedOnboarding;

  bool get hasUserName => userName.trim().isNotEmpty;

  SettingsState copyWith({
    ThemeMode? themeMode,
    String? userName,
    bool? hasCompletedOnboarding,
  }) {
    return SettingsState(
      themeMode: themeMode ?? this.themeMode,
      userName: userName ?? this.userName,
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
    );
  }
}

class SettingsNotifier extends Notifier<SettingsState> {
  static const _themeKey = 'mindspace_theme_mode';
  static const _nameKey = 'mindspace_user_name';
  static const _onboardingKey = 'mindspace_onboarding_done';

  @override
  SettingsState build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final themeIndex = prefs.getInt(_themeKey) ?? ThemeMode.system.index;
    final name = prefs.getString(_nameKey) ?? '';
    final onboarded = prefs.getBool(_onboardingKey) ?? false;
    return SettingsState(
      themeMode: ThemeMode.values[themeIndex.clamp(0, 2)],
      userName: name,
      hasCompletedOnboarding: onboarded,
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setInt(_themeKey, mode.index);
    state = state.copyWith(themeMode: mode);
  }

  Future<void> setUserName(String name) async {
    final clean = name.trim();
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(_nameKey, clean);
    state = state.copyWith(userName: clean);
  }

  Future<void> completeOnboarding() async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setBool(_onboardingKey, true);
    state = state.copyWith(hasCompletedOnboarding: true);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, SettingsState>(
  SettingsNotifier.new,
);
