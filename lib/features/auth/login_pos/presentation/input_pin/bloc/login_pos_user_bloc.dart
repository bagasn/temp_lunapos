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

  LoginPosUserBloc(this._repository) : super(const LoginPosUserInitial()) {
    on<VerifyPinEvent>(_onVerifyPin);
  }

  Future<void> _onVerifyPin(
    VerifyPinEvent event,
    Emitter<LoginPosUserState> emit,
  ) async {
    emit(const LoginPosUserLoading());

    final result = await _repository.verifyPin(
      userId: event.userId,
      pin: event.pin,
    );

    result.fold(
      (failure) => emit(LoginPosUserError(failure)),
      (_) => emit(const LoginPosUserSuccess()),
    );
  }
}
