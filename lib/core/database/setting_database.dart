import 'package:drift/drift.dart';
import 'package:pos/core/database/connection/connection.dart';
import 'package:pos/core/database/tables/setting/account.dart';
import 'package:pos/core/database/tables/setting/outlet.dart';

part 'setting_database.g.dart';

@DriftDatabase(tables: [TableAccount, TableOutlet])
class SettingDatabase extends _$SettingDatabase {
  SettingDatabase() : super(connectDatabase('db_system'));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
    },
    onUpgrade: (m, from, to) async {
      await m.deleteTable(tableAccount.actualTableName);
      await m.deleteTable(tableOutlet.actualTableName);
    },
  );
}
