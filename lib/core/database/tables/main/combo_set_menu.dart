import 'package:drift/drift.dart';

@DataClassName('ComboSetMenus')
class TableComboSetMenu extends Table {
  @override
  String get tableName => 'comboSetMenus';

  TextColumn get id => text()();
  TextColumn get productId => text().nullable()();
  TextColumn get productVariantId => text().nullable()();
  TextColumn get name => text().nullable()();
  RealColumn get selectionQty => real().nullable()();
  BoolColumn get required => boolean().nullable()();
  IntColumn get sortOrder => integer().nullable()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  // Base fields
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
