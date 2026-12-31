import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:pos/core/sync/domain/entities/sync_status.dart';
import 'package:pos/core/sync/services/auto_sync_service.dart';
import 'package:pos/core/sync/services/sync_service.dart';
import 'package:pos/features/auth/select_outlet/data/repositories/auth_outlet_repository.dart';
import 'package:pos/features/auth/select_outlet/domain/entities/auth_outlet_entity.dart';
import 'package:pos/features/auth/select_outlet/presentation/bloc/auth_outlet_event.dart';
import 'package:pos/features/auth/select_outlet/presentation/bloc/auth_outlet_state.dart';
import 'package:pos/shared/utilities/log_util.dart';

@injectable
class AuthOutletBloc extends Bloc<AuthOutletEvent, AuthOutletState> {
  final AuthOutletRepository _repository;
  final SyncService _syncService;
  final AutoSyncService _autoSyncService;

  List<AuthOutletEntity> _allOutlets = const [];
  String _searchKeyword = '';
  bool _hasFetchedFromRemote = false;

  AuthOutletBloc(
    this._repository,
    this._syncService,
    this._autoSyncService,
  ) : super(const AuthOutletInitial()) {
    on<AuthOutletFetchStarted>(_onFetch);
    on<AuthOutletsLoaded>(_onOutletsLoaded);
    on<AuthOutletSearchChanged>(_onSearchChanged);
    on<AuthOutletSelected>(_onOutletSelected);
    on<AuthOutletLogoutRequested>(_onLogoutRequested);

    add(const AuthOutletsLoaded());
  }

  Future<void> _onFetch(
    AuthOutletFetchStarted event,
    Emitter<AuthOutletState> emit,
  ) async {
    emit(const AuthOutletFetching());
    _hasFetchedFromRemote = true;

    final result = await _repository.fetchAndCacheOutlets();
    result.fold(
      (failure) => emit(AuthOutletFailure(failure)),
      (_) => add(const AuthOutletsLoaded(allowRemoteFetch: false)),
    );
  }

  Future<void> _onOutletsLoaded(
    AuthOutletsLoaded event,
    Emitter<AuthOutletState> emit,
  ) async {
    emit(const AuthOutletFetching());

    if (event.allowRemoteFetch && !_hasFetchedFromRemote) {
      final hasLocalResult = await _repository.hasLocalOutlets();
      final isDbEmpty = hasLocalResult.fold((_) => false, (exists) => !exists);
      if (isDbEmpty) {
        add(const AuthOutletFetchStarted());
        return;
      }
    }

    final result = await _repository.getLocalOutlets();
    result.fold((failure) => emit(AuthOutletFailure(failure)), (outlets) {
      _allOutlets = outlets;
      emit(AuthOutletDataState(outlets: _filterOutlets(_searchKeyword)));
    });
  }

  void _onSearchChanged(
    AuthOutletSearchChanged event,
    Emitter<AuthOutletState> emit,
  ) {
    _searchKeyword = event.keyword.trim().toLowerCase();
    emit(AuthOutletDataState(outlets: _filterOutlets(_searchKeyword)));
  }

  List<AuthOutletEntity> _filterOutlets(String keyword) {
    if (keyword.isEmpty) {
      return List<AuthOutletEntity>.unmodifiable(_allOutlets);
    }

    return _allOutlets.where((outlet) {
      return outlet.outletName.toLowerCase().contains(keyword) ||
          outlet.companyName.toLowerCase().contains(keyword);
    }).toList();
  }

  Future<void> _onOutletSelected(
    AuthOutletSelected event,
    Emitter<AuthOutletState> emit,
  ) async {
    emit(const AuthOutletTokenFetching());

    final selectResult = await _repository.selectOutlet(event.outlet);
    await selectResult.fold(
      (failure) async => emit(AuthOutletTokenFailure(failure)),
      (_) async {
        final syncResult = await _syncService.executePull(
          force: true,
          source: SyncTriggerSource.selectOutlet,
        );

        syncResult.fold(
          (failure) {
            LogUtil.w('Initial pull sync failed: ${failure.errorMessage}');
            emit(AuthOutletTokenFailure(failure));
          },
          (result) {
            LogUtil.d('Initial pull sync completed: $result');
            _autoSyncService.start();
            emit(const AuthOutletTokenSuccess());
          },
        );
      },
    );
  }

  Future<void> _onLogoutRequested(
    AuthOutletLogoutRequested event,
    Emitter<AuthOutletState> emit,
  ) async {
    emit(const AuthOutletTokenFetching());
    _autoSyncService.stop();
    final result = await _repository.logout();
    result.fold(
      (failure) => emit(AuthOutletTokenFailure(failure)),
      (_) => emit(const AuthOutletLoggedOut()),
    );
  }
}
