import 'package:drift/drift.dart';

@DataClassName('OrderSplitPayments')
class TableOrderSplitPayment extends Table {
  @override
  String get tableName => 'orderSplitPayments';

  TextColumn get id => text()();
  TextColumn get orderId => text().nullable()();
  TextColumn get payerId => text().nullable()();
  TextColumn get payerName => text().nullable()();
  RealColumn get payableAmount => real().nullable()();
  RealColumn get paymentAmount => real().nullable()();
  RealColumn get changeAmount => real().nullable()();

  // Base fields
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
