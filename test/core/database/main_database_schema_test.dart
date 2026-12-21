import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/database/main_database.dart';

void main() {
  late MainDatabase db;

  setUp(() {
    db = MainDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('MainDatabase creates all 72 legacy-synced tables and expected indexes', () async {
    final snapshotFile = File('documents/legacy-sync/snapshots/main_schema.json');
    final snapshot = jsonDecode(snapshotFile.readAsStringSync()) as Map<String, dynamic>;
    final expectedTables = (snapshot['tables'] as Map<String, dynamic>).keys.toSet();

    final tableRows = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'",
        )
        .get();
    final actualTables = tableRows.map((r) => r.read<String>('name')).toSet();

    expect(actualTables.length, 72);
    expect(actualTables, equals(expectedTables));

    final indexRows = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'index' AND name NOT LIKE 'sqlite_autoindex_%'",
        )
        .get();
    final actualIndexes = indexRows.map((r) => r.read<String>('name')).toSet();

    expect(
      actualIndexes,
      containsAll(<String>[
        'combo_set_items_combo_set_menu_id',
        'product_variant_to_kitchen_display_rels_product_variant_id',
        'product_variant_to_printer_area_rels_product_variant_id',
        'table_managements_order_id',
        'table_managements_session_date',
        'table_managements_table_id',
        'table_managements_warning_at',
      ]),
    );
  });

  test('New tables and renamed tableManagements support insert and query', () async {
    await db.into(db.tableComboSetMenu).insert(
          TableComboSetMenuCompanion.insert(
            id: 'csm-1',
            name: const Value('Main Course'),
            selectionQty: const Value(1),
            required: const Value(true),
          ),
        );
    await db.into(db.tableComboSetItem).insert(
          TableComboSetItemCompanion.insert(
            id: 'csi-1',
            comboSetMenuId: 'csm-1',
            name: const Value('Nasi Goreng'),
            extraCharge: const Value(5000),
          ),
        );
    await db.into(db.tableKitchenDisplay).insert(
          TableKitchenDisplayCompanion.insert(
            id: 'kds-1',
            name: const Value('Hot Kitchen'),
            ipConfig: '192.168.1.50',
          ),
        );
    await db.into(db.tableOrderSplitPayment).insert(
          TableOrderSplitPaymentCompanion.insert(
            id: 'osp-1',
            orderId: const Value('order-1'),
            payerName: const Value('Alice'),
            payableAmount: const Value(50000),
            paymentAmount: const Value(50000),
            changeAmount: const Value(0),
          ),
        );
    await db.into(db.tablePromoOrderLine).insert(
          TablePromoOrderLineCompanion.insert(
            id: 'pol-1',
            orderLineId: 'ol-1',
            promoId: 'promo-1',
            orderId: 'order-1',
            promoName: const Value('Buy 1 Get 1'),
            totalPromoAmount: const Value(15000),
          ),
        );
    await db.into(db.tableTableManagement).insert(
          TableTableManagementCompanion.insert(
            id: 'tm-1',
            tableId: const Value('tbl-1'),
            orderId: const Value('order-1'),
            table: '{}',
          ),
        );

    final menu = await db.select(db.tableComboSetMenu).getSingle();
    final item = await db.select(db.tableComboSetItem).getSingle();
    final kds = await db.select(db.tableKitchenDisplay).getSingle();
    final split = await db.select(db.tableOrderSplitPayment).getSingle();
    final promoLine = await db.select(db.tablePromoOrderLine).getSingle();
    final tm = await db.select(db.tableTableManagement).getSingle();

    expect(menu.name, 'Main Course');
    expect(item.extraCharge, 5000);
    expect(kds.ipConfig, '192.168.1.50');
    expect(split.payerName, 'Alice');
    expect(promoLine.totalPromoAmount, 15000);
    expect(tm.isActive, isTrue);
  });
}
