part of 'login_pos_user_bloc.dart';

sealed class LoginPosUserEvent extends Equatable {
  const LoginPosUserEvent();

  @override
  List<Object> get props => [];
}

final class PinKeyPressedEvent extends LoginPosUserEvent {
  final String userId;
  final int keyValue;

  const PinKeyPressedEvent({required this.userId, required this.keyValue});

  @override
  List<Object> get props => [userId, keyValue];
}

final class ResetPinEvent extends LoginPosUserEvent {
  const ResetPinEvent();
}
