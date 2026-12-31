import 'dart:async';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';
import 'package:pos/core/database/app_database_manager.dart';
import 'package:pos/core/database/main_database.dart';
import 'package:pos/core/di/injection_container.dart';
import 'package:pos/core/image_storage/product_image_storage_base.dart';
import 'package:pos/core/image_storage/product_image_sync_service.dart';
import 'package:pos/core/local_storage/auth_preferences.dart';
import 'package:pos/core/local_storage/session_manager.dart';
import 'package:pos/core/sync/data/datasources/sync_api_service.dart';
import 'package:pos/core/sync/data/datasources/sync_lunaone_api_service.dart';
import 'package:pos/core/sync/data/handlers/sync_pull_handler.dart';
import 'package:pos/core/sync/data/handlers/sync_push_customer_handler.dart';
import 'package:pos/core/sync/data/handlers/sync_push_handler.dart';
import 'package:pos/core/sync/data/handlers/sync_push_order_handler.dart';
import 'package:pos/core/sync/data/handlers/sync_push_qris_history_handler.dart';
import 'package:pos/core/sync/data/handlers/sync_push_shift_session_handler.dart';
import 'package:pos/core/sync/data/models/payload/sync_payload.dart';
import 'package:pos/core/sync/data/models/payload/sync_push_payload.dart';
import 'package:pos/core/sync/data/models/payload/sync_qris_lunaone_payload.dart';
import 'package:pos/core/sync/data/models/payload/sync_validate_order_payload.dart';
import 'package:pos/core/sync/data/models/response/initial_data_product_response.dart';
import 'package:pos/core/sync/data/models/response/initial_data_promo_response.dart';
import 'package:pos/core/sync/data/models/response/initial_data_response.dart';
import 'package:pos/core/sync/data/models/response/initial_data_v1_response.dart';
import 'package:pos/core/sync/data/models/response/outlet_info_response.dart';
import 'package:pos/core/sync/data/models/response/sync_push_response.dart';
import 'package:pos/core/sync/data/models/response/sync_qris_lunaone_response.dart';
import 'package:pos/core/sync/data/models/response/sync_validate_order_response.dart';
import 'package:pos/core/sync/domain/entities/sync_event.dart';
import 'package:pos/core/sync/services/network_checker_base.dart';
import 'package:pos/core/sync/services/sync_service.dart';
import 'package:pos/shared/domain/entities/failure.dart';

class _FakeNetworkChecker implements NetworkCheckerBase {
  bool online;
  _FakeNetworkChecker({this.online = true});

  @override
  Future<bool> hasInternetConnection() async => online;
}

