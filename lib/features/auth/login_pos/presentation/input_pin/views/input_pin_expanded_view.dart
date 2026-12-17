import 'package:flutter/material.dart';
import 'package:pos/features/auth/login_pos/presentation/input_pin/widgets/pin_user_info_panel.dart';
import 'package:pos/shared/widgets/widgets/pin_keyboard_widget.dart';

class InputPinExpandedView extends StatelessWidget {
  static const double _compactHeightThreshold = 480;

  final String fullName;
  final int enteredDigits;
  final int pinLength;
  final bool isLoading;
  final VoidCallback onChangeUser;
  final ValueChanged<int> onKeyPressed;

  const InputPinExpandedView({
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
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 1024, maxHeight: 560),
        child: Row(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isCompactPanel =
                      constraints.maxHeight < _compactHeightThreshold;

                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 16,
                          ),
                          child: PinUserInfoPanel(
                            fullName: fullName,
                            enteredDigits: enteredDigits,
                            pinLength: pinLength,
                            isCompact: isCompactPanel,
                            isLoading: isLoading,
                            onChangeUser: onChangeUser,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            VerticalDivider(
              width: 1,
              thickness: 1,
              color: Colors.white.withValues(alpha: 0.15),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: PinKeyboardWidget(
                  enabled: !isLoading,
                  onKeyPressed: onKeyPressed,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
