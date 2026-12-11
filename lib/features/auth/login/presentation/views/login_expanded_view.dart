import 'package:flutter/material.dart';
import 'package:pos/features/auth/login/presentation/widgets/login_help_footer.dart';
import 'package:pos/features/auth/login/presentation/widgets/login_left_panel.dart';

class LoginExpandedView extends StatelessWidget {
  final Widget form;
  final String appVersion;

  const LoginExpandedView({
    super.key,
    required this.form,
    this.appVersion = '',
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: LoginLeftPanel(appVersion: appVersion)),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox.shrink(),
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 480),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 32,
                              vertical: 24,
                            ),
                            child: form,
                          ),
                        ),
                      ),
                      const LoginHelpFooter(),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
