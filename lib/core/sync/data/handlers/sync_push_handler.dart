import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';
import 'package:pos/core/database/main_database.dart';
import 'package:pos/core/sync/data/handlers/sync_push_customer_handler.dart';
import 'package:pos/core/sync/data/handlers/sync_push_order_handler.dart';
import 'package:pos/core/sync/data/handlers/sync_push_qris_history_handler.dart';
import 'package:pos/core/sync/data/handlers/sync_push_shift_session_handler.dart';
import 'package:pos/shared/utilities/log_util.dart';

class SyncPushSummary extends Equatable {
  final int customers;
  final int orders;
  final int orderLogs;
  final int shiftSessions;
  final int qrisHistories;

  const SyncPushSummary({
    this.customers = 0,
    this.orders = 0,
    this.orderLogs = 0,
    this.shiftSessions = 0,
    this.qrisHistories = 0,
  });

  @override
  List<Object?> get props => [
    customers,
    orders,
    orderLogs,
    shiftSessions,
    qrisHistories,
  ];
}

/// Sequential batch push engine following legacy order:
/// 1. Customers -> 2. Orders & OrderLogs -> 3. ShiftSessions -> 4. QRIS Histories.
///
/// Each entity push is isolated in its own `try/catch` so a failure in one
/// entity does not block subsequent entities from syncing.
@lazySingleton
class SyncPushHandler {
  final SyncPushCustomerHandler _customerHandler;
  final SyncPushOrderHandler _orderHandler;
  final SyncPushShiftSessionHandler _shiftSessionHandler;
  final SyncPushQrisHistoryHandler _qrisHistoryHandler;

  bool _isPushRunning = false;

  SyncPushHandler(
    this._customerHandler,
    this._orderHandler,
    this._shiftSessionHandler,
    this._qrisHistoryHandler,
  );

  Future<SyncPushSummary> executePush(MainDatabase db) async {
    if (_isPushRunning) {
      return const SyncPushSummary();
    }

    _isPushRunning = true;
    int customers = 0;
    int orders = 0;
    int orderLogs = 0;
    int shiftSessions = 0;
    int qrisHistories = 0;

    try {
      try {
        customers = await _customerHandler.pushCustomers(db);
      } catch (error, stackTrace) {
        LogUtil.e(
          'SyncPushHandler: customer push failed',
          error: error,
          stackTrace: stackTrace,
        );
      }

      try {
        final orderSummary = await _orderHandler.pushOrders(db);
        orders = orderSummary.pushedOrders;
        orderLogs = orderSummary.pushedOrderLogs;
      } catch (error, stackTrace) {
        LogUtil.e(
          'SyncPushHandler: order push failed',
          error: error,
          stackTrace: stackTrace,
        );
      }

      try {
        shiftSessions = await _shiftSessionHandler.pushShiftSessions(db);
      } catch (error, stackTrace) {
        LogUtil.e(
          'SyncPushHandler: shift session push failed',
          error: error,
          stackTrace: stackTrace,
        );
      }

      try {
        qrisHistories = await _qrisHistoryHandler.pushQrisHistories(db);
      } catch (error, stackTrace) {
        LogUtil.e(
          'SyncPushHandler: QRIS history push failed',
          error: error,
          stackTrace: stackTrace,
        );
      }

      return SyncPushSummary(
        customers: customers,
        orders: orders,
        orderLogs: orderLogs,
        shiftSessions: shiftSessions,
        qrisHistories: qrisHistories,
      );
    } finally {
      _isPushRunning = false;
    }
  }

  Future<SyncPushOrderSummary> pushSingleOrder(
    MainDatabase db,
    String orderId, {
    bool force = true,
  }) {
    return _orderHandler.pushOrders(db, orderId: orderId, force: force);
  }

  Future<List<String>> validateSyncOrders(MainDatabase db, DateTime date) {
    return _orderHandler.validateSyncOrders(db, date);
  }
}
