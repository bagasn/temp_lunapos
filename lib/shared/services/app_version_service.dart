import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pos/core/di/injection_container.dart';
import 'package:pos/core/network/api_endpoints.dart';

class AppVersionService {
  AppVersionService._();

  /// Resolves the app version from platform package metadata, falling back to
  /// [ApiEndpoints.appVersion] when platform metadata is unavailable.
  /// Appends `-dev` when running in [Env.dev].
  static Future<String> getAppVersion() async {
    String baseVersion = '';
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      baseVersion = packageInfo.version.trim();
    } catch (_) {
      // Fall back to dotenv APP_VERSION if platform channel is unavailable.
    }

    if (baseVersion.isEmpty) {
      try {
        baseVersion = ApiEndpoints.appVersion.trim();
      } catch (_) {
        baseVersion = '';
      }
    }

    if (baseVersion.isEmpty) return '';
    if (kIsWeb) {
      return Env.isDev ? '$baseVersion-dev' : baseVersion;
    }
    return baseVersion;
  }
}
