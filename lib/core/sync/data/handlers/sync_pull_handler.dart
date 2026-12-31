import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';
import 'package:pos/core/database/main_database.dart';
import 'package:pos/core/database/tables/main/printer_area.dart';
import 'package:pos/core/image_storage/product_image_sync_service.dart';
import 'package:pos/core/sync/data/datasources/sync_api_service.dart';
import 'package:pos/core/sync/data/models/payload/sync_payload.dart';
import 'package:pos/core/sync/data/models/response/initial_data_product_response.dart';
import 'package:pos/core/sync/data/models/response/initial_data_promo_response.dart';
import 'package:pos/core/sync/data/models/response/initial_data_response.dart'
    hide Table;
import 'package:pos/shared/utilities/log_util.dart';
import 'package:uuid/uuid.dart';

class SyncPullSummary extends Equatable {
  final bool wasFullSync;
  final DateTime? serverTime;
  final int pulledProductCount;
  final ProductImageSyncSummary imageSummary;

  const SyncPullSummary({
    required this.wasFullSync,
    this.serverTime,
    this.pulledProductCount = 0,
    this.imageSummary = const ProductImageSyncSummary(),
  });

  @override
  List<Object?> get props => [
    wasFullSync,
    serverTime,
    pulledProductCount,
    imageSummary,
  ];
}

@lazySingleton
class SyncPullHandler {
  static const int _batchChunkSize = 500;

  final SyncApiService _apiService;
  final ProductImageSyncService _imageSyncService;
  final Uuid _uuid;

  SyncPullHandler(
    this._apiService,
    this._imageSyncService,
  ) : _uuid = const Uuid();

  /// Executes pull sync against cloud endpoints and persists data into Drift.
  ///
  /// - When `force == false` and local `lastSyncTime != null` (Incremental Sync):
  ///   calls single endpoint `POST /pos/initial-data` with `serverTime = lastSyncTime`
  ///   and performs delta upserts without deleting untouched local records.
  /// - When `force == true` OR local `lastSyncTime == null` (Full Sync):
  ///   calls 3 endpoints in parallel (`POST /pos/initial-data/v2`,
  ///   `/pos/initial-data/product`, `/pos/initial-data/promo`) with
  ///   `serverTime = null` and applies full soft/hard delete before upsert.
  Future<SyncPullSummary> executePull(
    MainDatabase db, {
    required bool force,
    void Function()? onDownloadingImages,
  }) async {
    final existingSetting = await (db.select(
      db.tableOutletSetting,
    )..where((t) => t.id.equals(1))).getSingleOrNull();
    final lastSyncTime = existingSetting?.lastSyncTime;

    final effectiveForce = force || lastSyncTime == null;

    InitialDataResponse coreData;
    InitialDataProductResponse? productData;
    InitialDataPromoResponse? promoData;

    if (effectiveForce) {
      const payload = SyncPayload(serverTime: null);
      final coreFuture = _apiService.getInitialDataV2(payload);
      final productFuture = _apiService.getInitialProduct(payload);
      final promoFuture = _apiService.getInitialPromo(payload);

      await Future.wait([
        coreFuture,
        productFuture,
        promoFuture,
      ], eagerError: true);

      coreData = await coreFuture;
      productData = await productFuture;
      promoData = await promoFuture;
    } else {
      final payload = SyncPayload(
        serverTime: lastSyncTime.toUtc().toIso8601String(),
      );
      final v1Response = await _apiService.getInitialDataV1(payload);
      coreData = v1Response.toCoreResponse();
      productData = v1Response.toProductResponseOrNull();
      promoData = v1Response.toPromoResponseOrNull();
    }

    final parsedServerTime = coreData.serverTime != null
        ? DateTime.tryParse(coreData.serverTime!)
        : null;

    await db.transaction(() async {
      await _persistCoreData(
        db,
        coreData,
        serverTime: parsedServerTime,
        isFullSync: effectiveForce,
      );

      if (productData != null) {
        await _persistProductData(db, productData, isFullSync: effectiveForce);
      }

      if (promoData != null) {
        await _persistPromoData(db, promoData, isFullSync: effectiveForce);
      }
    });

    await _ensureDefaultPrinterAreas(db);

    // Collect product images after DB transaction commits (never hold DB lock
    // during network downloads).
    final pulledProducts = productData?.products ?? const <Product>[];
    final activeImages = <String, String>{};
    final deletedProductIds = <String>[];

    for (final product in pulledProducts) {
      if (product.deleted == true) {
        deletedProductIds.add(product.id);
      } else {
        final url = product.pictureUrl?.trim();
        if (url != null && url.isNotEmpty) {
          activeImages[product.id] = url;
        }
      }
    }

    ProductImageSyncSummary imageSummary = const ProductImageSyncSummary();
    if (activeImages.isNotEmpty || deletedProductIds.isNotEmpty) {
      if (effectiveForce) {
        onDownloadingImages?.call();
        imageSummary = await _imageSyncService.syncProductImages(
          activeProductImages: activeImages,
          deletedProductIds: deletedProductIds,
          forceRefresh: false,
        );
      } else {
        unawaited(
          _imageSyncService.syncProductImages(
            activeProductImages: activeImages,
            deletedProductIds: deletedProductIds,
            forceRefresh: false,
          ),
        );
      }
    }

    return SyncPullSummary(
      wasFullSync: effectiveForce,
      serverTime: parsedServerTime ?? lastSyncTime,
      pulledProductCount: pulledProducts.length,
      imageSummary: imageSummary,
    );
  }

