import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:pos/core/database/app_database_manager.dart';
import 'package:pos/core/di/injection_container.dart';
import 'package:pos/core/local_storage/outlet_preferences.dart';
import 'package:pos/core/local_storage/user_preferences.dart';
import 'package:pos/core/network/api_endpoints.dart';
import 'package:pos/core/sync/domain/entities/sync_event.dart';
import 'package:pos/core/sync/services/auto_sync_service.dart';
import 'package:pos/core/sync/services/sync_service.dart';
import 'package:pos/shared/domain/entities/failure.dart';

part 'setting_system_event.dart';
part 'setting_system_state.dart';

@injectable
class SettingSystemBloc extends Bloc<SettingSystemEvent, SettingSystemState> {
  final ActiveOutletPreferences _outletPreferences;
  final ActiveUserPreferences _userPreferences;
  final AppDatabaseManager _dbManager;
  final SyncService _syncService;
  final AutoSyncService _autoSyncService;

  StreamSubscription<SyncEvent>? _syncEventSubscription;

  SettingSystemBloc(
    this._outletPreferences,
    this._userPreferences,
    this._dbManager,
    this._syncService,
    this._autoSyncService,
  ) : super(const SettingSystemState()) {
    on<SettingSystemLoaded>(_onLoaded);
    on<SettingSystemManualSyncRequested>(_onManualSyncRequested);
    on<SettingSystemSyncTimestampUpdated>(_onSyncTimestampUpdated);
    on<SettingSystemChangeOutletConfirmed>(_onChangeOutletConfirmed);

    _syncEventSubscription = _syncService.events.listen((event) {
      if (event is SyncCompletedEvent && !isClosed) {
        add(SettingSystemSyncTimestampUpdated(event.result.serverTime));
      }
    });
  }

  Future<void> _onLoaded(
    SettingSystemLoaded event,
    Emitter<SettingSystemState> emit,
  ) async {
    final outletName = await _outletPreferences.outletName();
    final lastSyncTime = await _syncService.getLastSyncTime();
    final baseVersion = ApiEndpoints.appVersion;
    final version = Env.isDev ? '$baseVersion-dev' : baseVersion;

    emit(
      state.copyWith(
        outletName: (outletName != null && outletName.isNotEmpty)
            ? outletName
            : '-',
        appVersion: version,
        lastSyncTime: lastSyncTime,
      ),
    );
  }

  Future<void> _onManualSyncRequested(
    SettingSystemManualSyncRequested event,
    Emitter<SettingSystemState> emit,
  ) async {
    if (state.isSyncing) return;

    emit(
      state.copyWith(
        isSyncing: true,
        syncFeedbackType: SettingSystemSyncFeedbackType.none,
        syncFailure: null,
      ),
    );

    final result = await _syncService.executeSync(force: true);
    await result.fold(
      (failure) async {
        emit(
          state.copyWith(
            isSyncing: false,
            syncFeedbackType: SettingSystemSyncFeedbackType.failure,
            syncFailure: failure,
            syncFeedbackToken: state.syncFeedbackToken + 1,
          ),
        );
      },
      (syncResult) async {
        final latestSyncTime =
            syncResult.serverTime ?? await _syncService.getLastSyncTime();
        emit(
          state.copyWith(
            isSyncing: false,
            lastSyncTime: latestSyncTime,
            syncFeedbackType: SettingSystemSyncFeedbackType.success,
            syncFailure: null,
            syncFeedbackToken: state.syncFeedbackToken + 1,
          ),
        );
      },
    );
  }

  void _onSyncTimestampUpdated(
    SettingSystemSyncTimestampUpdated event,
    Emitter<SettingSystemState> emit,
  ) {
    if (event.lastSyncTime != null) {
      emit(state.copyWith(lastSyncTime: event.lastSyncTime));
    }
  }

  Future<void> _onChangeOutletConfirmed(
    SettingSystemChangeOutletConfirmed event,
    Emitter<SettingSystemState> emit,
  ) async {
    _autoSyncService.stop();
    await _outletPreferences.clear();
    await _userPreferences.clear();
    await _dbManager.closeMainDatabase();
    emit(state.copyWith(isRedirectToSelectOutlet: true));
  }

  @override
  Future<void> close() async {
    await _syncEventSubscription?.cancel();
    return super.close();
  }
}
