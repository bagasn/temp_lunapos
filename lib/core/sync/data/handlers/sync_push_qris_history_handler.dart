import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:pos/core/database/main_database.dart';
import 'package:pos/core/local_storage/session_manager.dart';
import 'package:pos/core/sync/data/datasources/sync_lunaone_api_service.dart';
import 'package:pos/core/sync/data/models/payload/sync_qris_lunaone_payload.dart';

@lazySingleton
class SyncPushQrisHistoryHandler {
  static const int _queryLimit = 50;
  static const int _updateChunkSize = 20;

  final SyncLunaoneApiService _lunaoneApiService;
  final SessionManager _sessionManager;

  SyncPushQrisHistoryHandler(this._lunaoneApiService, this._sessionManager);

  Future<int> pushQrisHistories(MainDatabase db) async {
    final hasLunaone = await _sessionManager.auth.haveLunaone() ?? false;
    if (!hasLunaone) return 0;

    final tenantId = await _sessionManager.activeOutlet.companyId();
    final outletId = await _sessionManager.activeOutlet.outletId();
    if (tenantId == null || outletId == null) return 0;

    final histories = await (db.select(db.tableQrisHistory)
          ..where((t) => t.isSync.equals(false))
          ..limit(_queryLimit))
        .get();

    if (histories.isEmpty) return 0;

    final orderIds = histories
        .map((h) => h.orderId)
        .whereType<String>()
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();

    final orders = orderIds.isEmpty
        ? const <Orders>[]
        : await (db.select(db.tableOrder)..where((t) => t.id.isIn(orderIds)))
            .get();
    final orderById = {for (final o in orders) o.id: o};

    final updatePayloads = <SyncQrisUpdateItem>[];
    for (final h in histories) {
      final orderNumber = h.orderId != null
          ? orderById[h.orderId!]?.orderNumber
          : null;
      if (orderNumber != null && orderNumber.isNotEmpty) {
        updatePayloads.add(
          SyncQrisUpdateItem(
            paymentTransactionId: h.id,
            orderNumber: orderNumber,
          ),
        );
      }
    }

    if (updatePayloads.isEmpty) return 0;

    final response = await _lunaoneApiService.updateQrisInvoiceNumbers(
      SyncQrisLunaonePayload(
        tenantId: tenantId,
        outletId: outletId,
        updatePayloads: updatePayloads,
      ),
    );

    final syncedIds = response.qrisHistoryIds;
    if (syncedIds.isEmpty) return 0;

    final now = DateTime.now();
    await db.transaction(() async {
      for (var i = 0; i < syncedIds.length; i += _updateChunkSize) {
        final end = (i + _updateChunkSize < syncedIds.length)
            ? i + _updateChunkSize
            : syncedIds.length;
        final chunk = syncedIds.sublist(i, end);
        await (db.update(db.tableQrisHistory)..where((t) => t.id.isIn(chunk)))
            .write(
              TableQrisHistoryCompanion(
                isSync: const Value(true),
                syncDate: Value(now),
                updatedAt: Value(now),
              ),
            );
      }
    });

    return syncedIds.length;
  }
}
