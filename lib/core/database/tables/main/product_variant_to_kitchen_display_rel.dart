import 'package:drift/drift.dart';

@DataClassName('ProductVariantToKitchenDisplayRels')
@TableIndex(
  name: 'product_variant_to_kitchen_display_rels_product_variant_id',
  columns: {#productVariantId},
)
class TableProductVariantToKitchenDisplayRel extends Table {
  @override
  String get tableName => 'productVariantToKitchenDisplayRels';

  TextColumn get productId => text()();
  TextColumn get productVariantId => text()();
  TextColumn get kitchenDisplayId => text()();

  // Base fields
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {productId, productVariantId, kitchenDisplayId};
}
