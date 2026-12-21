import 'package:drift/drift.dart';

@DataClassName('OrderMergeds')
class TableOrderMerged extends Table {
  @override
  String get tableName => 'orderMergeds';

  TextColumn get orderId => text()();
  TextColumn get orderMergedIds => text()();

  // Base fields
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {orderId, orderMergedIds};
}
