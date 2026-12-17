import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:pos/core/database/app_database_manager.dart';
import 'package:pos/core/database/setting_database.dart';
import 'package:pos/features/auth/select_outlet/domain/entities/auth_outlet_entity.dart';
import 'package:pos/shared/utilities/date_formatter.dart';

@lazySingleton
class AuthOutletLocalDataSource {
  final AppDatabaseManager _databaseManager;

  AuthOutletLocalDataSource(this._databaseManager);

  Future<bool> hasOutlets() async {
    final rows = await (_databaseManager.settingDb.tableOutlet.select()
          ..limit(1))
        .get();
    return rows.isNotEmpty;
  }

  Future<List<AuthOutletEntity>> getActiveOutlets() async {
    final dateNow = DateFormatter.dateToString(DateTime.now().toUtc());
    final query = _databaseManager.settingDb.tableOutlet.select()
      ..where((row) => row.subscriptionDueDate.isBiggerThanValue(dateNow));

    final rows = await query.get();
    return rows
        .map(
          (row) => AuthOutletEntity(
            outletId: row.outletId,
            outletName: row.outletName,
            companyId: row.tenantId,
            companyName: row.companyName,
            posAuthKey: row.posAuthKey,
            outletPictureUrl: row.outletPictureUrl,
            subscriptionDueDate: row.subscriptionDueDate,
          ),
        )
        .toList();
  }

  Future<void> saveOutlets(List<AuthOutletEntity> outlets) async {
    if (outlets.isEmpty) return;

    final now = DateTime.now();
    final companions = outlets
        .map(
          (outlet) => TableOutletCompanion.insert(
            outletId: Value(outlet.outletId),
            tenantId: outlet.companyId,
            companyName: outlet.companyName,
            outletName: outlet.outletName,
            posAuthKey: outlet.posAuthKey,
            outletPictureUrl: Value(outlet.outletPictureUrl),
            subscriptionDueDate: Value(outlet.subscriptionDueDate),
            createdAt: Value(now),
          ),
        )
        .toList();

    await _databaseManager.settingDb.tableOutlet.insertAll(
      companions,
      mode: InsertMode.insertOrReplace,
    );
  }

  Future<void> clearOutlets() async {
    await _databaseManager.settingDb.delete(
      _databaseManager.settingDb.tableOutlet,
    ).go();
  }
}
