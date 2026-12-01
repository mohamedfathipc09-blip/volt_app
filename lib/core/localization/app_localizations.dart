import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettingsState {
  final Locale locale;
  final ThemeMode themeMode;
  final String activeStandard; // 'IEC 60364', 'NEC NFPA 70', 'BS 7671'

  const AppSettingsState({
    this.locale = const Locale('ar'),
    this.themeMode = ThemeMode.dark,
    this.activeStandard = 'IEC 60364',
  });

  bool get isAr => locale.languageCode == 'ar';

  // ✅ دالة مساعدة لعرض اسم الكود الهندسي بشكل مقروء
  String get standardDisplayName {
    switch (activeStandard) {
      case 'IEC 60364':
        return 'IEC 60364';
      case 'NEC NFPA 70':
        return 'NEC (NFPA 70)';
      case 'BS 7671':
        return 'BS 7671';
      default:
        return activeStandard;
    }
  }

  AppSettingsState copyWith({
    Locale? locale,
    ThemeMode? themeMode,
    String? activeStandard,
  }) {
    return AppSettingsState(
      locale: locale ?? this.locale,
      themeMode: themeMode ?? this.themeMode,
      activeStandard: activeStandard ?? this.activeStandard,
    );
  }
}

class AppSettingsNotifier extends Notifier<AppSettingsState> {
  static const _kLangKey = 'app_lang';
  static const _kThemeKey = 'app_theme';
  static const _kStandardKey = 'app_standard';

  @override
  AppSettingsState build() {
    // ✅ تحميل الإعدادات المحفوظة بشكل غير متزامن
    _loadPreferences();
    return const AppSettingsState();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final lang = prefs.getString(_kLangKey);
    final theme = prefs.getString(_kThemeKey);
    final standard = prefs.getString(_kStandardKey);

    if (lang != null || theme != null || standard != null) {
      state = state.copyWith(
        locale: lang != null ? Locale(lang) : state.locale,
        themeMode: theme == 'dark'
            ? ThemeMode.dark
            : (theme == 'light' ? ThemeMode.light : state.themeMode),
        activeStandard: standard ?? state.activeStandard,
      );
    }
  }

  Future<void> toggleLanguage() async {
    final newLocale =
        state.isAr ? const Locale('en') : const Locale('ar');
    state = state.copyWith(locale: newLocale);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLangKey, newLocale.languageCode);
  }

  Future<void> toggleTheme() async {
    final newMode = state.themeMode == ThemeMode.dark
        ? ThemeMode.light
        : ThemeMode.dark;
    state = state.copyWith(themeMode: newMode);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _kThemeKey, newMode == ThemeMode.dark ? 'dark' : 'light');
  }

  Future<void> setStandard(String standard) async {
    state = state.copyWith(activeStandard: standard);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kStandardKey, standard);
  }
}

final appSettingsProvider =
    NotifierProvider<AppSettingsNotifier, AppSettingsState>(
  AppSettingsNotifier.new,
);

class AppStrings {
  static String tr(bool isAr, String arText, String enText) =>
      isAr ? arText : enText;
}