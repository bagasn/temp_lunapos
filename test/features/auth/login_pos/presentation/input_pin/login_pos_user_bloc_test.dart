import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/features/auth/login_pos/data/repositories/login_pos_repository.dart';
import 'package:pos/features/auth/login_pos/domain/entities/active_outlet_info_entity.dart';
import 'package:pos/features/auth/login_pos/domain/entities/login_pos_error_code.dart';
import 'package:pos/features/auth/login_pos/domain/entities/pos_user_entity.dart';
import 'package:pos/features/auth/login_pos/presentation/input_pin/bloc/login_pos_user_bloc.dart';
import 'package:pos/shared/domain/entities/failure.dart';
import 'package:pos/shared/widgets/widgets/pin_keyboard_widget.dart';

class _FakeLoginPosRepository implements LoginPosRepository {
  Future<Either<Failure, Unit>> Function(String userId, String pin)?
  onVerifyPin;
  int verifyCallCount = 0;

  @override
  Future<Either<Failure, Unit>> verifyPin({
    required String userId,
    required String pin,
  }) async {
    verifyCallCount++;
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
  group('LoginPosUserBloc', () {
    late _FakeLoginPosRepository repository;
    late LoginPosUserBloc bloc;

    setUp(() {
      repository = _FakeLoginPosRepository();
      bloc = LoginPosUserBloc(repository);
    });

    tearDown(() async {
      await bloc.close();
    });

    test('accumulates digits and deletes last digit on negative key value', () async {
      final emitted = <LoginPosUserState>[];
      final sub = bloc.stream.listen(emitted.add);
      addTearDown(sub.cancel);

      // Delete while empty should not emit.
      bloc.add(
        const PinKeyPressedEvent(
          userId: 'u1',
          keyValue: PinKeyboardWidget.deleteKeyValue,
        ),
      );
      bloc.add(const PinKeyPressedEvent(userId: 'u1', keyValue: 1));
      bloc.add(const PinKeyPressedEvent(userId: 'u1', keyValue: 2));
      bloc.add(
        const PinKeyPressedEvent(
          userId: 'u1',
          keyValue: PinKeyboardWidget.deleteKeyValue,
        ),
      );
      bloc.add(const PinKeyPressedEvent(userId: 'u1', keyValue: 5));

      await Future<void>.delayed(Duration.zero);

      expect(emitted, const [
        LoginPosUserState(pin: '1', status: LoginPosUserStatus.initial),
        LoginPosUserState(pin: '12', status: LoginPosUserStatus.initial),
        LoginPosUserState(pin: '1', status: LoginPosUserStatus.initial),
        LoginPosUserState(pin: '15', status: LoginPosUserStatus.initial),
      ]);
      expect(repository.verifyCallCount, 0);
    });

    test('auto-verifies on 4th digit and emits loading then success', () async {
      String? submittedUserId;
      String? submittedPin;
      repository.onVerifyPin = (userId, pin) async {
        submittedUserId = userId;
        submittedPin = pin;
        return const Right(unit);
      };

      final emitted = <LoginPosUserState>[];
      final sub = bloc.stream.listen(emitted.add);
      addTearDown(sub.cancel);

      for (final digit in const [1, 2, 3, 4]) {
        bloc.add(PinKeyPressedEvent(userId: 'user-42', keyValue: digit));
      }

      await Future<void>.delayed(Duration.zero);

      expect(submittedUserId, 'user-42');
      expect(submittedPin, '1234');
      expect(emitted.last.status, LoginPosUserStatus.success);
      expect(
        emitted.map((s) => (s.pin, s.status)).toList(),
        const [
          ('1', LoginPosUserStatus.initial),
          ('12', LoginPosUserStatus.initial),
          ('123', LoginPosUserStatus.initial),
          ('1234', LoginPosUserStatus.loading),
          ('1234', LoginPosUserStatus.success),
        ],
      );
    });

    test('resets PIN and emits error when verification fails', () async {
      const failure = AuthFailure(LoginPosErrorCode.invalidPin);
      repository.onVerifyPin = (_, _) async => const Left(failure);

      final emitted = <LoginPosUserState>[];
      final sub = bloc.stream.listen(emitted.add);
      addTearDown(sub.cancel);

      for (final digit in const [9, 9, 9, 9]) {
        bloc.add(PinKeyPressedEvent(userId: 'user-1', keyValue: digit));
      }

      await Future<void>.delayed(Duration.zero);

      expect(
        emitted.last,
        const LoginPosUserState(
          pin: '',
          status: LoginPosUserStatus.error,
          error: failure,
        ),
      );
    });

    test('ignores additional key presses while verifying', () async {
      final completer = Completer<Either<Failure, Unit>>();
      repository.onVerifyPin = (_, _) => completer.future;

      for (final digit in const [1, 2, 3, 4]) {
        bloc.add(PinKeyPressedEvent(userId: 'user-1', keyValue: digit));
      }
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.isLoading, isTrue);

      bloc.add(
        const PinKeyPressedEvent(
          userId: 'user-1',
          keyValue: PinKeyboardWidget.deleteKeyValue,
        ),
      );
      bloc.add(const ResetPinEvent());
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.isLoading, isTrue);
      expect(bloc.state.pin, '1234');

      completer.complete(const Right(unit));
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.status, LoginPosUserStatus.success);
      expect(repository.verifyCallCount, 1);
    });
  });
}
