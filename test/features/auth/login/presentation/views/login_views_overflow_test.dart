import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/app_theme.dart';
import 'package:pos/features/auth/login/presentation/bloc/login_bloc.dart';
import 'package:pos/features/auth/login/presentation/bloc/login_event.dart';
import 'package:pos/features/auth/login/presentation/bloc/login_state.dart';
import 'package:pos/features/auth/login/presentation/views/login_compact_view.dart';
import 'package:pos/features/auth/login/presentation/views/login_expanded_view.dart';
import 'package:pos/features/auth/login/presentation/widgets/login_form_panel.dart';
import 'package:pos/l10n/app_localizations.dart';
import 'package:pos/shared/domain/entities/failure.dart';

class _FakeLoginBloc extends Bloc<LoginEvent, LoginState> implements LoginBloc {
  _FakeLoginBloc(super.initialState);
}

void main() {
  Future<GlobalKey<FormState>> pumpLoginView(
    WidgetTester tester, {
    required Size size,
    required Widget Function(Widget form) viewBuilder,
    required LoginState state,
  }) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = size;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final formKey = GlobalKey<FormState>();
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    addTearDown(emailController.dispose);
    addTearDown(passwordController.dispose);

    final bloc = _FakeLoginBloc(state);
    addTearDown(bloc.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        locale: const Locale('id'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          // Compensate for Flutter test's square-glyph Ahem font width.
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(0.6)),
          child: child!,
        ),
        home: BlocProvider<LoginBloc>.value(
          value: bloc,
          child: Scaffold(
            body: viewBuilder(
              LoginFormPanel(
                formKey: formKey,
                emailController: emailController,
                passwordController: passwordController,
                obscurePassword: true,
                onToggleObscurePassword: () {},
                onSubmit: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return formKey;
  }

  group('Login views overflow regression tests', () {
    const failureState = LoginFailure(
      NetworkFailure(400, 'Username or password is incorrect.'),
    );

    testWidgets(
      'LoginExpandedView renders without overflow on short viewport (1024x520 & 844x390) with failure banner and validation errors',
      (tester) async {
        for (final size in const [Size(1024, 520), Size(844, 390)]) {
          final formKey = await pumpLoginView(
            tester,
            size: size,
            viewBuilder: (form) => LoginExpandedView(form: form),
            state: failureState,
          );

          expect(
            find.text('[400] Username or password is incorrect.'),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);

          // Trigger validation errors as well to add even more vertical height.
          formKey.currentState!.validate();
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          // Scrollable right panel should allow scrolling down to the footer.
          await tester.drag(
            find.byType(SingleChildScrollView),
            const Offset(0, -300),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'LoginCompactView renders without overflow on short phone viewport (390x520) with failure banner and validation errors',
      (tester) async {
        final formKey = await pumpLoginView(
          tester,
          size: const Size(390, 520),
          viewBuilder: (form) => LoginCompactView(form: form),
          state: failureState,
        );

        expect(
          find.text('[400] Username or password is incorrect.'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        formKey.currentState!.validate();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, -300),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
