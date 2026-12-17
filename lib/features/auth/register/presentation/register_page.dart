import 'package:flutter/material.dart';
import 'package:pos/l10n/app_localizations.dart';

class RegisterPage extends StatelessWidget {
  const RegisterPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.title_register)),
      body: const SizedBox.shrink(),
    );
  }
}
