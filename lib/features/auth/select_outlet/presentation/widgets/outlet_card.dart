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
          padding: const EdgeInsets.only(right: 12),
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
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildAvatar(),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      outlet.outletName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.start,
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
                      textAlign: TextAlign.start,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: Colors.white.withAlpha(179),
                      ),
                    ),
                  ],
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
      return ClipRRect(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(12),
          bottomLeft: Radius.circular(12),
        ),
        child: Image.network(
          pictureUrl,
          width: 86,
          height: 86,
          fit: BoxFit.cover,
          errorBuilder: (ctx, err, stack) => _defaultAvatar(),
        ),
      );
    }
    return _defaultAvatar();
  }

  Widget _defaultAvatar() {
    final iSplit = outlet.outletName.split(' ');
    String initials = '';
    for (int i = 0; i < iSplit.length; i++) {
      try {
        if (initials.length < 2) {
          initials += iSplit[i].substring(0, 1);
        } else {
          break;
        }
      } catch (_) {}
    }

    return Container(
      width: 86,
      height: 86,
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(51),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(12),
          bottomLeft: Radius.circular(12),
        ),
      ),
      child: Center(
        child: Text(
          initials.isNotEmpty ? initials.toUpperCase() : '??',
          style: AppTextStyles.headlineMedium.copyWith(
            color: AppColors.textWhite,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