class _FakeAuthPreferences implements AuthPreferences {
  @override
  Future<bool?> haveLunaone() async => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSessionManager implements SessionManager {
  bool isOutletActive;
  @override
  final AuthPreferences auth = _FakeAuthPreferences();

  _FakeSessionManager({this.isOutletActive = true});

  @override
  Future<bool> get hasActiveOutlet async => isOutletActive;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeDbManager implements AppDatabaseManager {
  MainDatabase? db;
  _FakeDbManager(this.db);

  @override
  Future<MainDatabase?> get mainDb async => db;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoopImageStorage implements ProductImageStorageBase {
  @override
  Future<void> clearAll() async {}
  @override
  Future<void> deleteImage(String key) async {}
  @override
  Future<bool> exists(String key) async => true;
  @override
  Future<Uint8List?> getImage(String key) async => null;
  @override
  Future<void> saveImage(String key, Uint8List bytes) async {}
}

class _FakeLunaoneApi implements SyncLunaoneApiService {
  @override
  Future<SyncQrisLunaoneResponse> updateQrisInvoiceNumbers(
    SyncQrisLunaonePayload body,
  ) async => const SyncQrisLunaoneResponse();
}

class _FakeSyncApi implements SyncApiService {
  bool isSuspended = false;
  Completer<void>? v2Gate;

  int outletInfoCalls = 0;
  int v1Calls = 0;
  int v2Calls = 0;
  int productCalls = 0;
  int promoCalls = 0;
  SyncPayload? lastV1Payload;
  SyncPayload? lastV2Payload;

  InitialDataV1Response v1Response = const InitialDataV1Response(
    serverTime: '2026-12-31T10:00:00.000Z',
    outletSetting: OutletSetting(name: 'Outlet Incremental', isSuspended: false),
  );

  InitialDataResponse v2Response = const InitialDataResponse(
    serverTime: '2026-12-31T09:00:00.000Z',
    outletSetting: OutletSetting(name: 'Outlet Full', isSuspended: false),
  );

  InitialDataProductResponse productResponse = const InitialDataProductResponse(
    products: [
      Product(id: 'prod-1', name: 'Kopi Susu', unitPrice: 20000, productType: 1),
    ],
    comboSetSlots: [
      ComboSetSlot(id: 'slot-1', productId: 'prod-1', name: 'Drink', selectionQty: 1),
    ],
    comboSetSlotItems: [
      ComboSetSlotItem(
        id: 'slot-item-1',
        productComboSetSlotId: 'slot-1',
        productId: 'prod-1',
        name: 'Kopi Susu',
        extraCharge: 2000,
        maxQty: 2,
      ),
    ],
  );

  InitialDataPromoResponse promoResponse = const InitialDataPromoResponse(
    promoCombined: [
      PromoCombined(
        id: 'pc-1',
        tenantId: 1,
        promoId: 'promo-1',
        promoCombinedId: 'promo-2',
        sortOrder: 1,
      ),
    ],
  );

  @override
  Future<OutletInfoResponse> getOutletInfo() async {
    outletInfoCalls++;
    return OutletInfoResponse(isSuspended: isSuspended);
  }

  @override
  Future<InitialDataV1Response> getInitialDataV1(SyncPayload body) async {
    v1Calls++;
    lastV1Payload = body;
    return v1Response;
  }

  @override
  Future<InitialDataResponse> getInitialDataV2(SyncPayload body) async {
    v2Calls++;
    lastV2Payload = body;
    if (v2Gate != null) {
      await v2Gate!.future;
    }
    return v2Response;
  }

  @override
  Future<InitialDataProductResponse> getInitialProduct(SyncPayload body) async {
    productCalls++;
    return productResponse;
  }

  @override
  Future<InitialDataPromoResponse> getInitialPromo(SyncPayload body) async {
    promoCalls++;
    return promoResponse;
  }

  @override
  Future<SyncPushResponse> pushSyncData(SyncPushPayload body) async =>
      const SyncPushResponse();

  @override
  Future<SyncValidateOrderResponse> validateSyncOrders(
    SyncValidateOrderPayload body,
  ) async => const SyncValidateOrderResponse();
}

void main() {
  late MainDatabase db;
  late _FakeSyncApi api;
  late _FakeNetworkChecker network;
  late _FakeSessionManager session;
  late SyncService syncService;

  setUpAll(() {
    if (!locator.isRegistered<Logger>()) {
      locator.registerSingleton<Logger>(Logger(level: Level.off));
    }
  });

  setUp(() {
    db = MainDatabase.forTesting(NativeDatabase.memory());
    api = _FakeSyncApi();
    network = _FakeNetworkChecker(online: true);
    session = _FakeSessionManager(isOutletActive: true);

    final imageSync = ProductImageSyncService(_NoopImageStorage(), Dio());
    final pullHandler = SyncPullHandler(api, imageSync);
    final pushHandler = SyncPushHandler(
      SyncPushCustomerHandler(api),
      SyncPushOrderHandler(api),
      SyncPushShiftSessionHandler(api),
      SyncPushQrisHistoryHandler(_FakeLunaoneApi(), session),
    );

    syncService = SyncService(
      api,
      pullHandler,
      pushHandler,
      network,
      session,
      _FakeDbManager(db),
    );
  });

  tearDown(() async {
    await syncService.dispose();
    await db.close();
  });

  test('fails fast with noInternet when offline without hitting API', () async {
    network.online = false;

    final result = await syncService.executeSync(force: true);

    expect(result.isLeft(), isTrue);
    result.fold(
      (failure) {
        expect(failure, isA<SyncFailure>());
        expect((failure as SyncFailure).reason, SyncFailureReason.noInternet);
      },
      (_) => fail('Expected failure'),
    );
    expect(api.outletInfoCalls, 0);
    expect(api.v2Calls, 0);
  });

  test('aborts with outletSuspended, updates DB, and emits OutletSuspendedEvent', () async {
    await db.into(db.tableOutletSetting).insert(
          TableOutletSettingCompanion.insert(
            id: const Value(1),
            lastLoginUser: '',
            lastLoginUserId: '',
            serviceChargeTax: '',
          ),
        );
    api.isSuspended = true;

    final capturedEvents = <SyncEvent>[];
    final sub = syncService.events.listen(capturedEvents.add);

    final result = await syncService.executeSync(force: true);
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();

    expect(result.isLeft(), isTrue);
    result.fold(
      (failure) {
        expect(failure, isA<SyncFailure>());
        expect(
          (failure as SyncFailure).reason,
          SyncFailureReason.outletSuspended,
        );
      },
      (_) => fail('Expected suspended failure'),
    );

    final setting = await (db.select(
      db.tableOutletSetting,
    )..where((t) => t.id.equals(1))).getSingle();
    expect(setting.isSuspended, isTrue);
    expect(capturedEvents.any((e) => e is OutletSuspendedEvent), isTrue);
    expect(api.v2Calls, 0);
  });

  test('prevents collisions: manual fails with ongoing, auto-sync skips', () async {
    api.v2Gate = Completer<void>();

    final firstFuture = syncService.executeSync(force: true);
    // Allow first sync to pass guards and pause on v2Gate
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(syncService.isSyncing, isTrue);

    final manualSecond = await syncService.executeSync(force: true);
    expect(manualSecond.isLeft(), isTrue);
    manualSecond.fold(
      (failure) =>
          expect((failure as SyncFailure).reason, SyncFailureReason.ongoing),
      (_) => fail('Expected ongoing failure'),
    );

    final autoSecond = await syncService.executeScheduledSync();
    expect(autoSecond.isRight(), isTrue);
    autoSecond.fold(
      (_) => fail('Expected skipped right'),
      (res) => expect(res.skipped, isTrue),
    );

    api.v2Gate!.complete();
    final firstResult = await firstFuture;
    expect(firstResult.isRight(), isTrue);
    expect(syncService.isSyncing, isFalse);
  });

  test('force=true calls 3 endpoints; force=false with lastSyncTime calls only 1 v1 endpoint', () async {
    // 1. Full Sync (force=true)
    final fullResult = await syncService.executePull(force: true);
    expect(fullResult.isRight(), isTrue);
    expect(api.v2Calls, 1);
    expect(api.productCalls, 1);
    expect(api.promoCalls, 1);
    expect(api.v1Calls, 0);
    expect(api.lastV2Payload?.serverTime, isNull);

    // Verify new schema entities persisted
    final slots = await db.select(db.tableComboSetMenu).get();
    final slotItems = await db.select(db.tableComboSetItem).get();
    final combined = await db.select(db.tablePromoCombined).get();
    expect(slots.length, 1);
    expect(slotItems.length, 1);
    expect(slotItems.first.comboSetMenuId, 'slot-1');
    expect(slotItems.first.hasMaxQty, isTrue);
    expect(combined.length, 1);

    // 2. Incremental Sync (force=false) after lastSyncTime exists
    final incResult = await syncService.executePull(force: false);
    expect(incResult.isRight(), isTrue);
    expect(api.v1Calls, 1);
    expect(api.v2Calls, 1); // unchanged
    expect(api.productCalls, 1); // unchanged
    expect(api.promoCalls, 1); // unchanged
    expect(api.lastV1Payload?.serverTime, isNotNull);

    // Untouched product from full sync must still remain active (not soft-deleted)
    final products = await db.select(db.tableProduct).get();
    expect(products.length, 1);
    expect(products.first.deleted, isFalse);
  });

  test('force=false escalates to full 3-endpoint sync when lastSyncTime is null', () async {
    final result = await syncService.executePull(force: false);

    expect(result.isRight(), isTrue);
    expect(api.v1Calls, 0);
    expect(api.v2Calls, 1);
    expect(api.productCalls, 1);
    expect(api.promoCalls, 1);
  });
}
