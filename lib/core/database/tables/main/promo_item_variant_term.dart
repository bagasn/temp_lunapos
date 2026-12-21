import 'package:drift/drift.dart';

@DataClassName('PromoItemVariantTerms')
class TablePromoItemVariantTerm extends Table {
  @override
  String get tableName => 'promoItemVariantTerms';

  TextColumn get id => text()();
  IntColumn get tenantId => integer().nullable()();
  TextColumn get promoItemTermId => text().nullable()();
  TextColumn get productId => text().nullable()();
  TextColumn get productVariantId => text().nullable()();
  RealColumn get qty => real().nullable()();
  IntColumn get sortOrder => integer().nullable()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  // Base fields
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
