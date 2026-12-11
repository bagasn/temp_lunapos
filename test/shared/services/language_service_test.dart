import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:pos/core/local_storage/setting_preferences.dart';
import 'package:pos/shared/services/language_service.dart';

class _InMemorySettingPreferences implements SettingPreferences {
  String? _locale;

  _InMemorySettingPreferences({String? initialLocale}) : _locale = initialLocale;

  @override
  Future<String?> getLocale() async => _locale;

  @override
  Future<void> setLocale(String locale) async {
    _locale = locale;
  }

  @override
  Future<void> clear() async {}

  @override
  Future<String?> getLastSyncTime() async => null;

  @override
  Future<int> getOrderView() async => 0;

  @override
  Future<void> setLastSyncTime(String isoTime) async {}

  @override
  Future<void> setOrderView(int orderView) async {}
}

void main() {
  group('LanguageCode', () {
    test('fromCode resolves supported codes and falls back to en', () {
      expect(LanguageCode.fromCode('id'), LanguageCode.id);
      expect(LanguageCode.fromCode('ID'), LanguageCode.id);
      expect(LanguageCode.fromCode('en'), LanguageCode.en);
      expect(LanguageCode.fromCode('fr'), LanguageCode.en);
      expect(LanguageCode.fromCode(null), LanguageCode.en);
    });

    test('fromLocale resolves matching languageCode and falls back to en', () {
      expect(LanguageCode.fromLocale(const Locale('id', 'ID')), LanguageCode.id);
      expect(LanguageCode.fromLocale(const Locale('en', 'US')), LanguageCode.en);
      expect(LanguageCode.fromLocale(const Locale('ja', 'JP')), LanguageCode.en);
    });
  });

  group('LanguageService', () {
    test('initLocale prioritizes saved preference over deviceLocale', () async {
      final prefs = _InMemorySettingPreferences(initialLocale: 'id');
      final service = LanguageService(prefs);

      await service.initLocale(deviceLocale: const Locale('en', 'US'));

      expect(service.currentLanguageCode, LanguageCode.id);
      expect(service.currentLocale, const Locale('id'));
      expect(Intl.defaultLocale, 'id');
    });

    test('initLocale detects supported deviceLocale when no saved preference', () async {
      final prefs = _InMemorySettingPreferences();
      final service = LanguageService(prefs);

      await service.initLocale(deviceLocale: const Locale('id', 'ID'));

      expect(service.currentLanguageCode, LanguageCode.id);
      expect(await prefs.getLocale(), 'id');
    });

    test('initLocale falls back to en for unsupported deviceLocale', () async {
      final prefs = _InMemorySettingPreferences();
      final service = LanguageService(prefs);

      await service.initLocale(deviceLocale: const Locale('ja', 'JP'));

      expect(service.currentLanguageCode, LanguageCode.en);
      expect(service.currentLocale, const Locale('en'));
      expect(await prefs.getLocale(), 'en');
    });

    test('setLocale updates locale, Intl.defaultLocale, prefs, and notifies listeners', () async {
      final prefs = _InMemorySettingPreferences();
      final service = LanguageService(prefs);
      var notifyCount = 0;
      service.addListener(() => notifyCount++);

      await service.setLocale(LanguageCode.id);

      expect(service.currentLanguageCode, LanguageCode.id);
      expect(Intl.defaultLocale, 'id');
      expect(await prefs.getLocale(), 'id');
      expect(notifyCount, 1);
    });
  });
}
