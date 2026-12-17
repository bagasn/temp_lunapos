import 'package:flutter/material.dart';
import 'package:pos/core/theme/app_text_styles.dart';
import 'package:pos/features/auth/login/presentation/widgets/login_help_footer.dart';
import 'package:pos/generated/assets.gen.dart';
import 'package:pos/generated/colors.gen.dart';
import 'package:pos/l10n/app_localizations.dart';

class LoginCompactView extends StatelessWidget {
  final Widget form;
  final String appVersion;

  const LoginCompactView({
    super.key,
    required this.form,
    this.appVersion = '',
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _CompactBrandBanner(appVersion: appVersion),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 24,
                      ),
                      child: form,
                    ),
                  ),
                ),
                const SafeArea(top: false, child: LoginHelpFooter()),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CompactBrandBanner extends StatelessWidget {
  final String appVersion;

  const _CompactBrandBanner({this.appVersion = ''});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Container(
      color: AppColors.primary,
      child: Stack(
        children: [
          Positioned.fill(
            child: Assets.images.bgDoodleFullscreen.image(fit: BoxFit.cover),
          ),
          SafeArea(
            bottom: false,
            child: Container(
              padding: EdgeInsets.fromLTRB(
                24,
                appVersion.isNotEmpty ? 36 : 28,
                24,
                28,
              ),
              alignment: Alignment.center,
              child: Assets.images.imgLunaposBrandWhite.svg(width: 200),
            ),
          ),
          if (appVersion.isNotEmpty)
            Positioned(
              top: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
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
        ],
      ),
    );
  }
}
