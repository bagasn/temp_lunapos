import 'package:drift/drift.dart';

@DataClassName('KitchenDisplays')
class TableKitchenDisplay extends Table {
  @override
  String get tableName => 'kitchenDisplays';

  TextColumn get id => text()();
  TextColumn get deviceId => text().nullable()();
  TextColumn get deviceIdKds => text().nullable()();
  TextColumn get name => text().nullable()();
  TextColumn get ipConfig => text()();
  TextColumn get auth => text().nullable()();

  // Base fields
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
