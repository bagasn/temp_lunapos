import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:pos/features/auth/forgot_password/data/repositories/forgot_password_repository.dart';
import 'package:pos/features/auth/forgot_password/presentation/bloc/forgot_password_event.dart';
import 'package:pos/features/auth/forgot_password/presentation/bloc/forgot_password_state.dart';

@injectable
class ForgotPasswordBloc
    extends Bloc<ForgotPasswordEvent, ForgotPasswordState> {
  final ForgotPasswordRepository _forgotPasswordRepository;

  ForgotPasswordBloc(this._forgotPasswordRepository)
    : super(const ForgotPasswordInitial()) {
    on<ForgotPasswordSubmitted>(_onSubmitted);
    on<ForgotPasswordReset>((_, emit) => emit(const ForgotPasswordInitial()));
  }

  Future<void> _onSubmitted(
    ForgotPasswordSubmitted event,
    Emitter<ForgotPasswordState> emit,
  ) async {
    emit(const ForgotPasswordLoading());

    final result = await _forgotPasswordRepository.requestForgotPassword(
      email: event.email,
    );

    result.fold(
      (failure) => emit(ForgotPasswordFailure(failure)),
      (_) => emit(const ForgotPasswordSuccess()),
    );
  }
}
