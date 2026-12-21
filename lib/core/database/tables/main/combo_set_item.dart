import 'package:drift/drift.dart';

@DataClassName('ComboSetItems')
@TableIndex(
  name: 'combo_set_items_combo_set_menu_id',
  columns: {#comboSetMenuId},
)
class TableComboSetItem extends Table {
  @override
  String get tableName => 'comboSetItems';

  TextColumn get id => text()();
  TextColumn get comboSetMenuId => text()();
  TextColumn get productId => text().nullable()();
  TextColumn get productVariantId => text().nullable()();
  TextColumn get name => text().nullable()();
  TextColumn get variantName => text().nullable()();
  RealColumn get extraCharge => real().nullable()();
  BoolColumn get hasMaxQty => boolean().nullable()();
  RealColumn get maxQty => real().nullable()();
  IntColumn get sortOrder => integer().nullable()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  // Base fields
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
