import 'package:drift/drift.dart';

@DataClassName('TableManagement')
@TableIndex(name: 'table_managements_order_id', columns: {#orderId})
@TableIndex(name: 'table_managements_session_date', columns: {#sessionDate})
@TableIndex(name: 'table_managements_table_id', columns: {#tableId})
@TableIndex(name: 'table_managements_warning_at', columns: {#warningAt})
class TableTableManagement extends Table {
  @override
  String get tableName => 'tableManagements';

  TextColumn get id => text()();
  TextColumn get tableId => text().nullable()();
  TextColumn get orderId => text().nullable()();
  IntColumn get capacity => integer().nullable()();
  DateTimeColumn get sessionDate => dateTime().nullable()();
  IntColumn get startedAt => integer().nullable()();
  IntColumn get endedAt => integer().nullable()();
  IntColumn get notifAt => integer().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  BoolColumn get notified => boolean().withDefault(const Constant(false))();
  BoolColumn get notifiedScheduled => boolean().withDefault(const Constant(false))();
  IntColumn get warningAt => integer().nullable()();
  BoolColumn get finalNotified => boolean().withDefault(const Constant(false))();
  BoolColumn get finalNotifiedScheduled => boolean().withDefault(const Constant(false))();
  IntColumn get duration => integer().nullable()();
  TextColumn get table => text()();

  // Base fields
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
