import 'package:drift/drift.dart';

@DataClassName('ProductVariantToPrinterAreaRels')
@TableIndex(
  name: 'product_variant_to_printer_area_rels_product_variant_id',
  columns: {#productVariantId},
)
class TableProductVariantToPrinterAreaRel extends Table {
  @override
  String get tableName => 'productVariantToPrinterAreaRels';

  TextColumn get productId => text()();
  TextColumn get productVariantId => text()();
  TextColumn get printerAreaId => text()();
  TextColumn get printerItemAreaId => text().nullable()();

  // Base fields
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {productId, productVariantId, printerAreaId};
}