  Future<void> _persistCoreData(
    MainDatabase db,
    InitialDataResponse data, {
    required DateTime? serverTime,
    required bool isFullSync,
  }) async {
    final now = DateTime.now();

    // 1. Outlet Setting (preserve local preferences when row already exists)
    final s = data.outletSetting;
    if (s != null || serverTime != null) {
      final existing = await (db.select(
        db.tableOutletSetting,
      )..where((t) => t.id.equals(1))).getSingleOrNull();

      final pinPoint = s?.outletAddress != null
          ? jsonEncode({
              'longitude': s!.outletAddress?.longitude,
              'latitude': s.outletAddress?.latitude,
            })
          : null;

      final outletPictureUrl =
          s?.outletPicture?.largeUrl ?? s?.outletPicture?.fileUrl;

      final updateCompanion = TableOutletSettingCompanion(
        name: s?.name != null ? Value(s!.name) : const Value.absent(),
        defaultSalesTaxId: s != null
            ? Value(s.defaultSalesTaxId)
            : const Value.absent(),
        serviceCharged: s != null
            ? Value(s.serviceCharged)
            : const Value.absent(),
        serviceChargeRate: s?.serviceChargeRate != null
            ? Value(s!.serviceChargeRate!.toDouble())
            : const Value.absent(),
        serviceChargeTaxId: s != null
            ? Value(s.serviceChargeTaxId)
            : const Value.absent(),
        serviceChargeTaxRate: s?.serviceChargeTaxRate != null
            ? Value(s!.serviceChargeTaxRate!.toDouble())
            : const Value.absent(),
        serviceChargeBeforeDiscount: s != null
            ? Value(s.serviceChargeBeforeDiscount)
            : const Value.absent(),
        taxed: s != null ? Value(s.taxed) : const Value.absent(),
        taxInclusive: s != null ? Value(s.taxInclusive) : const Value.absent(),
        taxOnDiscount: s?.taxOnDiscount != null
            ? Value(s!.taxOnDiscount!)
            : const Value.absent(),
        isSuspended: s?.isSuspended != null
            ? Value(s!.isSuspended!)
            : const Value.absent(),
        address: s != null ? Value(s.address) : const Value.absent(),
        pinPoint: pinPoint != null ? Value(pinPoint) : const Value.absent(),
        email: s != null ? Value(s.email) : const Value.absent(),
        phone: s != null ? Value(s.phone) : const Value.absent(),
        fax: s != null ? Value(s.fax) : const Value.absent(),
        facebook: s != null ? Value(s.facebook) : const Value.absent(),
        instagram: s != null ? Value(s.instagram) : const Value.absent(),
        twitter: s != null ? Value(s.twitter) : const Value.absent(),
        website: s != null ? Value(s.website) : const Value.absent(),
        billNotes: s != null ? Value(s.note) : const Value.absent(),
        closingTime: s != null ? Value(s.closingTime) : const Value.absent(),
        pictureUrl: s != null ? Value(s.pictureUrl) : const Value.absent(),
        outletPictureUrl: outletPictureUrl != null
            ? Value(outletPictureUrl)
            : const Value.absent(),
        allowCustomPriceOrDiscount: s?.allowCustomPriceOrDiscount != null
            ? Value(s!.allowCustomPriceOrDiscount!)
            : const Value.absent(),
        defaultWarehouseId: s != null
            ? Value(s.defaultWarehouseId)
            : const Value.absent(),
        currency: s?.currency != null
            ? Value(s!.currency)
            : const Value.absent(),
        defaultSalesTypeId: s?.defaultSalesTypeId != null
            ? Value(s!.defaultSalesTypeId)
            : const Value.absent(),
        subscriptionDueDateUtc: s?.subscriptionDueDateUtc != null
            ? Value(DateTime.tryParse(s!.subscriptionDueDateUtc!))
            : const Value.absent(),
        lastSyncTime: serverTime != null
            ? Value(serverTime)
            : const Value.absent(),
        updatedAt: Value(now),
      );

      if (existing == null) {
        await db.into(db.tableOutletSetting).insert(
          updateCompanion.copyWith(
            id: const Value(1),
            lastLoginUser: const Value(''),
            lastLoginUserId: const Value(''),
            serviceChargeTax: const Value(''),
            createdAt: Value(now),
          ),
          mode: InsertMode.insertOrReplace,
        );
      } else {
        await (db.update(
          db.tableOutletSetting,
        )..where((t) => t.id.equals(1))).write(updateCompanion);
      }
    }

    // 2. Taxes
    final taxes = data.taxes;
    if (taxes != null) {
      if (isFullSync) {
        await db.update(db.tableTax).write(const TableTaxCompanion(deleted: Value(true)));
      }
      await _insertInChunks(
        db,
        db.tableTax,
        taxes
            .map(
              (t) => TableTaxCompanion(
                id: Value(t.id),
                code: Value(t.code),
                name: Value(t.name),
                rate: Value(t.rate?.toDouble()),
                deleted: Value(t.deleted ?? false),
                products: const Value('[]'),
                updatedAt: Value(now),
              ),
            )
            .toList(),
      );
    }

    // 3. Users
    final users = data.users;
    if (users != null) {
      if (isFullSync) {
        await db.update(db.tableUser).write(const TableUserCompanion(deleted: Value(true)));
      }
      await _insertInChunks(
        db,
        db.tableUser,
        users
            .map(
              (u) => TableUserCompanion(
                id: Value(u.id),
                firstName: Value(u.firstName),
                lastName: Value(u.lastName),
                fullName: Value(u.fullName),
                pinNumber: Value(u.pinNumber),
                pictureUrl: Value(u.pictureUrl),
                deleted: Value(u.deleted ?? false),
                permissionPay: Value(u.permissionPay ?? false),
                permissionEdit: Value(u.permissionEdit ?? false),
                permissionVoidOrder: Value(u.permissionVoidOrder ?? false),
                permissionVoidItem: Value(u.permissionVoidItem ?? false),
                permissionDiscount: Value(u.permissionDiscount ?? false),
                permissionReport: Value(u.permissionReport ?? false),
                permissionCustomPrice: Value(u.permissionCustomPrice ?? false),
                permissionAdmin: Value(u.permissionAdmin ?? false),
                permissionCustomItem: Value(u.permissionCustomItem ?? false),
                permissionPrintBill: Value(u.permissionPrintBill ?? false),
                permissionSeeAllUserTransactions: Value(
                  u.permissionSeeAllUserTransactions ?? false,
                ),
                updatedAt: Value(now),
              ),
            )
            .toList(),
      );
    }

    // 4. Areas
    final areas = data.areas;
    if (areas != null) {
      if (isFullSync) {
        await db.update(db.tableArea).write(const TableAreaCompanion(deleted: Value(true)));
      }
      await _insertInChunks(
        db,
        db.tableArea,
        areas
            .map(
              (a) => TableAreaCompanion(
                id: Value(a.id),
                name: Value(a.name),
                absisMaximumGrid: Value(a.absisMaximumGrid),
                ordinatMaximumGrid: Value(a.ordinatMaximumGrid),
                sortOrder: Value(a.sortOrder),
                deleted: Value(a.deleted ?? false),
                availableForAllPosUsers: Value(a.availableForAllPosUsers),
                tables: const Value('[]'),
                updatedAt: Value(now),
              ),
            )
            .toList(),
      );
    }

    // 5. Area -> User relations (hard delete on full sync)
    final areaToUsers = data.areaToUsers;
    if (areaToUsers != null) {
      if (isFullSync) {
        await db.delete(db.tableAreaToUserRel).go();
      }
      await _insertInChunks(
        db,
        db.tableAreaToUserRel,
        areaToUsers
            .map(
              (rel) => TableAreaToUserRelCompanion(
                posAreaId: Value(rel.posAreaId),
                userId: Value(rel.userId),
                sortOrder: Value(rel.sortOrder),
                updatedAt: Value(now),
              ),
            )
            .toList(),
      );
    }

    // 6. Tables
    final tables = data.tables;
    if (tables != null) {
      if (isFullSync) {
        await db.update(db.tableTable).write(const TableTableCompanion(deleted: Value(true)));
      }
      await _insertInChunks(
        db,
        db.tableTable,
        tables
            .map(
              (t) => TableTableCompanion(
                id: Value(t.id),
                name: Value(t.name),
                absisStartingGrid: Value(t.absisStartingGrid),
                ordinatStartingGrid: Value(t.ordinatStartingGrid),
                absisAmountOfGrid: Value(t.absisAmountOfGrid),
                ordinatAmountOfGrid: Value(t.ordinatAmountOfGrid),
                areaId: Value(t.areaId ?? ''),
                tableType: Value(t.tableType ?? ''),
                deleted: Value(t.deleted ?? false),
                hasMaxOrderDuration: Value(t.hasMaxOrderDuration ?? false),
                maxOrderDurationMinutes: Value(t.maxOrderDurationMinutes),
                hasMinOrderAmount: Value(t.hasMinOrderAmount ?? false),
                minOrderAmount: Value(t.minOrderAmount?.toDouble()),
                minOrderAmountType: Value(t.minOrderAmountType),
                area: const Value('{}'),
                order: const Value('{}'),
                session: const Value('{}'),
                updatedAt: Value(now),
              ),
            )
            .toList(),
      );
    }

    // 7. Sales Types
    final salesTypes = data.salesTypes;
    if (salesTypes != null) {
      if (isFullSync) {
        await db.update(db.tableSalesType).write(
          const TableSalesTypeCompanion(deleted: Value(true)),
        );
      }
      await _insertInChunks(
        db,
        db.tableSalesType,
        salesTypes
            .map(
              (st) => TableSalesTypeCompanion(
                id: Value(st.id),
                name: Value(st.name),
                isMaster: Value(st.isMaster ?? false),
                serviceCharged: Value(st.serviceCharged ?? false),
                taxed: Value(st.taxed ?? false),
                deleted: Value(st.deleted ?? false),
                priceLevelId: Value(st.priceLevelId),
                updatedAt: Value(now),
              ),
            )
            .toList(),
      );
    }

    // 8. Discounts
    final discounts = data.discounts;
    if (discounts != null) {
      if (isFullSync) {
        await db.update(db.tableDiscount).write(
          const TableDiscountCompanion(deleted: Value(true)),
        );
      }
      await _insertInChunks(
        db,
        db.tableDiscount,
        discounts
            .map(
              (d) => TableDiscountCompanion(
                id: Value(d.id),
                name: Value(d.name),
                discountMode: Value(d.discountMode),
                discountValue: Value(d.discountValue?.toDouble()),
                minimumPurchaseAmount: Value(
                  d.minimumPurchaseAmount?.toDouble(),
                ),
                maximumDiscountAmount: Value(
                  d.maximumDiscountAmount?.toDouble(),
                ),
                deleted: Value(d.deleted ?? false),
                updatedAt: Value(now),
              ),
            )
            .toList(),
      );
    }

    // 9. Payment Methods
    final paymentMethods = data.paymentMethods;
    if (paymentMethods != null) {
      if (isFullSync) {
        await db.update(db.tablePaymentMethod).write(
          const TablePaymentMethodCompanion(deleted: Value(true)),
        );
      }
      await _insertInChunks(
        db,
        db.tablePaymentMethod,
        paymentMethods
            .map(
              (pm) => TablePaymentMethodCompanion(
                paymentMethodId: Value(pm.paymentMethodId),
                paymentMethodName: Value(pm.paymentMethodName),
                paymentMethodType: Value(pm.paymentMethodType),
                paymentAccountId: Value(pm.paymentAccountId),
                isDefaultCash: Value(pm.isDefaultCash),
                sortOrder: Value(pm.sortOrder),
                deleted: Value(pm.deleted ?? false),
                updatedAt: Value(now),
              ),
            )
            .toList(),
      );
    }

    // 10. Customers & Addresses (never softDeleteAll per legacy spec)
    final customers = data.customers;
    if (customers != null && customers.isNotEmpty) {
      final customerCompanions = <TableCustomerCompanion>[];
      final addressCompanions = <TableAddressCompanion>[];

      for (final c in customers) {
        customerCompanions.add(
          TableCustomerCompanion(
            id: Value(c.id),
            username: Value(c.username),
            displayName: Value(c.displayName),
            firstName: Value(c.firstName),
            lastName: Value(c.lastName),
            company: Value(c.company),
            phone: Value(c.phone),
            email: Value(c.email),
            gender: Value(c.gender),
            dateOfBirth: Value(
              c.dateOfBirth != null ? DateTime.tryParse(c.dateOfBirth!) : null,
            ),
            address: const Value(null),
            deleted: Value(c.isDeleted ?? false),
            isSync: const Value(true),
            syncDate: Value(now),
            bankAccountId: Value(c.bankAccountId),
            bankId: Value(c.bankId),
            bankName: Value(c.bankName),
            bankAccountNumber: Value(c.bankAccountNumber),
            bankAccountName: Value(c.bankAccountName),
            pricingCategoryId: Value(c.defaultSalesPriceLevelId),
            note: Value(c.note),
            updatedAt: Value(now),
          ),
        );

        final rawAddress = c.address;
        if (rawAddress != null && rawAddress.isNotEmpty) {
          dynamic decoded;
          try {
            decoded = jsonDecode(rawAddress);
          } catch (_) {
            // Non-JSON legacy address string; skip structured address mapping.
          }
          if (decoded is List) {
            for (final item in decoded) {
              if (item is Map<String, dynamic>) {
                addressCompanions.add(_mapAddressCompanion(item, c.id, now));
              }
            }
          } else if (decoded is Map<String, dynamic>) {
            addressCompanions.add(_mapAddressCompanion(decoded, c.id, now));
          }
        }
      }

      await _insertInChunks(db, db.tableCustomer, customerCompanions);
      if (addressCompanions.isNotEmpty) {
        await _insertInChunks(db, db.tableAddress, addressCompanions);
      }
    }
  }

