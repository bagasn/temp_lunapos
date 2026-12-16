import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:pos/features/auth/login_pos/data/repositories/login_pos_repository.dart';
import 'package:pos/features/auth/login_pos/domain/entities/active_outlet_info_entity.dart';
import 'package:pos/features/auth/login_pos/domain/entities/pos_user_entity.dart';
import 'package:pos/shared/domain/entities/failure.dart';

part 'select_pos_user_event.dart';
part 'select_pos_user_state.dart';

@injectable
class SelectPosUserBloc extends Bloc<SelectPosUserEvent, SelectPosUserState> {
  final LoginPosRepository _repository;

  ActiveOutletInfoEntity _outletInfo = const ActiveOutletInfoEntity(
    outletName: '',
    companyName: '',
  );
  List<PosUserEntity> _allUsers = const [];
  String _searchKeyword = '';

  SelectPosUserBloc(this._repository) : super(const SelectPosUserInitial()) {
    on<FetchPosUsers>(_onFetch);
    on<SearchPosUsers>(_onSearch);
    on<ChangeOutletRequested>(_onChangeOutletRequested);
  }

  Future<void> _onFetch(
    FetchPosUsers event,
    Emitter<SelectPosUserState> emit,
  ) async {
    emit(const SelectPosUserLoading());

    final outletResult = await _repository.getActiveOutletInfo();
    outletResult.fold((_) {}, (info) => _outletInfo = info);

    final usersResult = await _repository.getPosUsers();
    usersResult.fold((failure) => emit(SelectPosUserError(failure)), (users) {
      _allUsers = users;
      emit(
        SelectPosUserLoaded(
          outletInfo: _outletInfo,
          allUsers: _allUsers,
          filteredUsers: _filterUsers(_searchKeyword),
        ),
      );
    });
  }

  void _onSearch(SearchPosUsers event, Emitter<SelectPosUserState> emit) {
    _searchKeyword = event.keyword.trim().toLowerCase();
    emit(
      SelectPosUserLoaded(
        outletInfo: _outletInfo,
        allUsers: _allUsers,
        filteredUsers: _filterUsers(_searchKeyword),
      ),
    );
  }

  List<PosUserEntity> _filterUsers(String keyword) {
    if (keyword.isEmpty) {
      return List<PosUserEntity>.unmodifiable(_allUsers);
    }

    return _allUsers.where((user) {
      return user.displayName.toLowerCase().contains(keyword);
    }).toList();
  }

  Future<void> _onChangeOutletRequested(
    ChangeOutletRequested event,
    Emitter<SelectPosUserState> emit,
  ) async {
    emit(const SelectPosUserChangingOutlet());

    final result = await _repository.changeOutlet();
    result.fold(
      (failure) => emit(SelectPosUserActionFailure(failure)),
      (_) => emit(const SelectPosUserChangeOutletSuccess()),
    );
  }
}
