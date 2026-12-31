import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';
import 'package:pos/core/database/app_database_manager.dart';
import 'package:pos/core/di/injection_container.dart';
import 'package:pos/core/image_storage/product_image_storage_base.dart';
import 'package:pos/core/image_storage/product_image_sync_service.dart';
import 'package:pos/core/local_storage/session_manager.dart';
import 'package:pos/core/sync/data/datasources/sync_api_service.dart';
import 'package:pos/core/sync/data/datasources/sync_lunaone_api_service.dart';
import 'package:pos/core/sync/data/handlers/sync_pull_handler.dart';
import 'package:pos/core/sync/data/handlers/sync_push_customer_handler.dart';
import 'package:pos/core/sync/data/handlers/sync_push_handler.dart';
import 'package:pos/core/sync/data/handlers/sync_push_order_handler.dart';
import 'package:pos/core/sync/data/handlers/sync_push_qris_history_handler.dart';
import 'package:pos/core/sync/data/handlers/sync_push_shift_session_handler.dart';
import 'package:pos/core/sync/domain/entities/sync_result.dart';
import 'package:pos/core/sync/services/auto_sync_service.dart';
import 'package:pos/core/sync/services/network_checker_base.dart';
import 'package:pos/core/sync/services/sync_service.dart';
import 'package:pos/shared/domain/entities/failure.dart';

class _StubSessionManager implements SessionManager {
  bool isOutletActive;
  _StubSessionManager({this.isOutletActive = true});

  @override
  Future<bool> get hasActiveOutlet async => isOutletActive;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StubDbManager implements AppDatabaseManager {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StubNetworkChecker implements NetworkCheckerBase {
  @override
  Future<bool> hasInternetConnection() async => true;
}

class _StubImageStorage implements ProductImageStorageBase {
  @override
  Future<void> clearAll() async {}
  @override
  Future<void> deleteImage(String key) async {}
  @override
  Future<bool> exists(String key) async => true;
  @override
  Future<dynamic> noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

class _StubApi implements SyncApiService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StubLunaoneApi implements SyncLunaoneApiService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSyncService extends SyncService {
  int callCount = 0;
  int concurrentCalls = 0;
  int maxConcurrentCalls = 0;
  Duration simulatedDuration = const Duration(milliseconds: 25);
  bool shouldFail = false;

  _FakeSyncService(_StubSessionManager session)
    : super(
        _StubApi(),
        SyncPullHandler(
          _StubApi(),
          ProductImageSyncService(_StubImageStorage(), Dio()),
        ),
        SyncPushHandler(
          SyncPushCustomerHandler(_StubApi()),
          SyncPushOrderHandler(_StubApi()),
          SyncPushShiftSessionHandler(_StubApi()),
          SyncPushQrisHistoryHandler(_StubLunaoneApi(), session),
        ),
        _StubNetworkChecker(),
        session,
        _StubDbManager(),
      );

  @override
  Future<Either<Failure, SyncResult>> executeScheduledSync() async {
    callCount++;
    concurrentCalls++;
    if (concurrentCalls > maxConcurrentCalls) {
      maxConcurrentCalls = concurrentCalls;
    }
    try {
      await Future<void>.delayed(simulatedDuration);
      if (shouldFail) {
        return Left(SyncFailure.noInternet());
      }
      return const Right(SyncResult(didPull: true, didPush: true));
    } finally {
      concurrentCalls--;
    }
  }
}

void main() {
  setUpAll(() {
    if (!locator.isRegistered<Logger>()) {
      locator.registerSingleton<Logger>(Logger(level: Level.off));
    }
  });

  test('schedules one-shot timer recursively after sync completes without overlap', () async {
    final session = _StubSessionManager(isOutletActive: true);
    final fakeSync = _FakeSyncService(session)
      ..simulatedDuration = const Duration(milliseconds: 40);

    final autoSync = AutoSyncService.forTesting(
      fakeSync,
      session,
      normalInterval: const Duration(milliseconds: 30),
      retryInterval: const Duration(milliseconds: 15),
    );

    autoSync.start();
    expect(autoSync.isRunning, isTrue);

    await Future<void>.delayed(const Duration(milliseconds: 180));
    autoSync.stop();

    expect(autoSync.isRunning, isFalse);
    expect(fakeSync.callCount, greaterThanOrEqualTo(2));
    expect(fakeSync.maxConcurrentCalls, 1);

    final countAfterStop = fakeSync.callCount;
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(fakeSync.callCount, countAfterStop);

    await fakeSync.dispose();
  });

  test('applies fast retry backoff on failures 1..max-1 and resets on max or success', () async {
    final session = _StubSessionManager(isOutletActive: true);
    final fakeSync = _FakeSyncService(session)
      ..simulatedDuration = const Duration(milliseconds: 5)
      ..shouldFail = true;

    final autoSync = AutoSyncService.forTesting(
      fakeSync,
      session,
      normalInterval: const Duration(milliseconds: 200),
      retryInterval: const Duration(milliseconds: 20),
      maxFastRetryCount: 3,
    );

    expect(autoSync.currentInterval, const Duration(milliseconds: 200));

    autoSync.start(syncImmediately: true);
    await Future<void>.delayed(const Duration(milliseconds: 15));
    // After 1st failure -> retryInterval
    expect(autoSync.consecutiveFailures, 1);
    expect(autoSync.currentInterval, const Duration(milliseconds: 20));

    // Wait for 2nd and 3rd failures -> hits maxFastRetryCount (3) -> back to normalInterval
    await Future<void>.delayed(const Duration(milliseconds: 80));
    expect(autoSync.consecutiveFailures, greaterThanOrEqualTo(3));
    expect(autoSync.currentInterval, const Duration(milliseconds: 200));

    // Switch back to success and verify reset
    fakeSync.shouldFail = false;
    autoSync.start(syncImmediately: true);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(autoSync.consecutiveFailures, 0);
    expect(autoSync.currentInterval, const Duration(milliseconds: 200));

    autoSync.stop();
    await fakeSync.dispose();
  });
}