  TableAddressCompanion _mapAddressCompanion(
    Map<String, dynamic> map,
    String customerId,
    DateTime now,
  ) {
    final rawId = map['AddressId'] as String?;
    final id = (rawId != null && rawId.isNotEmpty) ? rawId : _uuid.v4();
    final street = map['Street1'] as String?;
    final city = map['City'] as String?;
    final province = map['StateProvince'] as String?;
    final postalCode = map['PostalCode'] as String?;

    final hasLocalRegion =
        (street != null && street.isNotEmpty) ||
        (city != null && city.isNotEmpty) ||
        (province != null && province.isNotEmpty) ||
        (postalCode != null && postalCode.isNotEmpty);

    return TableAddressCompanion(
      id: Value(id),
      customerId: Value(customerId),
      label: Value(map['Label'] as String?),
      address: Value(map['Address'] as String?),
      street: Value(street),
      villageId: Value((map['VillageId'] as num?)?.toInt()),
      village: Value(map['Village'] as String?),
      districtId: Value((map['DistrictId'] as num?)?.toInt()),
      district: Value(map['District'] as String?),
      cityId: Value((map['CityId'] as num?)?.toInt()),
      city: Value(city),
      provinceId: Value((map['ProvinceId'] as num?)?.toInt()),
      province: Value(province),
      countryId: Value(
        (map['CountryId'] as String?) ?? (hasLocalRegion ? 'id' : null),
      ),
      countryName: Value(
        (map['CountryName'] as String?) ??
            (hasLocalRegion ? 'Indonesia' : null),
      ),
      postalCode: Value(postalCode),
      recipientName: Value(map['RecipientName'] as String?),
      recipientPhone: Value(map['RecipientPhone'] as String?),
      source: Value(
        (map['DataSource'] as String?) ?? (map['Source'] as String?),
      ),
      updatedAt: Value(now),
    );
  }

