import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:pos/core/database/app_database_manager.dart';
import 'package:pos/core/database/main_database.dart';
import 'package:pos/core/local_storage/session_manager.dart';
import 'package:pos/core/sync/data/datasources/sync_api_service.dart';
import 'package:pos/core/sync/data/handlers/sync_pull_handler.dart';
import 'package:pos/core/sync/data/handlers/sync_push_handler.dart';
import 'package:pos/core/sync/domain/entities/sync_event.dart';
import 'package:pos/core/sync/domain/entities/sync_result.dart';
import 'package:pos/core/sync/domain/entities/sync_status.dart';
import 'package:pos/core/sync/services/network_checker_base.dart';
import 'package:pos/shared/domain/entities/failure.dart';
import 'package:pos/shared/utilities/log_util.dart';

/// Single-instance orchestrator for all Sync operations (Server Mode only).
///
/// Responsibilities:
/// - Holds the global concurrency lock ([isSyncing]) to prevent collisions
///   between manual sync and scheduled auto-sync.
/// - Runs pre-sync guards in order: Concurrency Lock -> Active Outlet & DB ->
///   Internet Connectivity -> Outlet Suspended Check.
/// - Coordinates [SyncPullHandler] and [SyncPushHandler] sequentially
///   (Pull first, then Push).
/// - Broadcasts lifecycle events via [events] and [statusStream] (replacing
///   legacy NestJS Socket.IO broadcasts).
@singleton
class SyncService {
  final SyncApiService _apiService;
  final SyncPullHandler _pullHandler;
  final SyncPushHandler _pushHandler;
  final NetworkCheckerBase _networkChecker;
  final SessionManager _sessionManager;
  final AppDatabaseManager _databaseManager;

  final StreamController<SyncEvent> _eventController =
      StreamController<SyncEvent>.broadcast();
  final StreamController<SyncStatus> _statusController =
      StreamController<SyncStatus>.broadcast();

  bool _isSyncing = false;
  SyncStatus _currentStatus = const SyncStatus();

  SyncService(
    this._apiService,
    this._pullHandler,
    this._pushHandler,
    this._networkChecker,
    this._sessionManager,
    this._databaseManager,
  );

  bool get isSyncing => _isSyncing;

  SyncStatus get currentStatus => _currentStatus;

  Stream<SyncEvent> get events => _eventController.stream;

  Stream<SyncStatus> get statusStream => _statusController.stream;

  /// Manual full or incremental sync (Pull + Push).
  ///
  /// Defaults to `force: true` (3 endpoints: `/v2`, `/product`, `/promo`).
  Future<Either<Failure, SyncResult>> executeSync({
    bool force = true,
    SyncTriggerSource source = SyncTriggerSource.manual,
  }) {
    return _runSync(
      pull: true,
      push: true,
      force: force,
      source: source,
    );
  }

  /// Pull-only sync (`force == false`: 1 endpoint `/pos/initial-data`;
  /// `force == true`: 3 endpoints `/v2`, `/product`, `/promo`).
  Future<Either<Failure, SyncResult>> executePull({
    bool force = false,
    SyncTriggerSource source = SyncTriggerSource.manual,
  }) {
    return _runSync(
      pull: true,
      push: false,
      force: force,
      source: source,
    );
  }

  /// Push-only batch sync (Customers -> Orders/Logs -> ShiftSessions -> QRIS).
  Future<Either<Failure, SyncResult>> executePush({
    SyncTriggerSource source = SyncTriggerSource.manual,
  }) {
    return _runSync(
      pull: false,
      push: true,
      force: false,
      source: source,
    );
  }

  /// Invoked by [AutoSyncService]. Skips safely without error if another sync
  /// is already running.
  Future<Either<Failure, SyncResult>> executeScheduledSync() {
    return _runSync(
      pull: true,
      push: true,
      force: false,
      source: SyncTriggerSource.auto,
    );
  }

