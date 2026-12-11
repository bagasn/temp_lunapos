import 'package:flutter/widgets.dart';
import 'package:injectable/injectable.dart';
import 'package:intl/intl.dart';
import 'package:pos/core/local_storage/setting_preferences.dart';

enum LanguageCode {
  id('id', Locale('id'), 'Bahasa Indonesia'),
  en('en', Locale('en'), 'English');

  final String code;
  final Locale locale;
  final String displayName;

  const LanguageCode(this.code, this.locale, this.displayName);

  String get displayCode => code.toUpperCase();

  static LanguageCode fromCode(String? code) {
    if (code == null) return LanguageCode.en;
    for (final lang in LanguageCode.values) {
      if (lang.code.toLowerCase() == code.toLowerCase() ||
          lang.name.toLowerCase() == code.toLowerCase()) {
        return lang;
      }
    }
    return LanguageCode.en;
  }

  static LanguageCode fromLocale(Locale locale) {
    for (final lang in LanguageCode.values) {
      if (lang.locale.languageCode == locale.languageCode &&
          lang.locale.countryCode != null &&
          lang.locale.countryCode == locale.countryCode) {
        return lang;
      }
    }
    for (final lang in LanguageCode.values) {
      if (lang.locale.languageCode == locale.languageCode &&
          lang.locale.countryCode == null) {
        return lang;
      }
    }
    return LanguageCode.en;
  }
}

@singleton
class LanguageService extends ChangeNotifier {
  static final Locale localeID = LanguageCode.id.locale;
  static final Locale localeEN = LanguageCode.en.locale;

  static final Iterable<Locale> supportedLocales = [
    localeID, // Indonesian (id)
    localeEN, // English (en)
  ];

  final SettingPreferences preferences;

  LanguageService(this.preferences);

  Locale _current = localeEN;

  Locale get currentLocale => _current;

  LanguageCode get currentLanguageCode => LanguageCode.fromLocale(_current);

  Future<void> initLocale({Locale? deviceLocale}) async {
    final String? savedLocale = await preferences.getLocale();

    if (savedLocale != null) {
      final langCode = LanguageCode.fromCode(savedLocale);
      await setLocale(langCode);
      return;
    }

    final resolvedLocale =
        deviceLocale ?? WidgetsBinding.instance.platformDispatcher.locale;
    final langCode = LanguageCode.fromLocale(resolvedLocale);
    await setLocale(langCode);
  }

  Future<void> setLocale(LanguageCode languageCode) async {
    _current = languageCode.locale;
    Intl.defaultLocale = languageCode.code;

    notifyListeners();
    await preferences.setLocale(languageCode.code);
  }
}
