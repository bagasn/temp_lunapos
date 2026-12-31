import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';
import 'package:pos/core/database/main_database.dart';
import 'package:pos/core/di/injection_container.dart';
import 'package:pos/core/local_storage/auth_preferences.dart';
import 'package:pos/core/local_storage/outlet_preferences.dart';
import 'package:pos/core/local_storage/session_manager.dart';
import 'package:pos/core/sync/data/datasources/sync_api_service.dart';
import 'package:pos/core/sync/data/datasources/sync_lunaone_api_service.dart';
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

class _FakeAuthPrefs implements AuthPreferences {
  @override
  Future<bool?> haveLunaone() async => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeOutletPrefs implements ActiveOutletPreferences {
  @override
  Future<int?> companyId() async => 10;

  @override
  Future<int?> outletId() async => 20;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSessionManager implements SessionManager {
  @override
  final AuthPreferences auth = _FakeAuthPrefs();
  @override
  final ActiveOutletPreferences activeOutlet = _FakeOutletPrefs();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecordingSyncApi implements SyncApiService {
  bool failCustomerPush = false;
  final List<String> pushOrderTrace = [];
  List<String> unexistOrderIdsToReturn = const [];

  @override
  Future<SyncPushResponse> pushSyncData(SyncPushPayload body) async {
    if (body.customers.isNotEmpty) {
      pushOrderTrace.add('customers');
      if (failCustomerPush) {
        throw Exception('Customer push simulated failure');
      }
      return const SyncPushResponse();
    }
    if (body.orders.isNotEmpty || body.orderLogs.isNotEmpty) {
      pushOrderTrace.add('orders');
      return SyncPushResponse(
        orderIds: body.orders
            .map((o) => o['transactionId'] as String)
            .toList(),
        orderLogIds: body.orderLogs.map((l) => l['id'] as String).toList(),
      );
    }
    if (body.shiftSessions.isNotEmpty) {
      pushOrderTrace.add('shiftSessions');
      return const SyncPushResponse();
    }
    return const SyncPushResponse();
  }

  @override
  Future<SyncValidateOrderResponse> validateSyncOrders(
    SyncValidateOrderPayload body,
  ) async {
    return SyncValidateOrderResponse(
      unexistOrderIds: unexistOrderIdsToReturn,
    );
  }

  @override
  Future<OutletInfoResponse> getOutletInfo() =>
      Future.value(const OutletInfoResponse());
  @override
  Future<InitialDataV1Response> getInitialDataV1(SyncPayload body) =>
      Future.value(const InitialDataV1Response());
  @override
  Future<InitialDataResponse> getInitialDataV2(SyncPayload body) =>
      Future.value(const InitialDataResponse());
  @override
  Future<InitialDataProductResponse> getInitialProduct(SyncPayload body) =>
      Future.value(const InitialDataProductResponse());
  @override
  Future<InitialDataPromoResponse> getInitialPromo(SyncPayload body) =>
      Future.value(const InitialDataPromoResponse());
}

class _RecordingLunaoneApi implements SyncLunaoneApiService {
  final List<String> trace;
  _RecordingLunaoneApi(this.trace);

  @override
  Future<SyncQrisLunaoneResponse> updateQrisInvoiceNumbers(
    SyncQrisLunaonePayload body,
  ) async {
    trace.add('qrisHistories');
    return SyncQrisLunaoneResponse(
      qrisHistoryIds: body.updatePayloads
          .map((e) => e.paymentTransactionId)
          .toList(),
    );
  }
}

void main() {
  late MainDatabase db;
  late _RecordingSyncApi api;
  late SyncPushHandler pushHandler;

  setUpAll(() {
    if (!locator.isRegistered<Logger>()) {
      locator.registerSingleton<Logger>(Logger(level: Level.off));
    }
  });

  setUp(() {
    db = MainDatabase.forTesting(NativeDatabase.memory());
    api = _RecordingSyncApi();
    final session = _FakeSessionManager();
    pushHandler = SyncPushHandler(
      SyncPushCustomerHandler(api),
      SyncPushOrderHandler(api),
      SyncPushShiftSessionHandler(api),
      SyncPushQrisHistoryHandler(_RecordingLunaoneApi(api.pushOrderTrace), session),
    );
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> seedUnsyncedRecords() async {
    final now = DateTime.now();

    // 1. Unsynced customer
    await db.into(db.tableCustomer).insert(
          TableCustomerCompanion.insert(
            id: 'cust-1',
            displayName: const Value('Budi'),
            isSync: const Value(false),
          ),
        );

    // 2. Valid settled order + line + payment
    await db.into(db.tableOrder).insert(
          TableOrderCompanion.insert(
            id: 'order-valid',
            orderNumber: const Value('INV-001'),
            status: const Value('settled'),
            total: const Value(25000),
            isSync: const Value(false),
            isInvalid: const Value(false),
            closingDate: Value(DateTime(2026, 12, 31, 10)),
            customer: '{}',
            salesType: '{}',
            table: '{}',
            discount: '{}',
            serviceChargeTax: '{}',
            createdByUser: '{}',
            paidByUser: '{}',
            cancelledByUser: '{}',
            lines: '[]',
            payments: '[]',
            taxes: '[]',
            coupon: '{}',
            linkedOrder: '{}',
            oppoCouponList: '[]',
            session: '{}',
          ),
        );
    await db.into(db.tableOrderLine).insert(
          TableOrderLineCompanion.insert(
            id: 'line-1',
            orderId: 'order-valid',
            productId: const Value('prod-1'),
            qty: const Value(1),
            unitPrice: const Value(25000),
            total: const Value(25000),
            cancellationDate: now,
            rewardIds: '[]',
            order: '{}',
            product: '{}',
            productVariant: '{}',
            discount: '{}',
            tax: '{}',
            createdByUser: '{}',
            lastUpdateByUser: '{}',
            cancelledByUser: '{}',
            modifiers: '[]',
            priceTier: '{}',
          ),
        );
    await db.into(db.tableOrderPayment).insert(
          TableOrderPaymentCompanion.insert(
            id: 'pay-1',
            orderId: const Value('order-valid'),
            paymentMethodId: const Value('pm-cash'),
            paymentAmount: const Value(25000),
            order: '{}',
            paymentMethod: '{}',
          ),
        );

    // 3. Invalid settled order (no lines & insufficient payment)
    await db.into(db.tableOrder).insert(
          TableOrderCompanion.insert(
            id: 'order-invalid',
            orderNumber: const Value('INV-002'),
            status: const Value('settled'),
            total: const Value(50000),
            isSync: const Value(false),
            isInvalid: const Value(false),
            customer: '{}',
            salesType: '{}',
            table: '{}',
            discount: '{}',
            serviceChargeTax: '{}',
            createdByUser: '{}',
            paidByUser: '{}',
            cancelledByUser: '{}',
            lines: '[]',
            payments: '[]',
            taxes: '[]',
            coupon: '{}',
            linkedOrder: '{}',
            oppoCouponList: '[]',
            session: '{}',
          ),
        );

    // 4. Closed shift session (eligible) & open shift session (ineligible)
    await db.into(db.tableShiftSession).insert(
          TableShiftSessionCompanion.insert(
            id: 'shift-closed',
            userId: 'user-1',
            shiftOpeningDate: Value(now.subtract(const Duration(hours: 8))),
            shiftClosingDate: Value(now),
            spendMoney: 10000,
            isSync: const Value(false),
          ),
        );
    await db.into(db.tableShiftSession).insert(
          TableShiftSessionCompanion.insert(
            id: 'shift-open',
            userId: 'user-1',
            shiftOpeningDate: Value(now),
            spendMoney: 0,
            isSync: const Value(false),
          ),
        );

    // 5. Unsynced QRIS history linked to valid order
    await db.into(db.tableQrisHistory).insert(
          TableQrisHistoryCompanion.insert(
            id: 'qris-1',
            idTransactionPos: 'tx-1',
            orderNumberPos: 'INV-001',
            orderId: const Value('order-valid'),
            isSync: const Value(false),
          ),
        );
  }

  test('executes sequential push in order and updates isSync / isInvalid flags', () async {
    await seedUnsyncedRecords();

    final summary = await pushHandler.executePush(db);

    expect(
      api.pushOrderTrace,
      equals(['customers', 'orders', 'shiftSessions', 'qrisHistories']),
    );
    expect(summary.customers, 1);
    expect(summary.orders, 1);
    expect(summary.shiftSessions, 1);
    expect(summary.qrisHistories, 1);

    final customer = await (db.select(
      db.tableCustomer,
    )..where((t) => t.id.equals('cust-1'))).getSingle();
    expect(customer.isSync, isTrue);

    final validOrder = await (db.select(
      db.tableOrder,
    )..where((t) => t.id.equals('order-valid'))).getSingle();
    expect(validOrder.isSync, isTrue);
    expect(validOrder.isInvalid, isFalse);

    final invalidOrder = await (db.select(
      db.tableOrder,
    )..where((t) => t.id.equals('order-invalid'))).getSingle();
    expect(invalidOrder.isSync, isFalse);
    expect(invalidOrder.isInvalid, isTrue);

    final closedShift = await (db.select(
      db.tableShiftSession,
    )..where((t) => t.id.equals('shift-closed'))).getSingle();
    expect(closedShift.isSync, isTrue);

    final openShift = await (db.select(
      db.tableShiftSession,
    )..where((t) => t.id.equals('shift-open'))).getSingle();
    expect(openShift.isSync, isFalse);

    final qris = await (db.select(
      db.tableQrisHistory,
    )..where((t) => t.id.equals('qris-1'))).getSingle();
    expect(qris.isSync, isTrue);
  });

  test('isolates entity failures so subsequent entities still push', () async {
    await seedUnsyncedRecords();
    api.failCustomerPush = true;

    final summary = await pushHandler.executePush(db);

    expect(summary.customers, 0);
    expect(summary.orders, 1);
    expect(summary.shiftSessions, 1);
    expect(summary.qrisHistories, 1);
  });

  test('validateSyncOrders resets isSync=false for unexistOrderIds', () async {
    await seedUnsyncedRecords();
    await pushHandler.executePush(db);

    api.unexistOrderIdsToReturn = ['order-valid'];
    final unexist = await pushHandler.validateSyncOrders(
      db,
      DateTime(2026, 12, 31),
    );

    expect(unexist, equals(['order-valid']));
    final order = await (db.select(
      db.tableOrder,
    )..where((t) => t.id.equals('order-valid'))).getSingle();
    expect(order.isSync, isFalse);
  });
}
