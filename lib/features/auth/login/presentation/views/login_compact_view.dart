import 'package:flutter/material.dart';
import 'package:pos/features/auth/login/presentation/widgets/login_help_footer.dart';
import 'package:pos/generated/assets.gen.dart';
import 'package:pos/generated/colors.gen.dart';

class LoginCompactView extends StatelessWidget {
  final Widget form;

  const LoginCompactView({super.key, required this.form});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _CompactBrandBanner(),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 450),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 24,
                      ),
                      child: form,
                    ),
                  ),
                ),
                const SafeArea(top: false, child: LoginHelpFooter()),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CompactBrandBanner extends StatelessWidget {
  const _CompactBrandBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primary,
      height: 150,
      child: Stack(
        children: [
          Positioned.fill(
            child: Assets.images.bgDoodleFullscreen.image(fit: BoxFit.cover),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Text(
                'Version 1.0.0',
                textAlign: TextAlign.right,
                style: TextStyle(
                  color: Colors.white.withAlpha(180),
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
              alignment: Alignment.center,
              child: Assets.images.imgLunaposBrandWhite.svg(width: 200),
            ),
          ),
        ],
      ),
    );
  }
}
