import 'package:flutter/widgets.dart';
import 'package:pos/core/di/injection_container.dart';
import 'package:pos/shared/services/language_service.dart';

Future<void> checkAndSetDeviceLocale() async {
  final languageService = locator<LanguageService>();
  final deviceLocale = WidgetsBinding.instance.platformDispatcher.locale;
  await languageService.initLocale(deviceLocale: deviceLocale);
}
