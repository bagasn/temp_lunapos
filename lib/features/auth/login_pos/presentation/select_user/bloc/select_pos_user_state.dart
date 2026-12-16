part of 'select_pos_user_bloc.dart';

sealed class SelectPosUserState extends Equatable {
  const SelectPosUserState();

  @override
  List<Object?> get props => [];
}

final class SelectPosUserInitial extends SelectPosUserState {
  const SelectPosUserInitial();
}

final class SelectPosUserLoading extends SelectPosUserState {
  const SelectPosUserLoading();
}

final class SelectPosUserLoaded extends SelectPosUserState {
  final ActiveOutletInfoEntity outletInfo;
  final List<PosUserEntity> allUsers;
  final List<PosUserEntity> filteredUsers;

  const SelectPosUserLoaded({
    required this.outletInfo,
    required this.allUsers,
    required this.filteredUsers,
  });

  @override
  List<Object?> get props => [outletInfo, allUsers, filteredUsers];
}

final class SelectPosUserError extends SelectPosUserState {
  final Failure error;

  const SelectPosUserError(this.error);

  @override
  List<Object?> get props => [error];
}

final class SelectPosUserChangingOutlet extends SelectPosUserState {
  const SelectPosUserChangingOutlet();
}

final class SelectPosUserChangeOutletSuccess extends SelectPosUserState {
  const SelectPosUserChangeOutletSuccess();
}

final class SelectPosUserActionFailure extends SelectPosUserState {
  final Failure error;

  const SelectPosUserActionFailure(this.error);

  @override
  List<Object?> get props => [error];
}
