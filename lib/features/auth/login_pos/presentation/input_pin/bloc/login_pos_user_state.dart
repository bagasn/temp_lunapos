part of 'login_pos_user_bloc.dart';

sealed class LoginPosUserState extends Equatable {
  const LoginPosUserState();

  @override
  List<Object?> get props => [];
}

final class LoginPosUserInitial extends LoginPosUserState {
  const LoginPosUserInitial();
}

final class LoginPosUserLoading extends LoginPosUserState {
  const LoginPosUserLoading();
}

final class LoginPosUserSuccess extends LoginPosUserState {
  const LoginPosUserSuccess();
}

final class LoginPosUserError extends LoginPosUserState {
  final Failure error;

  const LoginPosUserError(this.error);

  @override
  List<Object?> get props => [error];
}
