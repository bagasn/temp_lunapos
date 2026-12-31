import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:pos/core/database/main_database.dart';
import 'package:pos/core/sync/data/datasources/sync_api_service.dart';
import 'package:pos/core/sync/data/models/payload/sync_push_payload.dart';

@lazySingleton
class SyncPushShiftSessionHandler {
  static const int _queryLimit = 50;
  static const int _updateChunkSize = 20;

  final SyncApiService _apiService;

  SyncPushShiftSessionHandler(this._apiService);

  Future<int> pushShiftSessions(
    MainDatabase db, {
    String? sessionId,
  }) async {
    final sessions = await (db.select(db.tableShiftSession)
          ..where((t) {
            final baseFilter =
                t.isSync.equals(false) & t.shiftClosingDate.isNotNull();
            if (sessionId != null && sessionId.isNotEmpty) {
              return t.id.equals(sessionId) & baseFilter;
            }
            return baseFilter;
          })
          ..limit(_queryLimit))
        .get();

    if (sessions.isEmpty) return 0;

    final payloads = sessions
        .map(
          (s) => <String, dynamic>{
            'id': s.id,
            'userId': s.userId,
            'shiftOpeningDate': s.shiftOpeningDate?.toUtc().toIso8601String(),
            'shiftClosingDate': s.shiftClosingDate?.toUtc().toIso8601String(),
            'cashOnOpening': s.cashOnOpening,
            'cashOnClosing': s.cashOnClosing,
            'paymentCashTotal': s.paymentCashTotal,
            'balance': s.balance,
            'difference': s.difference,
            'otherPaymentTotal': s.otherPaymentTotal,
            'totalTransaction': s.totalTransaction,
            'note': s.note,
            'totalExpenses': s.totalExpenses ?? 0,
            'totalDeposits': s.totalDeposits ?? 0,
            'spendMoney': s.totalExpenses ?? s.spendMoney,
            'depositMoney': s.totalDeposits ?? 0,
            'totalTips': s.totalTips,
            'countTips': s.countTips,
            'isSync': s.isSync,
            'createdAt': s.createdAt?.toUtc().toIso8601String(),
            'updatedAt': s.updatedAt?.toUtc().toIso8601String(),
          },
        )
        .toList();

    await _apiService.pushSyncData(SyncPushPayload(shiftSessions: payloads));

    final sessionIds = sessions.map((s) => s.id).toList();
    final now = DateTime.now();

    await db.transaction(() async {
      for (var i = 0; i < sessionIds.length; i += _updateChunkSize) {
        final end = (i + _updateChunkSize < sessionIds.length)
            ? i + _updateChunkSize
            : sessionIds.length;
        final chunk = sessionIds.sublist(i, end);
        await (db.update(db.tableShiftSession)..where((t) => t.id.isIn(chunk)))
            .write(
              TableShiftSessionCompanion(
                isSync: const Value(true),
                updatedAt: Value(now),
              ),
            );
      }
    });

    return payloads.length;
  }
}
