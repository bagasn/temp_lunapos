import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:pos/features/auth/login_pos/data/repositories/login_pos_repository.dart';
import 'package:pos/shared/domain/entities/failure.dart';

part 'login_pos_user_event.dart';
part 'login_pos_user_state.dart';

@injectable
class LoginPosUserBloc extends Bloc<LoginPosUserEvent, LoginPosUserState> {
  final LoginPosRepository _repository;

  LoginPosUserBloc(this._repository) : super(const LoginPosUserState()) {
    on<PinKeyPressedEvent>(_onPinKeyPressed);
    on<ResetPinEvent>(_onResetPin);
  }

  Future<void> _onPinKeyPressed(
    PinKeyPressedEvent event,
    Emitter<LoginPosUserState> emit,
  ) async {
    if (state.isLoading) return;

    if (event.keyValue < 0) {
      if (state.pin.isEmpty) return;
      emit(
        state.copyWith(
          pin: state.pin.substring(0, state.pin.length - 1),
          status: LoginPosUserStatus.initial,
          clearError: true,
        ),
      );
      return;
    }

    if (event.keyValue > 9 || state.pin.length >= LoginPosUserState.pinLength) {
      return;
    }

    final newPin = '${state.pin}${event.keyValue}';

    if (newPin.length < LoginPosUserState.pinLength) {
      emit(
        state.copyWith(
          pin: newPin,
          status: LoginPosUserStatus.initial,
          clearError: true,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        pin: newPin,
        status: LoginPosUserStatus.loading,
        clearError: true,
      ),
    );

    final result = await _repository.verifyPin(
      userId: event.userId,
      pin: newPin,
    );

    result.fold(
      (failure) => emit(
        state.copyWith(
          pin: '',
          status: LoginPosUserStatus.error,
          error: failure,
        ),
      ),
      (_) => emit(
        state.copyWith(status: LoginPosUserStatus.success, clearError: true),
      ),
    );
  }

  void _onResetPin(ResetPinEvent event, Emitter<LoginPosUserState> emit) {
    if (state.isLoading) return;
    emit(const LoginPosUserState());
  }
}
