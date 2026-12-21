import 'package:drift/drift.dart';

@DataClassName('PromoItems')
class TablePromoItem extends Table {
  @override
  String get tableName => 'promoItems';

  TextColumn get id => text()();
  IntColumn get tenantId => integer().nullable()();
  TextColumn get promoId => text()();
  IntColumn get termType => integer().nullable()();
  IntColumn get rewardType => integer().nullable()();
  IntColumn get minimumPurchaseAmount => integer().nullable()();
  IntColumn get maximumDiscountAmount => integer().nullable()();
  BoolColumn get discountMode => boolean().nullable()();
  IntColumn get discountValue => integer().nullable()();
  TextColumn get operatorTerm => text().nullable()();
  TextColumn get operatorReward => text().nullable()();
  IntColumn get sortOrder => integer().nullable()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  // Base fields
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
