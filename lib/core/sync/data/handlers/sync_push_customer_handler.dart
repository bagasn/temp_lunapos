import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:intl/intl.dart';
import 'package:pos/core/database/main_database.dart';
import 'package:pos/core/sync/data/datasources/sync_api_service.dart';
import 'package:pos/core/sync/data/models/payload/sync_push_payload.dart';

@lazySingleton
class SyncPushCustomerHandler {
  static const int _queryLimit = 50;
  static const int _updateChunkSize = 20;

  final SyncApiService _apiService;

  SyncPushCustomerHandler(this._apiService);

  Future<int> pushCustomers(
    MainDatabase db, {
    String? customerId,
    bool deletePosAddress = false,
  }) async {
    final query = db.select(db.tableCustomer)
      ..where((t) {
        final unsynced = t.isSync.isNull() | t.isSync.equals(false);
        if (customerId != null && customerId.isNotEmpty) {
          return t.id.equals(customerId) & unsynced;
        }
        return unsynced;
      })
      ..limit(_queryLimit);

    final customers = await query.get();
    if (customers.isEmpty) return 0;

    final customerIds = customers.map((c) => c.id).toList();
    final addresses =
        await (db.select(db.tableAddress)
              ..where((t) => t.customerId.isIn(customerIds))
              ..orderBy([(t) => OrderingTerm.asc(t.source)]))
            .get();

    final addressesByCustomer = <String, List<Addresses>>{};
    for (final addr in addresses) {
      addressesByCustomer.putIfAbsent(addr.customerId, () => []).add(addr);
    }

    final dateFormat = DateFormat('yyyy-MM-dd');
    final payloads = customers.map((c) {
      final customerAddresses = addressesByCustomer[c.id] ?? const <Addresses>[];
      final posAddress = customerAddresses
          .cast<Addresses?>()
          .firstWhere(
            (a) => a?.source?.toUpperCase() == 'POS',
            orElse: () => null,
          );

      final addressMap = <String, dynamic>{
        'AddressId': posAddress?.id,
        'Label': posAddress?.label,
        'Street1': posAddress?.street,
        'VillageId': posAddress?.villageId,
        'Village': posAddress?.village,
        'DistrictId': posAddress?.districtId,
        'District': posAddress?.district,
        'CityId': posAddress?.cityId,
        'City': posAddress?.city,
        'ProvinceId': posAddress?.provinceId,
        'StateProvince': posAddress?.province,
        'CountryId': posAddress?.countryId,
        'CountryName': posAddress?.countryName,
        'PostalCode': posAddress?.postalCode,
        'RecipientName': posAddress?.recipientName,
        'RecipientPhone': posAddress?.recipientPhone,
        'Source': posAddress?.source,
        'IsDeleted': deletePosAddress,
      };

      return <String, dynamic>{
        'customerId': c.id,
        'username': c.username,
        'firstName': c.firstName,
        'lastName': c.lastName,
        'displayName': c.displayName,
        'company': c.company,
        'phone': c.phone,
        'email': c.email,
        'gender': c.gender,
        'dateOfBirth': c.dateOfBirth != null
            ? dateFormat.format(c.dateOfBirth!)
            : null,
        'defaultSalesPriceLevelId': c.pricingCategoryId,
        'pricingCategoryId': c.pricingCategoryId,
        'address': jsonEncode(addressMap),
        'bankAccountId': c.bankAccountId,
        'bankId': c.bankId,
        'bankName': c.bankName,
        'bankAccountName': c.bankAccountName,
        'bankAccountNumber': c.bankAccountNumber,
        'note': c.note,
      };
    }).toList();

    await _apiService.pushSyncData(SyncPushPayload(customers: payloads));

    final now = DateTime.now();
    await db.transaction(() async {
      for (var i = 0; i < customerIds.length; i += _updateChunkSize) {
        final end = (i + _updateChunkSize < customerIds.length)
            ? i + _updateChunkSize
            : customerIds.length;
        final chunk = customerIds.sublist(i, end);
        await (db.update(db.tableCustomer)..where((t) => t.id.isIn(chunk)))
            .write(
              TableCustomerCompanion(
                isSync: const Value(true),
                syncDate: Value(now),
                updatedAt: Value(now),
              ),
            );
      }
    });

    return payloads.length;
  }
}
