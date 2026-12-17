import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:loader_overlay/loader_overlay.dart';
import 'package:pos/core/di/injection_container.dart';
import 'package:pos/core/navigation/app_route_paths.dart';
import 'package:pos/core/theme/app_text_styles.dart';
import 'package:pos/features/auth/forgot_password/presentation/bloc/forgot_password_bloc.dart';
import 'package:pos/features/auth/forgot_password/presentation/bloc/forgot_password_event.dart';
import 'package:pos/features/auth/forgot_password/presentation/bloc/forgot_password_state.dart';
import 'package:pos/generated/assets.gen.dart';
import 'package:pos/generated/colors.gen.dart';
import 'package:pos/l10n/app_localizations.dart';
import 'package:pos/shared/domain/entities/failure.dart';
import 'package:pos/shared/services/popup_service.dart';
import 'package:pos/shared/utilities/regex_util.dart';
import 'package:pos/shared/widgets/widgets/text_field/text_form_field.dart';

class ForgotPasswordPage extends StatelessWidget {
  const ForgotPasswordPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => locator<ForgotPasswordBloc>(),
      child: const _ForgotPasswordView(),
    );
  }
}

class _ForgotPasswordView extends StatefulWidget {
  const _ForgotPasswordView();

  @override
  State<_ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<_ForgotPasswordView> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _isEmailValid = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _onEmailChanged(String value) {
    final isValid = RegexUtil.isValidEmail(value);
    if (isValid != _isEmailValid) {
      setState(() {
        _isEmailValid = isValid;
      });
    }
  }

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutePaths.login.path);
    }
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<ForgotPasswordBloc>().add(
      ForgotPasswordSubmitted(email: _emailController.text.trim()),
    );
  }

  String _resolveErrorMessage(Failure failure, AppLocalizations l10n) {
    if (failure is ServerFailure) {
      final code = failure.message.trim().toLowerCase();
      if (code == 'unregistered') {
        return l10n.err_emailNotRegistered;
      }
      if (failure.message.trim().isNotEmpty) {
        return failure.message;
      }
      return l10n.err_forgotPasswordFailed;
    }
    return failure.errorMessage;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return BlocConsumer<ForgotPasswordBloc, ForgotPasswordState>(
      listener: (context, state) {
        if (state is ForgotPasswordLoading) {
          context.loaderOverlay.show();
        } else if (context.loaderOverlay.visible) {
          context.loaderOverlay.hide();
        }

        if (state is ForgotPasswordSuccess) {
          locator<PopupService>().show(
            context,
            message: l10n.msg_forgotPasswordSuccess,
            type: PopupType.success,
          );
          _goBack();
        } else if (state is ForgotPasswordFailure) {
          locator<PopupService>().show(
            context,
            message: _resolveErrorMessage(state.error, l10n),
            type: PopupType.error,
          );
        }
      },
      builder: (context, state) {
        final isLoading = state is ForgotPasswordLoading;

        return Scaffold(
          backgroundColor: AppColors.backgroundLight,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 32,
                          ),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Brand logo & wordmark
                                Center(
                                  child: Assets.icons.icLunaposLogo.svg(
                                    width: 68,
                                    height: 68,
                                    colorFilter: const ColorFilter.mode(
                                      AppColors.primary,
                                      BlendMode.srcIn,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Center(
                                  child: Assets.images.imgLunaposBrandOriginal
                                      .svg(height: 26),
                                ),

                                const SizedBox(height: 36),

                                // Title
                                Text(
                                  l10n.title_forgotPassword,
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.headlineLarge.copyWith(
                                    color: AppColors.textDark,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 16),

                                // Description
                                Text(
                                  l10n.desc_forgotPassword,
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.bodyMedium.copyWith(
                                    color: AppColors.textLight,
                                    height: 1.5,
                                  ),
                                ),

                                const SizedBox(height: 28),

                                // Error banner
                                if (state is ForgotPasswordFailure) ...[
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: AppColors.statusError.withAlpha(
                                        25,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: AppColors.statusError.withAlpha(
                                          77,
                                        ),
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
                                            _resolveErrorMessage(
                                              state.error,
                                              l10n,
                                            ),
                                            style: AppTextStyles.bodySmall
                                                .copyWith(
                                                  color: AppColors.statusError,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                ],

                                // Email input
                                AppTextFormField(
                                  controller: _emailController,
                                  hintText: l10n.hint_email,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.done,
                                  autofillHints: const [AutofillHints.email],
                                  enabled: !isLoading,
                                  onChanged: _onEmailChanged,
                                  onFieldSubmitted: (_) {
                                    if (!isLoading) _submit();
                                  },
                                  suffixIcon: _isEmailValid
                                      ? const Icon(
                                          Icons.check_circle_outline,
                                          color: AppColors.primary,
                                          size: 20,
                                        )
                                      : null,
                                  validator: (value) {
                                    final trimmed = value?.trim() ?? '';
                                    if (trimmed.isEmpty) {
                                      return l10n.err_fieldRequired;
                                    }
                                    if (!RegexUtil.isValidEmail(trimmed)) {
                                      return l10n.err_invalidEmail;
                                    }
                                    return null;
                                  },
                                ),

                                const SizedBox(height: 20),

                                // Action buttons
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: isLoading ? null : _goBack,
                                        child: Text(l10n.btn_cancel),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: ElevatedButton(
                                        onPressed: isLoading ? null : _submit,
                                        child: Text(l10n.btn_sendLink),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}
