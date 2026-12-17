import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:loader_overlay/loader_overlay.dart';
import 'package:pos/core/di/injection_container.dart';
import 'package:pos/core/navigation/app_route_paths.dart';
import 'package:pos/features/auth/login/presentation/bloc/login_bloc.dart';
import 'package:pos/features/auth/login/presentation/bloc/login_event.dart';
import 'package:pos/features/auth/login/presentation/bloc/login_state.dart';
import 'package:pos/features/auth/login/presentation/views/login_compact_view.dart';
import 'package:pos/features/auth/login/presentation/views/login_expanded_view.dart';
import 'package:pos/features/auth/login/presentation/widgets/login_form_panel.dart';
import 'package:pos/shared/services/app_version_service.dart';
import 'package:pos/shared/widgets/responsive/responsive_layout.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => locator<LoginBloc>(),
      child: const _LoginView(),
    );
  }
}

class _LoginView extends StatefulWidget {
  const _LoginView();

  @override
  State<_LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<_LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  String _appVersion = '';

  @override
  void initState() {
    super.initState();
    _loadAppVersion();
  }

  Future<void> _loadAppVersion() async {
    final version = await AppVersionService.getAppVersion();
    if (!mounted || version.isEmpty) return;
    setState(() {
      _appVersion = version;
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _toggleObscurePassword() {
    setState(() {
      _obscurePassword = !_obscurePassword;
    });
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<LoginBloc>().add(
      LoginSubmitted(
        username: _emailController.text.trim(),
        password: _passwordController.text,
      ),
    );
  }

  Widget _buildForm() {
    return LoginFormPanel(
      formKey: _formKey,
      emailController: _emailController,
      passwordController: _passwordController,
      obscurePassword: _obscurePassword,
      onToggleObscurePassword: _toggleObscurePassword,
      onSubmit: _submit,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<LoginBloc, LoginState>(
      listener: (context, state) {
        if (state is LoginLoading) {
          context.loaderOverlay.show();
        } else if (context.loaderOverlay.visible) {
          context.loaderOverlay.hide();
        }

        if (state is LoginSuccess) {
          TextInput.finishAutofillContext(shouldSave: true);
          _emailController.clear();
          _passwordController.clear();

          context.go(AppRoutePaths.selectOutlet.path);
        }
      },
      child: Scaffold(
        body: ResponsiveLayout(
          compact: (_) =>
              LoginCompactView(form: _buildForm(), appVersion: _appVersion),
          expanded: (_) =>
              LoginExpandedView(form: _buildForm(), appVersion: _appVersion),
        ),
      ),
    );
  }
}
