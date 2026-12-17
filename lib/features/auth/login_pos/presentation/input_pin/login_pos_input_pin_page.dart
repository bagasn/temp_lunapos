import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:loader_overlay/loader_overlay.dart';
import 'package:pos/core/di/injection_container.dart';
import 'package:pos/core/navigation/app_route_paths.dart';
import 'package:pos/features/auth/login_pos/domain/entities/login_pos_error_code.dart';
import 'package:pos/features/auth/login_pos/presentation/input_pin/bloc/login_pos_user_bloc.dart';
import 'package:pos/features/auth/login_pos/presentation/input_pin/views/input_pin_compact_view.dart';
import 'package:pos/features/auth/login_pos/presentation/input_pin/views/input_pin_expanded_view.dart';
import 'package:pos/generated/colors.gen.dart';
import 'package:pos/l10n/app_localizations.dart';
import 'package:pos/shared/domain/entities/failure.dart';
import 'package:pos/shared/services/popup_service.dart';
import 'package:pos/shared/widgets/responsive/responsive_layout.dart';

class LoginPosInputPinPage extends StatelessWidget {
  final String userId;
  final String fullName;

  const LoginPosInputPinPage({
    super.key,
    required this.userId,
    required this.fullName,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => locator<LoginPosUserBloc>(),
      child: LoginPosInputPinView(userId: userId, fullName: fullName),
    );
  }
}

class LoginPosInputPinView extends StatelessWidget {
  final String userId;
  final String fullName;
  final VoidCallback? onSuccess;
  final VoidCallback? onChangeUser;
  final void Function(BuildContext context, String message)? onError;

  const LoginPosInputPinView({
    super.key,
    required this.userId,
    required this.fullName,
    this.onSuccess,
    this.onChangeUser,
    this.onError,
  });

  void _goBack(BuildContext context) {
    if (onChangeUser != null) {
      onChangeUser!();
      return;
    }

    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutePaths.loginPos.path);
    }
  }

  String _resolveErrorMessage(Failure failure, AppLocalizations l10n) {
    switch (failure.message) {
      case LoginPosErrorCode.databaseUnavailable:
        return l10n.err_databaseUnavailable;
      case LoginPosErrorCode.userNotFound:
        return l10n.err_userNotFound;
      case LoginPosErrorCode.userHasNoPin:
        return l10n.err_userHasNoPin;
      case LoginPosErrorCode.invalidPin:
        return l10n.err_invalidPin;
      default:
        return failure.errorMessage;
    }
  }

  void _onKeyPressed(BuildContext context, int keyValue) {
    context.read<LoginPosUserBloc>().add(
      PinKeyPressedEvent(userId: userId, keyValue: keyValue),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return BlocConsumer<LoginPosUserBloc, LoginPosUserState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        if (state.status == LoginPosUserStatus.loading) {
          context.loaderOverlay.show();
        } else if (context.loaderOverlay.visible) {
          context.loaderOverlay.hide();
        }

        if (state.status == LoginPosUserStatus.success) {
          if (onSuccess != null) {
            onSuccess!();
          } else {
            context.go(AppRoutePaths.home.path);
          }
        } else if (state.status == LoginPosUserStatus.error &&
            state.error != null) {
          final message = _resolveErrorMessage(state.error!, l10n);
          if (onError != null) {
            onError!(context, message);
          } else {
            locator<PopupService>().show(
              context,
              message: message,
              type: PopupType.error,
            );
          }
        }
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: AppColors.primary,
          body: SafeArea(
            child: ResponsiveLayout(
              compact: (_) => InputPinCompactView(
                fullName: fullName,
                enteredDigits: state.enteredDigits,
                pinLength: LoginPosUserState.pinLength,
                isLoading: state.isLoading,
                onChangeUser: () => _goBack(context),
                onKeyPressed: (keyValue) => _onKeyPressed(context, keyValue),
              ),
              expanded: (_) => InputPinExpandedView(
                fullName: fullName,
                enteredDigits: state.enteredDigits,
                pinLength: LoginPosUserState.pinLength,
                isLoading: state.isLoading,
                onChangeUser: () => _goBack(context),
                onKeyPressed: (keyValue) => _onKeyPressed(context, keyValue),
              ),
            ),
          ),
        );
      },
    );
  }
}
