import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/app_config.dart';
import '../core/language/app_localizations.dart';
import '../models/currency.dart';
import 'auth_providers.dart';
import 'core_providers.dart';

/// Locally stored app preferences. The API keeps a matching user-settings row.
class AppSettingsState extends Equatable {
  const AppSettingsState({
    this.themeMode = ThemeMode.system,
    this.currencyCode = 'USD',
    this.languageCode = 'en',
    this.onboardingSeen = false,
    this.notificationsEnabled = true,
    this.reduceMotion = false,
  });

  final ThemeMode themeMode;
  final String currencyCode;
  final String languageCode;
  final bool onboardingSeen;
  final bool notificationsEnabled;
  final bool reduceMotion;

  AppCurrency get currency => AppCurrency.byCode(currencyCode);
  AppLanguage get language => AppLanguage.byCode(languageCode);

  AppSettingsState copyWith({
    ThemeMode? themeMode,
    String? currencyCode,
    String? languageCode,
    bool? onboardingSeen,
    bool? notificationsEnabled,
    bool? reduceMotion,
  }) {
    return AppSettingsState(
      themeMode: themeMode ?? this.themeMode,
      currencyCode: currencyCode ?? this.currencyCode,
      languageCode: languageCode ?? this.languageCode,
      onboardingSeen: onboardingSeen ?? this.onboardingSeen,
      notificationsEnabled:
          notificationsEnabled ?? this.notificationsEnabled,
      reduceMotion: reduceMotion ?? this.reduceMotion,
    );
  }

  @override
  List<Object?> get props => [
    themeMode,
    currencyCode,
    languageCode,
    onboardingSeen,
    notificationsEnabled,
    reduceMotion,
  ];
}

/// True after the user has skipped or finished the onboarding screens.
final onboardingSeenProvider = Provider<bool>((ref) {
  return ref.watch(
    settingsControllerProvider.select((settings) => settings.onboardingSeen),
  );
});

final settingsControllerProvider =
    NotifierProvider<SettingsController, AppSettingsState>(
      SettingsController.new,
    );

class SettingsController extends Notifier<AppSettingsState> {
  @override
  AppSettingsState build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return AppSettingsState(
      themeMode: _themeFromString(prefs.getString(AppConfig.themeKey)),
      currencyCode: prefs.getString(AppConfig.currencyKey) ?? 'USD',
      languageCode: AppLanguage.byCode(
        prefs.getString(AppConfig.languageKey),
      ).code,
      onboardingSeen: prefs.getBool(AppConfig.onboardingSeenKey) ?? false,
      notificationsEnabled:
          prefs.getBool(AppConfig.notificationsKey) ?? true,
      reduceMotion: prefs.getBool(AppConfig.reduceMotionKey) ?? false,
    );
  }

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  Future<void> completeOnboarding() async {
    await _prefs.setBool(AppConfig.onboardingSeenKey, true);
    state = state.copyWith(onboardingSeen: true);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    await _prefs.setString(AppConfig.themeKey, _themeToString(mode));
    state = state.copyWith(themeMode: mode);
    // The server API only models light/dark. System mode is resolved on the
    // device, so it is intentionally not pushed to the server.
    if (mode != ThemeMode.system) {
      _syncToServer(theme: mode.name);
    }
  }

  Future<void> setCurrency(String code) async {
    final normalized = AppCurrency.byCode(code).code;
    await _prefs.setString(AppConfig.currencyKey, normalized);
    state = state.copyWith(currencyCode: normalized);
    _syncToServer(currency: normalized);
  }

  Future<void> setLanguage(String code) async {
    final normalized = AppLanguage.byCode(code).code;
    await _prefs.setString(AppConfig.languageKey, normalized);
    state = state.copyWith(languageCode: normalized);
    _syncToServer(language: normalized);
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    await _prefs.setBool(AppConfig.notificationsKey, enabled);
    state = state.copyWith(notificationsEnabled: enabled);
    _syncToServer(notificationsEnabled: enabled);
  }

  Future<void> setReduceMotion(bool enabled) async {
    await _prefs.setBool(AppConfig.reduceMotionKey, enabled);
    state = state.copyWith(reduceMotion: enabled);
  }

  /// Saves changes to the API when signed in. Local state is already saved, so
  /// a failed sync does not block the user.
  void _syncToServer({
    String? theme,
    String? currency,
    String? language,
    bool? notificationsEnabled,
  }) {
    if (!ref.read(isAuthenticatedProvider)) return;
    final service = ref.read(settingsServiceProvider);
    unawaited(
      service
          .sync(
            theme: theme,
            currency: currency,
            language: language,
            notificationsEnabled: notificationsEnabled,
          )
          .catchError((Object _) {}),
    );
  }

  static ThemeMode _themeFromString(String? value) {
    switch (value) {
      case 'dark':
        return ThemeMode.dark;
      case 'light':
        return ThemeMode.light;
      default:
        return ThemeMode.system;
    }
  }

  static String _themeToString(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.light:
        return 'light';
      case ThemeMode.system:
        return 'system';
    }
  }
}
