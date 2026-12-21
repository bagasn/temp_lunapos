import 'package:drift/drift.dart';

@DataClassName('PromoOrderLines')
class TablePromoOrderLine extends Table {
  @override
  String get tableName => 'promoOrderLines';

  TextColumn get id => text()();
  TextColumn get orderLineId => text()();
  TextColumn get promoId => text()();
  TextColumn get orderId => text()();
  TextColumn get promoName => text().nullable()();
  IntColumn get termType => integer().nullable()();
  IntColumn get rewardType => integer().nullable()();
  IntColumn get discountMode => integer().nullable()();
  RealColumn get discountValue => real().nullable()();
  TextColumn get productIdReward => text().nullable()();
  TextColumn get productName => text().nullable()();
  TextColumn get productVariantIdReward => text().nullable()();
  TextColumn get description => text().nullable()();
  RealColumn get qty => real().nullable()();
  RealColumn get totalPromoAmount => real().nullable()();
  TextColumn get relatedToVariant => text().nullable()();
  DateTimeColumn get createDateUtc => dateTime().nullable()();

  // Base fields
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