  /// Pushes a single order (e.g. from Order Detail manual sync).
  Future<Either<Failure, int>> syncSingleOrder(
    String orderId, {
    bool force = true,
  }) async {
    final hasInternet = await _networkChecker.hasInternetConnection();
    if (!hasInternet) {
      return Left(SyncFailure.noInternet());
    }

    final db = await _databaseManager.mainDb;
    if (db == null) {
      return Left(SyncFailure.databaseNotReady());
    }

    try {
      final summary = await _pushHandler.pushSingleOrder(
        db,
        orderId,
        force: force,
      );
      return Right(summary.pushedOrders + summary.pushedOrderLogs);
    } catch (error, stackTrace) {
      return Left(NetworkFailure.error(error, stackTrace: stackTrace));
    }
  }

  /// Validates synced orders for [date] against cloud and marks missing ones
  /// as `isSync = false` so the next push resends them.
  Future<Either<Failure, List<String>>> validateSyncOrders(
    DateTime date,
  ) async {
    final hasInternet = await _networkChecker.hasInternetConnection();
    if (!hasInternet) {
      return Left(SyncFailure.noInternet());
    }

    final db = await _databaseManager.mainDb;
    if (db == null) {
      return Left(SyncFailure.databaseNotReady());
    }

    try {
      final unexistIds = await _pushHandler.validateSyncOrders(db, date);
      return Right(unexistIds);
    } catch (error, stackTrace) {
      return Left(NetworkFailure.error(error, stackTrace: stackTrace));
    }
  }

  /// Returns `outletSettings.lastSyncTime` from the active [MainDatabase].
  Future<DateTime?> getLastSyncTime() async {
    try {
      final db = await _databaseManager.mainDb;
      if (db == null) return _currentStatus.lastSyncTime;
      final setting = await (db.select(
        db.tableOutletSetting,
      )..where((t) => t.id.equals(1))).getSingleOrNull();
      return setting?.lastSyncTime;
    } catch (_) {
      return _currentStatus.lastSyncTime;
    }
  }

  void notifySchedulerStarted(Duration nextInterval) {
    _emitEvent(SyncSchedulerStartedEvent(nextInterval));
  }

  void notifySchedulerStopped() {
    _emitEvent(const SyncSchedulerStoppedEvent());
  }