  Future<void> _persistProductData(
    MainDatabase db,
    InitialDataProductResponse data, {
    required bool isFullSync,
  }) async {
    final now = DateTime.now();

    // 1. Price Levels
    final priceLevels = data.priceLevels;
    if (priceLevels != null) {
      if (isFullSync) {
        await db.delete(db.tablePriceLevel).go();
      }
      await _insertInChunks(
        db,
        db.tablePriceLevel,
        priceLevels
            .map(
              (pl) => TablePriceLevelCompanion(
                id: Value(pl.id),
                name: Value(pl.name),
                isMaster: Value(pl.isMaster),
                updatedAt: Value(now),
              ),
            )
            .toList(),
      );
    }

    // 2. Price Level Items
    final priceLevelItems = data.priceLevelItems;
    if (priceLevelItems != null) {
      if (isFullSync) {
        await db.update(db.tablePriceLevelPriceList).write(
          const TablePriceLevelPriceListCompanion(deleted: Value(true)),
        );
      }
      await _insertInChunks(
        db,
        db.tablePriceLevelPriceList,
        priceLevelItems
            .map(
              (pli) => TablePriceLevelPriceListCompanion(
                productId: Value(pli.productId),
                productVariantId: Value(pli.productVariantId),
                priceLevelId: Value(pli.priceLevelId),
                priceLevelName: Value(pli.priceLevelName),
                price: Value(pli.price?.toDouble()),
                isMaster: Value(pli.isMaster),
                deleted: Value(pli.deleted ?? false),
                updatedAt: Value(now),
              ),
            )
            .toList(),
      );
    }

    // 3. Categories
    final categories = data.categories;
    if (categories != null) {
      if (isFullSync) {
        await db.update(db.tableCategory).write(
          const TableCategoryCompanion(deleted: Value(true)),
        );
      }
      await _insertInChunks(
        db,
        db.tableCategory,
        categories
            .map(
              (c) => TableCategoryCompanion(
                id: Value(c.id),
                name: Value(c.name),
                sortOrder: Value(c.sortOrder),
                deleted: Value(c.deleted ?? false),
                isCustom: Value(c.isCustom ?? false),
                startDate: Value(
                  c.startDate != null ? DateTime.tryParse(c.startDate!) : null,
                ),
                startTime: Value(c.startTime),
                endDate: Value(
                  c.endDate != null ? DateTime.tryParse(c.endDate!) : null,
                ),
                endTime: Value(c.endTime),
                monday: Value(c.monday ?? false),
                tuesday: Value(c.tuesday ?? false),
                wednesday: Value(c.wednesday ?? false),
                thursday: Value(c.thursday ?? false),
                friday: Value(c.friday ?? false),
                saturday: Value(c.saturday ?? false),
                sunday: Value(c.sunday ?? false),
                products: const Value('[]'),
                updatedAt: Value(now),
              ),
            )
            .toList(),
      );
    }

    // 4. Modifiers
    final modifiers = data.modifiers;
    if (modifiers != null) {
      if (isFullSync) {
        await db.update(db.tableModifier).write(
          const TableModifierCompanion(deleted: Value(true)),
        );
      }
      await _insertInChunks(
        db,
        db.tableModifier,
        modifiers
            .map(
              (m) => TableModifierCompanion(
                id: Value(m.id),
                name: Value(m.name),
                required: Value(m.required),
                allowMultiple: Value(m.allowMultiple),
                maximumAllowed: Value(m.maximumAllowed?.toInt()),
                haveMaximumItemAllowed: Value(m.haveMaximumItemAllowed),
                maximumItemAllowed: Value(m.maximumItemAllowed?.toInt()),
                sortOrder: const Value(0.0),
                deleted: Value(m.deleted ?? false),
                items: const Value('[]'),
                products: const Value('[]'),
                updatedAt: Value(now),
              ),
            )
            .toList(),
      );
    }

    // 5. Modifier Items
    final modifierItems = data.modifierItems;
    if (modifierItems != null) {
      if (isFullSync) {
        await db.update(db.tableModifierItem).write(
          const TableModifierItemCompanion(deleted: Value(true)),
        );
      }
      await _insertInChunks(
        db,
        db.tableModifierItem,
        modifierItems
            .map(
              (mi) => TableModifierItemCompanion(
                id: Value(mi.id),
                modifierId: Value(mi.modifierId),
                name: Value(mi.name),
                productId: Value(mi.productId),
                productVariantId: Value(mi.productVariantId),
                useCustomPrice: Value(mi.useCustomPrice),
                price: Value(mi.price?.toDouble()),
                sortOrder: Value(mi.sortOrder),
                deleted: const Value(false),
                modifier: const Value('{}'),
                product: const Value('{}'),
                productVariant: const Value('{}'),
                prices: const Value('[]'),
                updatedAt: Value(now),
              ),
            )
            .toList(),
      );
    }

    // 6. Products
    final products = data.products;
    if (products != null) {
      if (isFullSync) {
        await db.update(db.tableProduct).write(
          const TableProductCompanion(deleted: Value(true)),
        );
      }
      await _insertInChunks(
        db,
        db.tableProduct,
        products
            .map(
              (p) => TableProductCompanion(
                id: Value(p.id),
                sku: Value(p.sku),
                name: Value(p.name),
                detailDescription: Value(p.detailDescription),
                serviceCharged: Value(p.serviceCharged),
                salesTaxId: Value(p.salesTaxId),
                unitPrice: Value(p.unitPrice?.toDouble()),
                uom: Value(p.uom),
                modifierCount: Value(p.modifierCount),
                hasVariants: Value(p.hasVariants),
                variantCount: Value(p.variantCount),
                variantAttribute1: Value(p.variantAttribute1),
                variantAttribute2: Value(p.variantAttribute2),
                variantAttribute3: Value(p.variantAttribute3),
                masterVariantId: Value(p.masterVariantId),
                pictureUrl: Value(p.pictureUrl),
                categoryId: Value(p.categoryId),
                isPrintLabel: Value(p.isPrintLabel ?? false),
                productType: Value(p.productType),
                availableForAllPosUsers: Value(p.availableForAllPosUsers),
                isDiscountDisabled: Value(p.isDiscountDisabled),
                deleted: Value(p.deleted ?? false),
                salesTax: const Value('{}'),
                categories: const Value('[]'),
                modifiers: const Value('[]'),
                productVariants: const Value('[]'),
                printerArea: const Value('{}'),
                printerItemArea: const Value('{}'),
                priceTiers: const Value('[]'),
                updatedAt: Value(now),
              ),
            )
            .toList(),
      );
    }

    // 7. Product Variants
    final variants = data.variants;
    if (variants != null) {
      if (isFullSync) {
        await db.update(db.tableProductVariant).write(
          const TableProductVariantCompanion(deleted: Value(true)),
        );
      }
      await _insertInChunks(
        db,
        db.tableProductVariant,
        variants
            .map(
              (v) => TableProductVariantCompanion(
                id: Value(v.id),
                productId: Value(v.productId),
                sku: Value(v.sku),
                name: Value(v.name),
                variantName: Value(v.variantName),
                unitPrice: Value(v.unitPrice?.toDouble()),
                isMaster: Value(v.isMaster),
                attribute1Value: Value(v.attribute1Value),
                attribute2Value: Value(v.attribute2Value),
                attribute3Value: Value(v.attribute3Value),
                sortOrder: Value(v.sortOrder),
                isOutOfStock: Value(v.isOutOfStock ?? false),
                isPrintLabel: Value(v.isPrintLabel ?? false),
                deleted: Value(v.deleted ?? false),
                product: const Value('{}'),
                prices: const Value('[]'),
                updatedAt: Value(now),
              ),
            )
            .toList(),
      );
    }

    // 8. Product -> Category Relations
    final productToCategories = data.productToCategories;
    if (productToCategories != null) {
      if (isFullSync) {
        await db.delete(db.tableProductCategoryRelation).go();
      }
      await _insertInChunks(
        db,
        db.tableProductCategoryRelation,
        productToCategories
            .map(
              (rel) => TableProductCategoryRelationCompanion(
                productId: Value(rel.productId),
                categoryId: Value(rel.categoryId),
                deleted: Value(rel.deleted ?? false),
                product: const Value('{}'),
                category: const Value('{}'),
                updatedAt: Value(now),
              ),
            )
            .toList(),
      );
    }

    // 9. Product -> User Relations
    final productToUsers = data.productToUsers;
    if (productToUsers != null) {
      if (isFullSync) {
        await db.delete(db.tableproductToUserRel).go();
      }
      await _insertInChunks(
        db,
        db.tableproductToUserRel,
        productToUsers
            .map(
              (rel) => TableproductToUserRelCompanion(
                productId: Value(rel.productId),
                userId: Value(rel.userId),
                updatedAt: Value(now),
              ),
            )
            .toList(),
      );
    }

    // 10. Product -> Modifier Relations
    final productToModifiers = data.productToModifiers;
    if (productToModifiers != null) {
      if (isFullSync) {
        await db.delete(db.tableProductModifierRelation).go();
      }
      await _insertInChunks(
        db,
        db.tableProductModifierRelation,
        productToModifiers
            .map(
              (rel) => TableProductModifierRelationCompanion(
                productId: Value(rel.productId),
                modifierId: Value(rel.modifierId),
                sortOrder: Value(rel.sortOrder),
                deleted: Value(rel.deleted ?? false),
                product: const Value('{}'),
                modifier: const Value('{}'),
                updatedAt: Value(now),
              ),
            )
            .toList(),
      );
    }

    // 11. Price Lists
    final priceList = data.priceList;
    if (priceList != null) {
      if (isFullSync) {
        await db.update(db.tableProductPricelist).write(
          const TableProductPricelistCompanion(deleted: Value(true)),
        );
      }
      await _insertInChunks(
        db,
        db.tableProductPricelist,
        priceList
            .map(
              (pl) => TableProductPricelistCompanion(
                productId: Value(pl.productId),
                productVariantId: Value(pl.productVariantId),
                salesTypeId: Value(pl.salesTypeId),
                salesTypeName: Value(pl.salesTypeName),
                description: Value(pl.description),
                priceLevelId: Value(pl.priceLevelId),
                price: Value(pl.price?.toDouble()),
                isMaster: Value(pl.isMaster),
                deleted: Value(pl.deleted ?? false),
                updatedAt: Value(now),
              ),
            )
            .toList(),
      );
    }

    // 12. Employees
    final employees = data.employees;
    if (employees != null && employees.isNotEmpty) {
      if (isFullSync) {
        await db.delete(db.tableEmployee).go();
      }
      await _insertInChunks(
        db,
        db.tableEmployee,
        employees
            .map(
              (e) => TableEmployeeCompanion(
                id: Value(e.employeeId),
                name: Value(e.employeeName),
                updatedAt: Value(now),
              ),
            )
            .toList(),
      );
    }

    // 13. Commission Product -> Employee Relations
    final commRels = data.commisionProductToEmployeeRels;
    if (commRels != null && commRels.isNotEmpty) {
      if (isFullSync) {
        await db.delete(db.tableEmployeeToProductCommissionRelation).go();
      }
      await _insertInChunks(
        db,
        db.tableEmployeeToProductCommissionRelation,
        commRels
            .map(
              (rel) => TableEmployeeToProductCommissionRelationCompanion(
                id: Value(_uuid.v4()),
                productId: Value(rel.productId),
                employeeId: Value(rel.employeeId),
                updatedAt: Value(now),
              ),
            )
            .toList(),
      );
    }

    // 14. Product Tiered Prices
    final tieredPrices = data.productTieredPrices;
    if (tieredPrices != null) {
      if (isFullSync) {
        await db.update(db.tablePriceTier).write(
          const TablePriceTierCompanion(deleted: Value(true)),
        );
      }
      await _insertInChunks(
        db,
        db.tablePriceTier,
        tieredPrices
            .map(
              (pt) => TablePriceTierCompanion(
                id: Value(pt.id),
                productId: Value(pt.productId),
                name: Value(pt.name),
                minimumQty: Value(pt.minimumQty?.toDouble()),
                price: Value(pt.price?.toDouble()),
                sortOrder: Value(pt.sortOrder),
                deleted: const Value(false),
                updatedAt: Value(now),
              ),
            )
            .toList(),
      );
    }

    // 15. Combo Set Slots (comboSetMenus)
    final comboSetSlots = data.comboSetSlots;
    if (comboSetSlots != null) {
      if (isFullSync) {
        await db.update(db.tableComboSetMenu).write(
          const TableComboSetMenuCompanion(deleted: Value(true)),
        );
      }
      await _insertInChunks(
        db,
        db.tableComboSetMenu,
        comboSetSlots
            .map(
              (slot) => TableComboSetMenuCompanion(
                id: Value(slot.id),
                productId: Value(slot.productId),
                productVariantId: Value(slot.productVariantId),
                name: Value(slot.name),
                selectionQty: Value(slot.selectionQty?.toDouble()),
                required: Value(slot.required),
                sortOrder: Value(slot.sortOrder),
                deleted: Value(slot.deleted ?? false),
                updatedAt: Value(now),
              ),
            )
            .toList(),
      );
    }

    // 16. Combo Set Slot Items (comboSetItems)
    final comboSetSlotItems = data.comboSetSlotItems;
    if (comboSetSlotItems != null && comboSetSlotItems.isNotEmpty) {
      if (isFullSync) {
        await db.update(db.tableComboSetItem).write(
          const TableComboSetItemCompanion(deleted: Value(true)),
        );
      }
      await _insertInChunks(
        db,
        db.tableComboSetItem,
        comboSetSlotItems
            .map(
              (item) => TableComboSetItemCompanion(
                id: Value(item.id),
                comboSetMenuId: Value(
                  item.productComboSetSlotId ?? item.comboSetMenuId ?? '',
                ),
                productId: Value(item.productId),
                productVariantId: Value(item.productVariantId),
                name: Value(item.name),
                variantName: Value(item.variantName),
                extraCharge: Value(item.extraCharge?.toDouble()),
                hasMaxQty: Value(item.maxQty != null),
                maxQty: Value(item.maxQty?.toDouble()),
                sortOrder: Value(item.sortOrder),
                deleted: Value(item.deleted ?? false),
                updatedAt: Value(now),
              ),
            )
            .toList(),
      );
    }
  }

