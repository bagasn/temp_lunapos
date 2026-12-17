import 'package:flutter/material.dart';
import 'package:pos/core/theme/app_text_styles.dart';
import 'package:pos/generated/assets.gen.dart';
import 'package:pos/generated/colors.gen.dart';
import 'package:pos/l10n/app_localizations.dart';

class LoginLeftPanel extends StatelessWidget {
  final String appVersion;

  const LoginLeftPanel({super.key, this.appVersion = ''});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Container(
      decoration: const BoxDecoration(color: AppColors.primary),
      child: Stack(
        children: [
          Positioned.fill(
            child: Assets.images.bgDoodlePortrait.image(fit: BoxFit.cover),
          ),
          if (appVersion.isNotEmpty)
            Positioned(
              top: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  child: Text(
                    l10n.txt_appVersion(appVersion),
                    textAlign: TextAlign.right,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: Colors.white.withAlpha(200),
                    ),
                  ),
                ),
              ),
            ),
          Positioned.fill(
            child: Align(
              alignment: Alignment.center,
              child: Assets.images.imgLunaposBrandWhite.svg(width: 280),
            ),
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                '© 2026 - PT LUNA Aplikasi Indonesia. All rights reserved.',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.charcoal200,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
