part of 'login_pos_user_bloc.dart';

enum LoginPosUserStatus { initial, loading, success, error }

class LoginPosUserState extends Equatable {
  static const int pinLength = 4;

  final String pin;
  final LoginPosUserStatus status;
  final Failure? error;

  const LoginPosUserState({
    this.pin = '',
    this.status = LoginPosUserStatus.initial,
    this.error,
  });

  int get enteredDigits => pin.length;
  bool get isLoading => status == LoginPosUserStatus.loading;

  LoginPosUserState copyWith({
    String? pin,
    LoginPosUserStatus? status,
    Failure? error,
    bool clearError = false,
  }) {
    return LoginPosUserState(
      pin: pin ?? this.pin,
      status: status ?? this.status,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [pin, status, error];
}
