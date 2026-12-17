import 'package:flutter/material.dart';
import 'package:pos/features/auth/login_pos/presentation/input_pin/widgets/pin_user_info_panel.dart';
import 'package:pos/shared/widgets/responsive/responsive_layout.dart';
import 'package:pos/shared/widgets/widgets/pin_keyboard_widget.dart';

class InputPinCompactView extends StatelessWidget {
  static const double _minNonScrollHeight = 580;
  static const double _compactHeightThreshold = 760;

  final String fullName;
  final int enteredDigits;
  final int pinLength;
  final bool isLoading;
  final VoidCallback onChangeUser;
  final ValueChanged<int> onKeyPressed;

  const InputPinCompactView({
    super.key,
    required this.fullName,
    required this.enteredDigits,
    required this.pinLength,
    required this.isLoading,
    required this.onChangeUser,
    required this.onKeyPressed,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompactPanel =
            constraints.maxWidth < AppBreakpoints.compact ||
            constraints.maxHeight < _compactHeightThreshold;

        final infoPanel = Padding(
          padding: EdgeInsets.symmetric(
            horizontal: 24,
            vertical: isCompactPanel ? 16 : 24,
          ),
          child: PinUserInfoPanel(
            fullName: fullName,
            enteredDigits: enteredDigits,
            pinLength: pinLength,
            isCompact: isCompactPanel,
            isLoading: isLoading,
            onChangeUser: onChangeUser,
          ),
        );

        final divider = Divider(
          height: 1,
          thickness: 1,
          color: Colors.white.withValues(alpha: 0.15),
        );

        final keyboard = PinKeyboardWidget(
          enabled: !isLoading,
          onKeyPressed: onKeyPressed,
        );

        if (constraints.maxHeight < _minNonScrollHeight) {
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  infoPanel,
                  divider,
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: SizedBox(
                      height: 380,
                      child: PinKeyboardWidget(
                        enabled: !isLoading,
                        maxHeight: 380,
                        onKeyPressed: onKeyPressed,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return Column(
          children: [
            infoPanel,
            divider,
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: keyboard,
              ),
            ),
          ],
        );
      },
    );
  }
}
