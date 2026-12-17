import 'package:flutter/material.dart';
import 'package:pos/core/theme/app_text_styles.dart';
import 'package:pos/features/auth/login_pos/presentation/input_pin/widgets/pin_indicator_box.dart';
import 'package:pos/generated/colors.gen.dart';
import 'package:pos/l10n/app_localizations.dart';

class PinUserInfoPanel extends StatelessWidget {
  final String fullName;
  final int enteredDigits;
  final int pinLength;
  final bool isCompact;
  final bool isLoading;
  final VoidCallback onChangeUser;

  const PinUserInfoPanel({
    super.key,
    required this.fullName,
    required this.enteredDigits,
    required this.pinLength,
    required this.onChangeUser,
    this.isCompact = false,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    final avatarSize = isCompact ? 80.0 : 160.0;
    final avatarIconSize = isCompact ? 44.0 : 90.0;
    final pinBoxSize = isCompact ? 54.0 : 72.0;
    final pinBoxSpacing = isCompact ? 6.0 : 8.0;
    final nameSpacing = isCompact ? 12.0 : 24.0;
    final sectionSpacing = isCompact ? 16.0 : 32.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: avatarSize,
          height: avatarSize,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.15),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.3),
              width: isCompact ? 2 : 3,
            ),
          ),
          child: Icon(
            Icons.person,
            size: avatarIconSize,
            color: Colors.white.withValues(alpha: 0.6),
          ),
        ),
        SizedBox(height: nameSpacing),
        Text(
          fullName.isNotEmpty ? fullName : l10n.lbl_posUser,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: AppTextStyles.headlineMedium.copyWith(
            fontSize: isCompact ? 18 : 22,
            fontWeight: FontWeight.w600,
            color: AppColors.textWhite,
          ),
        ),
        SizedBox(height: sectionSpacing),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(pinLength, (index) {
            final isFilled = index < enteredDigits;
            return Padding(
              padding: EdgeInsets.symmetric(horizontal: pinBoxSpacing),
              child: PinIndicatorBox(isFilled: isFilled, size: pinBoxSize),
            );
          }),
        ),
        SizedBox(height: sectionSpacing),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 150),
          child: FilledButton.icon(
            onPressed: isLoading ? null : onChangeUser,
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primary,
              disabledBackgroundColor: Colors.white.withValues(alpha: 0.5),
              disabledForegroundColor: AppColors.primary.withValues(alpha: 0.6),
            ),
            icon: const Icon(Icons.person),
            label: Text(l10n.btn_changeUser),
          ),
        ),
      ],
    );
  }
}
