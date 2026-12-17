import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/local_storage/setting_preferences.dart';
import 'package:pos/core/theme/app_theme.dart';
import 'package:pos/features/auth/login/presentation/bloc/login_bloc.dart';
import 'package:pos/features/auth/login/presentation/bloc/login_event.dart';
import 'package:pos/features/auth/login/presentation/bloc/login_state.dart';
import 'package:pos/features/auth/login/presentation/views/login_compact_view.dart';
import 'package:pos/features/auth/login/presentation/views/login_expanded_view.dart';
import 'package:pos/features/auth/login/presentation/widgets/auth_language_selector.dart';
import 'package:pos/features/auth/login/presentation/widgets/login_form_panel.dart';
import 'package:pos/l10n/app_localizations.dart';
import 'package:pos/shared/domain/entities/failure.dart';
import 'package:pos/shared/services/language_service.dart';
import 'package:provider/provider.dart';

class _FakeLoginBloc extends Bloc<LoginEvent, LoginState> implements LoginBloc {
  _FakeLoginBloc(super.initialState);
}

class _FakeSettingPreferences implements SettingPreferences {
  String? _locale;

  @override
  Future<String?> getLocale() async => _locale;

  @override
  Future<void> setLocale(String locale) async {
    _locale = locale;
  }

  @override
  Future<void> clear() async {}

  @override
  Future<String?> getLastSyncTime() async => null;

  @override
  Future<int> getOrderView() async => 0;

  @override
  Future<void> setLastSyncTime(String isoTime) async {}

  @override
  Future<void> setOrderView(int orderView) async {}
}

void main() {
  Future<GlobalKey<FormState>> pumpLoginView(
    WidgetTester tester, {
    required Size size,
    required Widget Function(Widget form) viewBuilder,
    required LoginState state,
    LanguageCode initialLang = LanguageCode.id,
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

    final languageService = LanguageService(_FakeSettingPreferences());
    await languageService.setLocale(initialLang);
    addTearDown(languageService.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<LanguageService>.value(
        value: languageService,
        child: Builder(
          builder: (context) {
            return MaterialApp(
              theme: AppTheme.lightTheme,
              locale: context.watch<LanguageService>().currentLocale,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: LanguageService.supportedLocales,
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
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    return formKey;
  }

  group('Login views overflow, version, & language selector tests', () {
    const failureState = LoginFailure(
      NetworkFailure(400, 'Username or password is incorrect.'),
    );

    testWidgets(
      'LoginExpandedView renders without overflow on short viewport (1024x520 & 844x390) with failure banner, app version, and language selector',
      (tester) async {
        for (final size in const [Size(1024, 520), Size(844, 390)]) {
          final formKey = await pumpLoginView(
            tester,
            size: size,
            viewBuilder: (form) =>
                LoginExpandedView(form: form, appVersion: '1.0.0-dev'),
            state: failureState,
          );

          expect(
            find.text('[400] Username or password is incorrect.'),
            findsOneWidget,
          );
          expect(find.text('Versi 1.0.0-dev'), findsOneWidget);
          expect(find.byType(AuthLanguageSelector), findsOneWidget);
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
      'LoginCompactView renders without overflow on short phone viewport (390x520) and switches language live via AuthLanguageSelector',
      (tester) async {
        final formKey = await pumpLoginView(
          tester,
          size: const Size(390, 520),
          viewBuilder: (form) =>
              LoginCompactView(form: form, appVersion: '1.0.0-dev'),
          state: failureState,
        );

        expect(
          find.text('[400] Username or password is incorrect.'),
          findsOneWidget,
        );
        expect(find.text('Versi 1.0.0-dev'), findsOneWidget);
        expect(find.byType(AuthLanguageSelector), findsOneWidget);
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

        // Open language selector and switch to English.
        await tester.tap(find.byType(AuthLanguageSelector));
        await tester.pumpAndSettle();
        await tester.tap(find.text('English'));
        await tester.pumpAndSettle();

        expect(find.text('Version 1.0.0-dev'), findsOneWidget);
        expect(find.text('EN'), findsOneWidget);
      },
    );
  });
}
