import 'package:drift/drift.dart';

@DataClassName('PromoItemRewards')
class TablePromoItemReward extends Table {
  @override
  String get tableName => 'promoItemRewards';

  TextColumn get id => text()();
  IntColumn get tenantId => integer().nullable()();
  TextColumn get promoId => text()();
  TextColumn get promoItemId => text()();
  TextColumn get productId => text().nullable()();
  IntColumn get sortOrder => integer().nullable()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  // Base fields
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