  Future<Either<Failure, SyncResult>> _runSync({
    required bool pull,
    required bool push,
    required bool force,
    required SyncTriggerSource source,
  }) async {
    // Guard 1: Concurrency Lock
    if (_isSyncing) {
      if (source == SyncTriggerSource.auto) {
        LogUtil.d('SyncService: skipping auto-sync cycle (sync ongoing)');
        return Right(SyncResult.skipped());
      }
      return Left(SyncFailure.ongoing());
    }

    _isSyncing = true;
    final stopwatch = Stopwatch()..start();
    _updateStatus(
      _currentStatus.copyWith(
        isSyncing: true,
        phase: SyncPhase.checkingGuards,
        source: source,
        lastError: null,
      ),
    );

    try {
      // Guard 2: Active Outlet & MainDatabase
      final hasActiveOutlet = await _sessionManager.hasActiveOutlet;
      if (!hasActiveOutlet) {
        return _fail(SyncFailure.noActiveOutlet(), source);
      }

      final db = await _databaseManager.mainDb;
      if (db == null) {
        return _fail(SyncFailure.databaseNotReady(), source);
      }

      // Guard 3: Internet Connectivity (fast fail before hitting cloud API)
      final hasInternet = await _networkChecker.hasInternetConnection();
      if (!hasInternet) {
        return _fail(SyncFailure.noInternet(), source);
      }

      // Guard 4: Outlet Suspended Check
      final isSuspended = await _checkAndPersistOutletSuspended(db);
      if (isSuspended) {
        return _fail(SyncFailure.outletSuspended(), source);
      }

      _emitEvent(
        SyncStartedEvent(
          source: source,
          pull: pull,
          push: push,
          force: force,
        ),
      );

      SyncPullSummary? pullSummary;
      SyncPushSummary? pushSummary;

      // Step A: Pull first (if enabled)
      if (pull) {
        _updateStatus(
          _currentStatus.copyWith(phase: SyncPhase.pulling),
        );
        pullSummary = await _pullHandler.executePull(
          db,
          force: force,
          onDownloadingImages: () {
            _updateStatus(
              _currentStatus.copyWith(phase: SyncPhase.downloadingImages),
            );
          },
        );
      }

      // Step B: Push second (if enabled)
      if (push) {
        _updateStatus(
          _currentStatus.copyWith(phase: SyncPhase.pushing),
        );
        pushSummary = await _pushHandler.executePush(db);
      }

      stopwatch.stop();
      final latestSyncTime = pullSummary?.serverTime ?? await getLastSyncTime();

      final result = SyncResult(
        didPull: pull,
        didPush: push,
        wasFullSync: pullSummary?.wasFullSync ?? force,
        skipped: false,
        serverTime: latestSyncTime,
        duration: stopwatch.elapsed,
        pulledProductCount: pullSummary?.pulledProductCount ?? 0,
        downloadedImageCount: pullSummary?.imageSummary.downloaded ?? 0,
        skippedImageCount: pullSummary?.imageSummary.skipped ?? 0,
        failedImageCount: pullSummary?.imageSummary.failed ?? 0,
        pushedCustomers: pushSummary?.customers ?? 0,
        pushedOrders: pushSummary?.orders ?? 0,
        pushedOrderLogs: pushSummary?.orderLogs ?? 0,
        pushedShiftSessions: pushSummary?.shiftSessions ?? 0,
        pushedQrisHistories: pushSummary?.qrisHistories ?? 0,
      );

      _updateStatus(
        _currentStatus.copyWith(
          isSyncing: false,
          phase: SyncPhase.success,
          isOutletSuspended: false,
          lastSyncTime: latestSyncTime,
          lastError: null,
        ),
      );
      _emitEvent(SyncCompletedEvent(source: source, result: result));
      return Right(result);
    } on Failure catch (failure) {
      return _fail(failure, source);
    } catch (error, stackTrace) {
      final failure = NetworkFailure.error(error, stackTrace: stackTrace);
      return _fail(failure, source);
    } finally {
      _isSyncing = false;
      if (_currentStatus.isSyncing) {
        _updateStatus(_currentStatus.copyWith(isSyncing: false));
      }
    }
  }

  Future<bool> _checkAndPersistOutletSuspended(MainDatabase db) async {
    final outletInfo = await _apiService.getOutletInfo();
    final suspended = outletInfo.isSuspended;
    final wasSuspended = _currentStatus.isOutletSuspended;

    final existing = await (db.select(
      db.tableOutletSetting,
    )..where((t) => t.id.equals(1))).getSingleOrNull();

    if (existing != null) {
      await (db.update(db.tableOutletSetting)..where((t) => t.id.equals(1)))
          .write(
            TableOutletSettingCompanion(
              isSuspended: Value(suspended),
              updatedAt: Value(DateTime.now()),
            ),
          );
    }

    if (suspended) {
      _updateStatus(_currentStatus.copyWith(isOutletSuspended: true));
      _emitEvent(const OutletSuspendedEvent());
    } else if (wasSuspended || existing?.isSuspended == true) {
      _updateStatus(_currentStatus.copyWith(isOutletSuspended: false));
      _emitEvent(const OutletUnsuspendedEvent());
    }

    return suspended;
  }

  Either<Failure, SyncResult> _fail(Failure failure, SyncTriggerSource source) {
    LogUtil.w('SyncService: sync failed ($source) -> ${failure.errorMessage}');
    _updateStatus(
      _currentStatus.copyWith(
        isSyncing: false,
        phase: SyncPhase.failed,
        lastError: failure,
      ),
    );
    _emitEvent(SyncFailedEvent(source: source, failure: failure));
    return Left(failure);
  }

  void _updateStatus(SyncStatus status) {
    _currentStatus = status;
    if (!_statusController.isClosed) {
      _statusController.add(status);
    }
  }

  void _emitEvent(SyncEvent event) {
    if (!_eventController.isClosed) {
      _eventController.add(event);
    }
  }

  @disposeMethod
  Future<void> dispose() async {
    await _eventController.close();
    await _statusController.close();
  }
}
