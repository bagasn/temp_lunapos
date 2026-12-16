import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:loader_overlay/loader_overlay.dart';
import 'package:pos/core/di/injection_container.dart';
import 'package:pos/core/navigation/app_route_paths.dart';
import 'package:pos/core/theme/app_text_styles.dart';
import 'package:pos/features/auth/login_pos/data/datasources/login_pos_local_datasource.dart';
import 'package:pos/features/auth/login_pos/presentation/input_pin/bloc/login_pos_user_bloc.dart';
import 'package:pos/generated/colors.gen.dart';
import 'package:pos/l10n/app_localizations.dart';
import 'package:pos/shared/domain/entities/failure.dart';
import 'package:pos/shared/services/popup_service.dart';
import 'package:pos/shared/widgets/widgets/pin_keyboard_widget.dart';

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
      child: _LoginPosInputPinView(userId: userId, fullName: fullName),
    );
  }
}

class _LoginPosInputPinView extends StatefulWidget {
  final String userId;
  final String fullName;

  const _LoginPosInputPinView({required this.userId, required this.fullName});

  @override
  State<_LoginPosInputPinView> createState() => _LoginPosInputPinViewState();
}

class _LoginPosInputPinViewState extends State<_LoginPosInputPinView> {
  static const int _pinLength = 4;

  /// Accumulates the actual digit characters (max 4).
  String _pin = '';

  void _onKeyPressed(String key) {
    if (key == 'Hapus') {
      if (_pin.isNotEmpty) {
        setState(() => _pin = _pin.substring(0, _pin.length - 1));
      }
    } else {
      if (_pin.length < _pinLength) {
        final newPin = _pin + key;
        setState(() => _pin = newPin);

        // Auto-submit when 4 digits are entered
        if (newPin.length == _pinLength) {
          context.read<LoginPosUserBloc>().add(
            VerifyPinEvent(userId: widget.userId, pin: newPin),
          );
        }
      }
    }
  }

  void _resetPin() {
    setState(() => _pin = '');
  }

  void _goBack() {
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return BlocListener<LoginPosUserBloc, LoginPosUserState>(
      listener: (context, state) {
        if (state is LoginPosUserLoading) {
          context.loaderOverlay.show();
        } else if (context.loaderOverlay.visible) {
          context.loaderOverlay.hide();
        }

        if (state is LoginPosUserSuccess) {
          context.go(AppRoutePaths.home.path);
        } else if (state is LoginPosUserError) {
          _resetPin();
          locator<PopupService>().show(
            context,
            message: _resolveErrorMessage(state.error, l10n),
            type: PopupType.error,
          );
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.primary,
        body: SafeArea(
          child: Row(
            children: [
              Expanded(
                child: _LeftPanel(
                  fullName: widget.fullName,
                  enteredDigits: _pin.length,
                  pinLength: _pinLength,
                  onGoback: _goBack,
                ),
              ),
              VerticalDivider(
                width: 1,
                thickness: 1,
                color: Colors.white.withValues(alpha: 0.15),
              ),
              Expanded(child: PinKeyboardWidget(onKeyPressed: _onKeyPressed)),
            ],
          ),
        ),
      ),
    );
  }
}

class _LeftPanel extends StatelessWidget {
  final String fullName;
  final int enteredDigits;
  final int pinLength;
  final VoidCallback onGoback;

  const _LeftPanel({
    required this.fullName,
    required this.enteredDigits,
    required this.pinLength,
    required this.onGoback,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 160,
          height: 160,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.15),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.3),
              width: 3,
            ),
          ),
          child: Icon(
            Icons.person,
            size: 90,
            color: Colors.white.withValues(alpha: 0.6),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          fullName.isNotEmpty ? fullName : l10n.lbl_posUser,
          style: AppTextStyles.headlineMedium.copyWith(
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: AppColors.textWhite,
          ),
        ),
        const SizedBox(height: 32),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(pinLength, (index) {
            final isFilled = index < enteredDigits;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: _PinBox(isFilled: isFilled),
            );
          }),
        ),
        const SizedBox(height: 32),
        SizedBox(
          width: 150,
          child: FilledButton(
            onPressed: onGoback,
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primary,
              alignment: Alignment.center,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [Icon(Icons.person), Text('Ganti User')],
            ),
          ),
        ),
      ],
    );
  }
}

class _PinBox extends StatelessWidget {
  final bool isFilled;

  const _PinBox({required this.isFilled});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: Colors.white.withValues(alpha: 0.10),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      alignment: Alignment.center,
      child: isFilled ? const Icon(Icons.circle, color: Colors.white) : null,
    );
  }
}
