import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:pos/core/navigation/app_route_paths.dart';
import 'package:pos/core/network/api_endpoints.dart';
import 'package:pos/core/theme/app_text_styles.dart';
import 'package:pos/features/auth/login/presentation/bloc/login_bloc.dart';
import 'package:pos/features/auth/login/presentation/bloc/login_state.dart';
import 'package:pos/generated/colors.gen.dart';
import 'package:pos/l10n/app_localizations.dart';
import 'package:pos/shared/utilities/url_launcher_helper.dart';
import 'package:pos/shared/widgets/widgets/text_field/text_form_field.dart';

class LoginFormPanel extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final bool obscurePassword;
  final VoidCallback onToggleObscurePassword;
  final VoidCallback onSubmit;

  const LoginFormPanel({
    super.key,
    required this.formKey,
    required this.emailController,
    required this.passwordController,
    required this.obscurePassword,
    required this.onToggleObscurePassword,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return BlocBuilder<LoginBloc, LoginState>(
      builder: (context, state) {
        final isLoading = state is LoginLoading;

        return Form(
          key: formKey,
          child: AutofillGroup(
            onDisposeAction: AutofillContextAction.cancel,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${l10n.txt_welcomeToLuna} 👋',
                  style: const TextStyle(
                    color: AppColors.charcoal800,
                    fontSize: 22,
                  ),
                ),
                Text(
                  l10n.txt_login.toUpperCase(),
                  style: AppTextStyles.headlineLarge.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 24,
                  ),
                ),

                const SizedBox(height: 18),

                // Error message
                if (state is LoginFailure) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.statusError.withAlpha(25),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.statusError.withAlpha(77),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: AppColors.statusError,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            state.error.errorMessage,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.statusError,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                ],

                // Username / Email field
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    l10n.lbl_username,
                    maxLines: 1,
                    style: TextTheme.of(context).labelLarge,
                  ),
                ),
                AppTextFormField(
                  hintText: l10n.hint_inputUsername,
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [
                    AutofillHints.username,
                    AutofillHints.email,
                  ],
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return l10n.err_fieldRequired;
                    }
                    return null;
                  },
                  enabled: !isLoading,
                ),
                const SizedBox(height: 16),

                // Password field
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    l10n.txt_password,
                    maxLines: 1,
                    style: TextTheme.of(context).labelLarge,
                  ),
                ),
                AppTextFormField(
                  hintText: l10n.hint_inputPassword,
                  controller: passwordController,
                  obscureText: obscurePassword,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  onFieldSubmitted: (_) {
                    if (!isLoading) onSubmit();
                  },
                  suffixIcon: IconButton(
                    icon: Icon(
                      obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: AppColors.textLight,
                    ),
                    onPressed: onToggleObscurePassword,
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) {
                      return l10n.err_passwordRequired;
                    }
                    return null;
                  },
                  enabled: !isLoading,
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: isLoading
                        ? null
                        : () => context.push(
                            AppRoutePaths.forgotPassword.path,
                          ),
                    child: Text(
                      l10n.btn_forgetPassword,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Sign In button (styled via AppTheme.elevatedButtonTheme)
                ElevatedButton(
                  onPressed: isLoading ? null : onSubmit,
                  child: Text(l10n.txt_login),
                ),

                const SizedBox(height: 16),

                // Register link
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${l10n.lbl_notHaveAccountYet} ',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textMedium,
                      ),
                    ),
                    GestureDetector(
                      onTap: isLoading
                          ? null
                          : () => UrlLauncherHelper.openExternalUrl(
                              context,
                              ApiEndpoints.registerUrl,
                            ),
                      child: Text(
                        l10n.btn_createAnAccount,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                          decoration: TextDecoration.underline,
                          decorationColor: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
