import 'package:flutter/material.dart';
import 'package:pos/core/di/injection_container.dart';
import 'package:pos/l10n/app_localizations.dart';
import 'package:pos/shared/services/popup_service.dart';
import 'package:url_launcher/url_launcher.dart';

final class UrlLauncherHelper {
  const UrlLauncherHelper._();

  static Future<void> openExternalUrl(BuildContext context, String url) async {
    final l10n = AppLocalizations.of(context)!;
    final uri = Uri.parse(url);
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        await locator<PopupService>().show(
          context,
          message: l10n.err_openUrlFailed,
          type: PopupType.error,
        );
      }
    } catch (_) {
      if (context.mounted) {
        await locator<PopupService>().show(
          context,
          message: l10n.err_openUrlFailed,
          type: PopupType.error,
        );
      }
    }
  }
}
