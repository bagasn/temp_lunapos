import 'package:flutter/material.dart';
import 'package:pos/core/theme/app_text_styles.dart';
import 'package:pos/features/auth/select_outlet/domain/entities/auth_outlet_entity.dart';
import 'package:pos/generated/colors.gen.dart';

class OutletCard extends StatelessWidget {
  final AuthOutletEntity outlet;
  final VoidCallback onTap;
  final bool isSelected;

  const OutletCard({
    super.key,
    required this.outlet,
    required this.onTap,
    this.isSelected = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isSelected
                ? Colors.white.withAlpha(51)
                : Colors.white.withAlpha(26),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? Colors.white.withAlpha(204)
                  : Colors.white.withAlpha(77),
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildAvatar(),
              const SizedBox(height: 12),
              Text(
                outlet.outletName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppTextStyles.titleMedium.copyWith(
                  color: AppColors.textWhite,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                outlet.companyName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppTextStyles.bodySmall.copyWith(
                  color: Colors.white.withAlpha(179),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar() {
    final pictureUrl = outlet.outletPictureUrl;
    if (pictureUrl != null && pictureUrl.isNotEmpty) {
      return ClipOval(
        child: Image.network(
          pictureUrl,
          width: 56,
          height: 56,
          fit: BoxFit.cover,
          errorBuilder: (ctx, err, stack) => _defaultAvatar(),
        ),
      );
    }
    return _defaultAvatar();
  }

  Widget _defaultAvatar() {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(51),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          outlet.outletName.isNotEmpty
              ? outlet.outletName[0].toUpperCase()
              : 'O',
          style: AppTextStyles.headlineMedium.copyWith(
            color: AppColors.textWhite,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
