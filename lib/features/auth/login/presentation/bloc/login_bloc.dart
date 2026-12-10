import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:pos/core/database/app_database_manager.dart';
import 'package:pos/core/di/injection_container.dart';
import 'package:pos/core/local_storage/session_manager.dart';
import 'package:pos/features/auth/login/data/repositories/login_repository.dart';
import 'package:pos/features/auth/login/presentation/bloc/login_event.dart';
import 'package:pos/features/auth/login/presentation/bloc/login_state.dart';

@injectable
class LoginBloc extends Bloc<LoginEvent, LoginState> {
  final LoginRepository _loginRepository;
  final SessionManager _sessionManager;

  LoginBloc(this._loginRepository, this._sessionManager)
    : super(const LoginInitial()) {
    on<LoginSubmitted>(_onLoginSubmitted);
    on<LoginReset>((_, emit) => emit(const LoginInitial()));

    locator<AppDatabaseManager>().masterDb;
  }

  Future<void> _onLoginSubmitted(
    LoginSubmitted event,
    Emitter<LoginState> emit,
  ) async {
    emit(const LoginLoading());

    final loginResult = await _loginRepository.loginWithPassword(
      username: event.username,
      password: event.password,
    );

    await loginResult.fold((failure) async => emit(LoginFailure(failure)), (
      result,
    ) async {
      await _sessionManager.setupUserLogin(
        userAccessToken: result.accessToken,
        userRefreshToken: result.refreshToken,
      );

      emit(LoginSuccess());
    });
  }
}