  Future<void> _persistPromoData(
    MainDatabase db,
    InitialDataPromoResponse data, {
    required bool isFullSync,
  }) async {
    final now = DateTime.now();

    // 1. Promos
    final promos = data.promos;
    if (promos != null) {
      if (isFullSync) {
        await db.update(db.tablePromo).write(
          const TablePromoCompanion(deleted: Value(true)),
        );
      }
      await _insertInChunks(
        db,
        db.tablePromo,
        promos
            .map(
              (p) => TablePromoCompanion(
                id: Value(p.id),
                name: Value(p.name),
                type: Value(p.type),
                promoType: Value(p.promoType ?? p.type),
                appliesMultiple: Value(p.appliesMultiple),
                isMultiple: Value(p.isMultiple ?? p.appliesMultiple),
                canBeCombined: Value(p.canBeCombined),
                itsCombined: Value(p.itsCombined ?? p.canBeCombined),
                allPromoCombined: Value(p.allPromoCombined),
                promoActivate: Value(p.promoActivate),
                startDateTime: Value(
                  p.startDateTime != null
                      ? DateTime.tryParse(p.startDateTime!)
                      : null,
                ),
                endDateTime: Value(
                  p.endDateTime != null
                      ? DateTime.tryParse(p.endDateTime!)
                      : null,
                ),
                startDate: Value(
                  p.startDate != null ? DateTime.tryParse(p.startDate!) : null,
                ),
                endDate: Value(
                  p.endDate != null ? DateTime.tryParse(p.endDate!) : null,
                ),
                startDateString: Value(p.startDateString),
                endDateString: Value(p.endDateString),
                useTimespan: Value(p.useTimespan),
                useTime: Value(p.useTime ?? p.useTimespan),
                isFullDay: Value(p.isFullDay),
                startTime: Value(p.startTime),
                endTime: Value(p.endTime),
                monday: Value(p.monday),
                tuesday: Value(p.tuesday),
                wednesday: Value(p.wednesday),
                thursday: Value(p.thursday),
                friday: Value(p.friday),
                saturday: Value(p.saturday),
                sunday: Value(p.sunday),
                allOutlets: Value(p.allOutlets),
                allSalesType: Value(p.allSalesType),
                allPaymentMethod: Value(p.allPayment),
                allPayment: Value(p.allPayment),
                inactive: Value(p.isInactive),
                deleted: Value(p.deleted ?? false),
                updatedAt: Value(now),
              ),
            )
            .toList(),
      );
    }

    // 2. Promo Extensions
    final promoExtensions = data.promoExtensions;
    if (promoExtensions != null) {
      if (isFullSync) {
        await db.update(db.tablePromoExtension).write(
          const TablePromoExtensionCompanion(deleted: Value(true)),
        );
      }
      await _insertInChunks(
        db,
        db.tablePromoExtension,
        promoExtensions
            .map(
              (pe) => TablePromoExtensionCompanion(
                id: Value(pe.id),
                promoId: Value(pe.promoId),
                operatorTerm: Value(pe.operatorTerm),
                operatorReward: Value(pe.operatorReward),
                termVariantLength: Value(pe.termVariantLength),
                discountType: Value(pe.discountType),
                discountPercentage: Value(pe.discountPercentage?.toDouble()),
                discountAmount: Value(pe.discountAmount?.toDouble()),
                maxDiscountAmount: Value(pe.maxDiscountAmount?.toDouble()),
                sortOrder: Value(pe.sortOrder),
                deleted: const Value(false),
                updatedAt: Value(now),
              ),
            )
            .toList(),
      );
    }

    // 3. Promo Combined
    final promoCombined = data.promoCombined;
    if (promoCombined != null) {
      if (isFullSync) {
        await db.update(db.tablePromoCombined).write(
          const TablePromoCombinedCompanion(deleted: Value(true)),
        );
      }
      await _insertInChunks(
        db,
        db.tablePromoCombined,
        promoCombined
            .map(
              (pc) => TablePromoCombinedCompanion(
                id: Value(pc.id),
                tenantId: Value(pc.tenantId),
                promoId: Value(pc.promoId),
                promoCombinedId: Value(pc.promoCombinedId),
                sortOrder: Value(pc.sortOrder),
                deleted: Value(pc.deleted ?? false),
                updatedAt: Value(now),
              ),
            )
            .toList(),
      );
    }

    // 4. Promo -> Payment Method Relations
    final paymentMethodRels = data.promoToPaymentMethodRels;
    if (paymentMethodRels != null) {
      if (isFullSync) {
        await db.update(db.tablePromoToPaymentMethodRel).write(
          const TablePromoToPaymentMethodRelCompanion(deleted: Value(true)),
        );
      }
      await _insertInChunks(
        db,
        db.tablePromoToPaymentMethodRel,
        paymentMethodRels
            .map(
              (rel) => TablePromoToPaymentMethodRelCompanion(
                id: Value(rel.id),
                promoId: Value(rel.promoId),
                paymentMethodId: Value(rel.paymentMethodId),
                sortOrder: Value(rel.sortOrder),
                deleted: const Value(false),
                updatedAt: Value(now),
              ),
            )
            .toList(),
      );
    }

    // 5. Promo -> Sales Type Relations
    final salesTypeRels = data.promoToSalesTypeRels;
    if (salesTypeRels != null) {
      if (isFullSync) {
        await db.update(db.tablePromoToSalesTypeRel).write(
          const TablePromoToSalesTypeRelCompanion(deleted: Value(true)),
        );
      }
      await _insertInChunks(
        db,
        db.tablePromoToSalesTypeRel,
        salesTypeRels
            .map(
              (rel) => TablePromoToSalesTypeRelCompanion(
                id: Value(rel.id),
                promoId: Value(rel.promoId),
                salesTypeId: Value(rel.salesTypeId ?? ''),
                sortOrder: Value(rel.sortOrder),
                deleted: const Value(false),
                updatedAt: Value(now),
              ),
            )
            .toList(),
      );
    }

    // 6. Promo Product Terms
    final productTerms = data.promoProductTerms;
    if (productTerms != null) {
      if (isFullSync) {
        await db.update(db.tablePromoProductTerm).write(
          const TablePromoProductTermCompanion(deleted: Value(true)),
        );
      }
      await _insertInChunks(
        db,
        db.tablePromoProductTerm,
        productTerms
            .map(
              (pt) => TablePromoProductTermCompanion(
                id: Value(pt.id),
                promoId: Value(pt.promoId),
                productId: Value(pt.productId),
                allVariants: Value(pt.allVariants),
                sortOrder: Value(pt.sortOrder),
                deleted: const Value(false),
                updatedAt: Value(now),
              ),
            )
            .toList(),
      );
    }

    // 7. Promo Product Variant Terms
    final variantTerms = data.promoProductVariantTerms;
    if (variantTerms != null) {
      if (isFullSync) {
        await db.update(db.tablePromoProductVariantTerm).write(
          const TablePromoProductVariantTermCompanion(deleted: Value(true)),
        );
      }
      await _insertInChunks(
        db,
        db.tablePromoProductVariantTerm,
        variantTerms
            .map(
              (pvt) => TablePromoProductVariantTermCompanion(
                id: Value(pvt.id),
                promoId: Value(pvt.promoId),
                promoProductTermId: Value(pvt.promoProductTermId),
                productId: Value(pvt.productId),
                productVariantId: Value(pvt.productVariantId),
                qty: Value(pvt.qty),
                sortOrder: Value(pvt.sortOrder),
                deleted: const Value(false),
                updatedAt: Value(now),
              ),
            )
            .toList(),
      );
    }

    // 8. Promo Product Rewards
    final productRewards = data.promoProductRewards;
    if (productRewards != null) {
      if (isFullSync) {
        await db.update(db.tablePromoProductReward).write(
          const TablePromoProductRewardCompanion(deleted: Value(true)),
        );
      }
      await _insertInChunks(
        db,
        db.tablePromoProductReward,
        productRewards
            .map(
              (pr) => TablePromoProductRewardCompanion(
                id: Value(pr.id),
                promoId: Value(pr.promoId),
                productId: Value(pr.productId),
                allVariants: Value(pr.allVariants),
                sortOrder: Value(pr.sortOrder),
                deleted: const Value(false),
                updatedAt: Value(now),
              ),
            )
            .toList(),
      );
    }

    // 9. Promo Product Variant Rewards
    final variantRewards = data.promoProductVariantRewards;
    if (variantRewards != null) {
      if (isFullSync) {
        await db.update(db.tablePromoProductVariantReward).write(
          const TablePromoProductVariantRewardCompanion(deleted: Value(true)),
        );
      }
      await _insertInChunks(
        db,
        db.tablePromoProductVariantReward,
        variantRewards
            .map(
              (pvr) => TablePromoProductVariantRewardCompanion(
                id: Value(pvr.id),
                promoId: Value(pvr.promoId),
                promoProductRewardId: Value(pvr.promoProductRewardId),
                productId: Value(pvr.productId),
                productVariantId: Value(pvr.productVariantId),
                qty: Value(pvr.qty),
                sortOrder: Value(pvr.sortOrder),
                deleted: const Value(false),
                updatedAt: Value(now),
              ),
            )
            .toList(),
      );
    }
  }

