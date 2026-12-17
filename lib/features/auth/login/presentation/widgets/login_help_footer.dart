import 'package:flutter/material.dart';
import 'package:pos/core/network/api_endpoints.dart';
import 'package:pos/features/auth/login/presentation/widgets/auth_language_selector.dart';
import 'package:pos/generated/colors.gen.dart';
import 'package:pos/l10n/app_localizations.dart';
import 'package:pos/shared/utilities/url_launcher_helper.dart';

class LoginHelpFooter extends StatelessWidget {
  final VoidCallback? onNeedHelpPressed;

  const LoginHelpFooter({super.key, this.onNeedHelpPressed});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.charcoal200)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          TextButton.icon(
            onPressed:
                onNeedHelpPressed ??
                () => UrlLauncherHelper.openExternalUrl(
                  context,
                  ApiEndpoints.helpWhatsappUrl,
                ),
            icon: const Icon(Icons.help_outline, size: 16),
            label: Text(l10n.btn_needHelp),
            style: TextButton.styleFrom(foregroundColor: AppColors.textLight),
          ),
          const Spacer(),
          const AuthLanguageSelector(),
        ],
      ),
    );
  }
}
