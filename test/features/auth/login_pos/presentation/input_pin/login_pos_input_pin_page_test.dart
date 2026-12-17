import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loader_overlay/loader_overlay.dart';
import 'package:pos/core/theme/app_theme.dart';
import 'package:pos/features/auth/login_pos/data/repositories/login_pos_repository.dart';
import 'package:pos/features/auth/login_pos/domain/entities/active_outlet_info_entity.dart';
import 'package:pos/features/auth/login_pos/domain/entities/login_pos_error_code.dart';
import 'package:pos/features/auth/login_pos/domain/entities/pos_user_entity.dart';
import 'package:pos/features/auth/login_pos/presentation/input_pin/bloc/login_pos_user_bloc.dart';
import 'package:pos/features/auth/login_pos/presentation/input_pin/login_pos_input_pin_page.dart';
import 'package:pos/features/auth/login_pos/presentation/input_pin/views/input_pin_compact_view.dart';
import 'package:pos/features/auth/login_pos/presentation/input_pin/views/input_pin_expanded_view.dart';
import 'package:pos/l10n/app_localizations.dart';
import 'package:pos/shared/domain/entities/failure.dart';
import 'package:pos/shared/widgets/widgets/app_loading_widget.dart';

class _FakeLoginPosRepository implements LoginPosRepository {
  Future<Either<Failure, Unit>> Function(String userId, String pin)?
  onVerifyPin;

  @override
  Future<Either<Failure, Unit>> verifyPin({
    required String userId,
    required String pin,
  }) async {
    if (onVerifyPin != null) {
      return onVerifyPin!(userId, pin);
    }
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> changeOutlet() async => const Right(unit);

  @override
  Future<Either<Failure, ActiveOutletInfoEntity>> getActiveOutletInfo() async =>
      const Right(ActiveOutletInfoEntity(outletName: '', companyName: ''));

  @override
  Future<Either<Failure, List<PosUserEntity>>> getPosUsers() async =>
      const Right([]);
}

void main() {
  Future<LoginPosUserBloc> pumpInputPinView(
    WidgetTester tester, {
    required Size size,
    Locale locale = const Locale('id'),
    String fullName = 'Budi Santoso',
    _FakeLoginPosRepository? repository,
    VoidCallback? onSuccess,
    VoidCallback? onChangeUser,
    void Function(BuildContext context, String message)? onError,
  }) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = size;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = repository ?? _FakeLoginPosRepository();
    final bloc = LoginPosUserBloc(repo);
    addTearDown(bloc.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) {
          return GlobalLoaderOverlay(
            overlayColor: Colors.black.withValues(alpha: 0.45),
            overlayWidgetBuilder: (progress) =>
                AppLoadingWidget(progress: progress),
            child: child ?? const SizedBox.shrink(),
          );
        },
        home: BlocProvider<LoginPosUserBloc>.value(
          value: bloc,
          child: LoginPosInputPinView(
            userId: 'user-1',
            fullName: fullName,
            onSuccess: onSuccess,
            onChangeUser: onChangeUser,
            onError: onError,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return bloc;
  }

  group('LoginPosInputPinView responsive layout & GEMINI.md rules', () {
    testWidgets(
      'uses InputPinCompactView (Column) without overflow on portrait and narrow viewports',
      (tester) async {
        for (final size in const [
          Size(360, 640),
          Size(390, 844),
          Size(768, 1024),
          Size(780, 390),
        ]) {
          await pumpInputPinView(tester, size: size);

          expect(find.byType(InputPinCompactView), findsOneWidget);
          expect(find.byType(InputPinExpandedView), findsNothing);
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'uses InputPinExpandedView (Row) without overflow on wide landscape and desktop viewports',
      (tester) async {
        for (final size in const [
          Size(844, 390),
          Size(1024, 768),
          Size(1440, 900),
        ]) {
          await pumpInputPinView(tester, size: size);

          expect(find.byType(InputPinExpandedView), findsOneWidget);
          expect(find.byType(InputPinCompactView), findsNothing);
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'localizes change user button and fallback user name in ID and EN',
      (tester) async {
        await pumpInputPinView(
          tester,
          size: const Size(390, 844),
          locale: const Locale('id'),
          fullName: '',
        );

        expect(find.text('Ganti User'), findsOneWidget);
        expect(find.text('POS User'), findsOneWidget);

        await pumpInputPinView(
          tester,
          size: const Size(390, 844),
          locale: const Locale('en'),
          fullName: '',
        );

        expect(find.text('Change User'), findsOneWidget);
        expect(find.text('POS User'), findsOneWidget);
      },
    );

    testWidgets(
      'shows GlobalLoaderOverlay during PIN verification, hides on error, and localizes error',
      (tester) async {
        final completer = Completer<Either<Failure, Unit>>();
        final repo = _FakeLoginPosRepository()
          ..onVerifyPin = (_, _) => completer.future;

        String? receivedError;
        await pumpInputPinView(
          tester,
          size: const Size(390, 844),
          locale: const Locale('id'),
          repository: repo,
          onError: (_, message) => receivedError = message,
        );

        // Tap 1, 2, delete (backspace icon), 2, 3, 4
        await tester.tap(find.text('1'));
        await tester.pump();
        await tester.tap(find.text('2'));
        await tester.pump();
        expect(find.byIcon(Icons.circle), findsNWidgets(2));

        await tester.tap(find.byIcon(Icons.backspace_outlined));
        await tester.pump();
        expect(find.byIcon(Icons.circle), findsOneWidget);

        await tester.tap(find.text('2'));
        await tester.pump();
        await tester.tap(find.text('3'));
        await tester.pump();
        await tester.tap(find.text('4'));
        await tester.pump();

        // Loading overlay should be visible and Change User button disabled.
        expect(find.byType(AppLoadingWidget), findsOneWidget);
        final changeUserButton = tester.widget<FilledButton>(
          find.byType(FilledButton),
        );
        expect(changeUserButton.onPressed, isNull);

        completer.complete(
          const Left(AuthFailure(LoginPosErrorCode.invalidPin)),
        );
        await tester.pumpAndSettle();

        // Overlay hidden, PIN reset, localized error received.
        expect(find.byType(AppLoadingWidget), findsNothing);
        expect(find.byIcon(Icons.circle), findsNothing);
        expect(receivedError, 'PIN salah. Coba lagi.');
      },
    );

    testWidgets('hides GlobalLoaderOverlay before navigating on success', (
      tester,
    ) async {
      final completer = Completer<Either<Failure, Unit>>();
      final repo = _FakeLoginPosRepository()
        ..onVerifyPin = (_, _) => completer.future;

      var didSucceed = false;
      var overlayVisibleOnSuccess = true;
      late BuildContext capturedContext;

      await pumpInputPinView(
        tester,
        size: const Size(1024, 768),
        repository: repo,
        onSuccess: () {
          didSucceed = true;
          overlayVisibleOnSuccess = capturedContext.loaderOverlay.visible;
        },
      );
      capturedContext = tester.element(find.byType(LoginPosInputPinView));

      for (final digit in const ['1', '2', '3', '4']) {
        await tester.tap(find.text(digit));
        await tester.pump();
      }
      expect(find.byType(AppLoadingWidget), findsOneWidget);

      completer.complete(const Right(unit));
      await tester.pumpAndSettle();

      expect(didSucceed, isTrue);
      expect(overlayVisibleOnSuccess, isFalse);
      expect(find.byType(AppLoadingWidget), findsNothing);
    });
  });
}