  Future<void> _insertInChunks<T extends Table, D>(
    MainDatabase db,
    TableInfo<T, D> table,
    List<Insertable<D>> rows,
  ) async {
    if (rows.isEmpty) return;
    for (var i = 0; i < rows.length; i += _batchChunkSize) {
      final end = (i + _batchChunkSize < rows.length)
          ? i + _batchChunkSize
          : rows.length;
      final chunk = rows.sublist(i, end);
      await db.batch((batch) {
        batch.insertAll(table, chunk, mode: InsertMode.insertOrReplace);
      });
    }
  }

  Future<void> _ensureDefaultPrinterAreas(MainDatabase db) async {
    try {
      final printerAreas = await db.select(db.tablePrinterArea).get();
      if (printerAreas.length < 3) {
        final now = DateTime.now();
        await db.delete(db.tablePrinterArea).go();
        await db.delete(db.tablePrinterAreaRel).go();
        await db.delete(db.tablePrinter).go();

        await db.batch((batch) {
          batch.insertAll(
            db.tablePrinterArea,
            [
              TablePrinterAreaCompanion.insert(
                id: _uuid.v4(),
                name: 'Main',
                type: PrinterAreaType.primary,
                sortOrder: 1,
                createdAt: Value(now),
                updatedAt: Value(now),
              ),
              TablePrinterAreaCompanion.insert(
                id: _uuid.v4(),
                name: 'Captain Order',
                type: PrinterAreaType.primary,
                sortOrder: 2,
                createdAt: Value(now),
                updatedAt: Value(now),
              ),
              TablePrinterAreaCompanion.insert(
                id: _uuid.v4(),
                name: 'Label',
                type: PrinterAreaType.primary,
                sortOrder: 3,
                createdAt: Value(now),
                updatedAt: Value(now),
              ),
            ],
            mode: InsertMode.insertOrReplace,
          );
        });
      }
    } catch (error, stackTrace) {
      LogUtil.e(
        'SyncPullHandler: failed to ensure default printer areas',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
