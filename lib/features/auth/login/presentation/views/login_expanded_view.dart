import 'package:flutter/material.dart';
import 'package:pos/features/auth/login/presentation/widgets/login_help_footer.dart';
import 'package:pos/features/auth/login/presentation/widgets/login_left_panel.dart';

class LoginExpandedView extends StatelessWidget {
  final Widget form;

  const LoginExpandedView({super.key, required this.form});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: LoginLeftPanel()),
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
