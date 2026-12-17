# MainDatabase Schema Gap Report (Legacy SQLite vs Flutter Drift)

> File ini di-generate otomatis oleh `python3 scripts/sync_legacy_schema.py --update`.
> Jangan edit manual — untuk menyaring item yang sengaja di-skip atau berbeda nama, edit [`schema-ignore.json`](./schema-ignore.json) lalu jalankan `--update` ulang.

## Ringkasan

| Metrik | Nilai |
|---|---|
| Sumber Snapshot | `dev_db_4731_5722.sqlite` |
| Snapshot Diambil | `2026-12-07T10:34:49Z` |
| Total Tabel di Legacy SQLite | 72 |
| Total Tabel di Drift (`lib/core/database/tables/main/`) | 59 |
| Tabel Cocok (Matched / Aliased) | 58 |
| **Tabel Baru Belum Ada di Drift** | **14** |
| **Tabel Existing dengan Kolom Kurang di Drift** | **24** (70 kolom) |
| Tabel Khusus Drift (Tidak Ada di SQLite) | 1 |
| Item Di-ignore (`schema-ignore.json`) | 0 tabel, 0 kolom |

---

## 1. Tabel Baru Belum Ada di Drift (14)

### `comboSetItems` (13 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `id` | `UUID, PK, NOT NULL` |
| `comboSetMenuId` | `UUID, NOT NULL` |
| `productId` | `UUID` |
| `productVariantId` | `UUID` |
| `name` | `VARCHAR(255)` |
| `variantName` | `VARCHAR(255)` |
| `extraCharge` | `DECIMAL` |
| `hasMaxQty` | `TINYINT(1)` |
| `maxQty` | `DECIMAL` |
| `sortOrder` | `INTEGER` |
| `deleted` | `TINYINT(1), DEFAULT 0` |
| `createdAt` | `DATETIME, NOT NULL` |
| `updatedAt` | `DATETIME, NOT NULL` |

### `comboSetMenus` (10 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `id` | `UUID, PK, NOT NULL` |
| `productId` | `UUID` |
| `productVariantId` | `UUID` |
| `name` | `VARCHAR(255)` |
| `selectionQty` | `DECIMAL` |
| `required` | `TINYINT(1)` |
| `sortOrder` | `INTEGER` |
| `deleted` | `TINYINT(1), DEFAULT 0` |
| `createdAt` | `DATETIME, NOT NULL` |
| `updatedAt` | `DATETIME, NOT NULL` |

### `kitchenDisplays` (8 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `id` | `UUID, PK, NOT NULL` |
| `deviceId` | `VARCHAR(255)` |
| `deviceIdKds` | `VARCHAR(255)` |
| `name` | `VARCHAR(255)` |
| `ipConfig` | `VARCHAR(255), NOT NULL` |
| `auth` | `VARCHAR(255)` |
| `createdAt` | `DATETIME, NOT NULL` |
| `updatedAt` | `DATETIME, NOT NULL` |

### `orderSplitPayments` (9 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `id` | `UUID, PK` |
| `orderId` | `UUIDV4` |
| `payerId` | `VARCHAR(255)` |
| `payerName` | `VARCHAR(255)` |
| `payableAmount` | `DECIMAL` |
| `paymentAmount` | `DECIMAL` |
| `changeAmount` | `DECIMAL` |
| `createdAt` | `DATETIME, NOT NULL` |
| `updatedAt` | `DATETIME, NOT NULL` |

### `productVariantToKitchenDisplayRels` (5 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `productId` | `UUID, PK, NOT NULL` |
| `productVariantId` | `UUID, PK, NOT NULL` |
| `kitchenDisplayId` | `UUID, PK, NOT NULL` |
| `createdAt` | `DATETIME, NOT NULL` |
| `updatedAt` | `DATETIME, NOT NULL` |

### `productVariantToPrinterAreaRels` (6 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `productId` | `UUID, PK, NOT NULL` |
| `productVariantId` | `UUID, PK, NOT NULL` |
| `printerAreaId` | `UUID, PK, NOT NULL` |
| `printerItemAreaId` | `UUID` |
| `createdAt` | `DATETIME, NOT NULL` |
| `updatedAt` | `DATETIME, NOT NULL` |

### `promoCombineds` (8 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `tenantId` | `INTEGER` |
| `promoId` | `UUID, NOT NULL` |
| `id` | `UUID, PK, NOT NULL` |
| `sortOrder` | `INTEGER` |
| `deleted` | `TINYINT(1), DEFAULT 0` |
| `createdAt` | `DATETIME, NOT NULL` |
| `updatedAt` | `DATETIME, NOT NULL` |
| `promoCombinedId` | `UUID, NOT NULL` |

### `promoItemRewards` (9 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `tenantId` | `INTEGER` |
| `promoId` | `UUID, NOT NULL` |
| `id` | `UUID, PK, NOT NULL` |
| `promoItemId` | `UUID, NOT NULL` |
| `productId` | `UUID` |
| `sortOrder` | `INTEGER` |
| `createdAt` | `DATETIME, NOT NULL` |
| `updatedAt` | `DATETIME, NOT NULL` |
| `deleted` | `TINYINT(1), DEFAULT 0` |

### `promoItemTerms` (11 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `tenantId` | `INTEGER` |
| `promoId` | `UUID, NOT NULL` |
| `id` | `UUID, PK, NOT NULL` |
| `promoItemId` | `UUID, NOT NULL` |
| `productId` | `UUID` |
| `categoryProductId` | `UUID` |
| `sortOrder` | `INTEGER` |
| `createdAt` | `DATETIME, NOT NULL` |
| `updatedAt` | `DATETIME, NOT NULL` |
| `deleted` | `TINYINT(1), DEFAULT 0` |
| `qty` | `DECIMAL` |

### `promoItemVariantRewards` (10 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `tenantId` | `INTEGER` |
| `id` | `UUID, PK, NOT NULL` |
| `promoItemRewardId` | `UUID, NOT NULL` |
| `productId` | `UUID` |
| `productVariantId` | `UUID` |
| `qty` | `DECIMAL` |
| `sortOrder` | `INTEGER` |
| `createdAt` | `DATETIME, NOT NULL` |
| `updatedAt` | `DATETIME, NOT NULL` |
| `deleted` | `TINYINT(1), DEFAULT 0` |

### `promoItemVariantTerms` (10 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `tenantId` | `INTEGER` |
| `id` | `UUID, PK, NOT NULL` |
| `promoItemTermId` | `UUID` |
| `productId` | `UUID` |
| `productVariantId` | `UUID` |
| `qty` | `DECIMAL` |
| `sortOrder` | `INTEGER` |
| `createdAt` | `DATETIME, NOT NULL` |
| `updatedAt` | `DATETIME, NOT NULL` |
| `deleted` | `TINYINT(1), DEFAULT 0` |

### `promoItems` (15 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `tenantId` | `INTEGER` |
| `promoId` | `UUID, NOT NULL` |
| `id` | `UUID, PK, NOT NULL` |
| `termType` | `INTEGER` |
| `rewardType` | `INTEGER` |
| `minimumPurchaseAmount` | `INTEGER` |
| `maximumDiscountAmount` | `INTEGER` |
| `discountMode` | `TINYINT(1)` |
| `discountValue` | `INTEGER` |
| `operatorTerm` | `VARCHAR(255)` |
| `operatorReward` | `VARCHAR(255)` |
| `sortOrder` | `INTEGER` |
| `createdAt` | `DATETIME, NOT NULL` |
| `updatedAt` | `DATETIME, NOT NULL` |
| `deleted` | `TINYINT(1), DEFAULT 0` |

### `promoOrderLines` (19 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `orderLineId` | `UUID, NOT NULL` |
| `promoId` | `UUID, NOT NULL` |
| `orderId` | `UUID, NOT NULL` |
| `id` | `UUID, PK, NOT NULL` |
| `promoName` | `VARCHAR(255)` |
| `termType` | `INTEGER` |
| `rewardType` | `INTEGER` |
| `discountMode` | `INTEGER` |
| `discountValue` | `DECIMAL` |
| `productIdReward` | `UUID` |
| `productName` | `VARCHAR(255)` |
| `productVariantIdReward` | `UUID` |
| `description` | `VARCHAR(255)` |
| `qty` | `DECIMAL` |
| `totalPromoAmount` | `DECIMAL` |
| `relatedToVariant` | `VARCHAR(255)` |
| `createDateUtc` | `DATETIME` |
| `createdAt` | `DATETIME, NOT NULL` |
| `updatedAt` | `DATETIME, NOT NULL` |

### `tableManagements` (17 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `id` | `UUID, PK` |
| `tableId` | `UUID` |
| `orderId` | `UUID` |
| `capacity` | `INTEGER` |
| `startedAt` | `INTEGER` |
| `endedAt` | `INTEGER` |
| `notifAt` | `INTEGER` |
| `warningAt` | `INTEGER` |
| `sessionDate` | `DATE` |
| `duration` | `INTEGER` |
| `isActive` | `TINYINT(1), DEFAULT 1` |
| `notified` | `TINYINT(1), DEFAULT 0` |
| `notifiedScheduled` | `TINYINT(1), DEFAULT 0` |
| `finalNotified` | `TINYINT(1), DEFAULT 0` |
| `finalNotifiedScheduled` | `TINYINT(1), DEFAULT 0` |
| `createdAt` | `DATETIME, NOT NULL` |
| `updatedAt` | `DATETIME, NOT NULL` |

---

## 2. Kolom Belum Ada di Tabel Drift Existing (24 tabel, 70 kolom)

### `categories` → `lib/core/database/tables/main/category.dart` (1 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `categoryId` | `UUID` |

### `customers` → `lib/core/database/tables/main/customer.dart` (1 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `note` | `VARCHAR(255)` |

### `discounts` → `lib/core/database/tables/main/discount.dart` (2 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `maximumDiscountAmount` | `DECIMAL` |
| `minimumPurchaseAmount` | `DECIMAL` |

### `modifiers` → `lib/core/database/tables/main/modifier.dart` (2 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `modifierId` | `UUID` |
| `productId` | `UUID` |

### `orderLineModifiers` → `lib/core/database/tables/main/order_line_modifier.dart` (1 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `sortOrder` | `INTEGER` |

### `orderLines` → `lib/core/database/tables/main/order_line.dart` (8 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `customItemData` | `VARCHAR(255)` |
| `thirdPartySync` | `TINYINT(1)` |
| `isDiscountDisabled` | `TINYINT(1)` |
| `extraChargeTotal` | `DECIMAL` |
| `extraCharge` | `DECIMAL` |
| `comboSetMenuId` | `UUID` |
| `comboSetId` | `UUID` |
| `firedQty` | `INTEGER` |

### `orderMergeds` → `lib/core/database/tables/main/order_merged.dart` (1 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `orderMergedIds` | `UUID, PK, NOT NULL` |

### `orderPayments` → `lib/core/database/tables/main/order_payment.dart` (3 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `id` | `UUID, PK` |
| `payerId` | `VARCHAR(255)` |
| `payerName` | `VARCHAR(255)` |

### `orders` → `lib/core/database/tables/main/order.dart` (2 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `tips` | `DECIMAL` |
| `paymentStatus` | `VARCHAR(255)` |

### `outletSettings` → `lib/core/database/tables/main/outlet_setting.dart` (13 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `name` | `VARCHAR(255)` |
| `isSuspended` | `TINYINT(1), DEFAULT 0` |
| `outletPictureUrl` | `VARCHAR(255)` |
| `outletPictureLocal` | `VARCHAR(255)` |
| `printerAreaSetting` | `VARCHAR(255), DEFAULT 'combined'` |
| `defaultVoidNotes` | `VARCHAR(255)` |
| `useDefaultVoidNotes` | `TINYINT(1), DEFAULT 0` |
| `currency` | `VARCHAR(255)` |
| `deviceCode` | `VARCHAR(255)` |
| `defaultSalesTypeId` | `VARCHAR(255)` |
| `enableSeparatePrintLabel` | `TINYINT(1), DEFAULT 0` |
| `enableTableDuration` | `TINYINT(1), DEFAULT 0` |
| `isHoldKitchen` | `TINYINT(1), DEFAULT 0` |

### `paymentMethods` → `lib/core/database/tables/main/payment_method.dart` (2 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `createdAt` | `DATETIME, NOT NULL` |
| `updatedAt` | `DATETIME, NOT NULL` |

### `pricelists` → `lib/core/database/tables/main/product_pricelist.dart` (2 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `description` | `VARCHAR(255)` |
| `priceLevelId` | `UUID` |

### `printers` → `lib/core/database/tables/main/printer.dart` (1 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `deviceId` | `VARCHAR(255)` |

### `printoutTemplates` → `lib/core/database/tables/main/printout_template.dart` (1 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `showOrderDate` | `TINYINT(1), DEFAULT 1` |

### `productVariants` → `lib/core/database/tables/main/product_variant.dart` (2 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `isOutOfStock` | `TINYINT(1), DEFAULT 0` |
| `isPrintLabel` | `TINYINT(1), DEFAULT 0` |

### `products` → `lib/core/database/tables/main/product.dart` (4 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `categoryId` | `UUID` |
| `unitPrice` | `DECIMAL` |
| `isPrintLabel` | `TINYINT(1), DEFAULT 0` |
| `productType` | `INTEGER` |

### `promoOrders` → `lib/core/database/tables/main/promo_order.dart` (1 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `id` | `UUID, PK, NOT NULL` |

### `promoProductVariantRewards` → `lib/core/database/tables/main/promo_product_variant_reward.dart` (1 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `promoProductRewardId` | `UUID` |

### `promos` → `lib/core/database/tables/main/promo.dart` (11 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `allOutlets` | `TINYINT(1)` |
| `itsCombined` | `TINYINT(1)` |
| `allPayment` | `TINYINT(1)` |
| `useTime` | `TINYINT(1)` |
| `promoActivate` | `TINYINT(1)` |
| `isMultiple` | `TINYINT(1)` |
| `promoType` | `INTEGER` |
| `allPromoCombined` | `TINYINT(1)` |
| `isFullDay` | `TINYINT(1)` |
| `endDateString` | `VARCHAR(255)` |
| `startDateString` | `VARCHAR(255)` |

### `qrisBankAcquirers` → `lib/core/database/tables/main/qris_bank_acquirer.dart` (2 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `createDateUtc` | `DATETIME` |
| `setllementBankName` | `VARCHAR(255)` |

### `qrisHistories` → `lib/core/database/tables/main/qris_history.dart` (2 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `orderId` | `VARCHAR(255)` |
| `rrn` | `VARCHAR(255)` |

### `qrisPaymentMethods` → `lib/core/database/tables/main/qris_payment_method.dart` (1 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `updateDateUtc` | `DATETIME` |

### `salesTypes` → `lib/core/database/tables/main/sales_type.dart` (1 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `salesTypeId` | `VARCHAR(255)` |

### `shiftSessions` → `lib/core/database/tables/main/shift_session.dart` (5 kolom)

| Kolom | Spesifikasi SQLite |
|---|---|
| `note` | `VARCHAR(255)` |
| `totalExpenses` | `DECIMAL` |
| `totalDeposits` | `DECIMAL` |
| `totalTips` | `DECIMAL, DEFAULT 0` |
| `countTips` | `INTEGER, DEFAULT 0` |

---

## 3. Tabel Hanya Ada di Drift (1)

| Tabel Drift | File |
|---|---|
| `tableManagement` | `lib/core/database/tables/main/table_management.dart` |

---

## Konfigurasi Aktif dari `schema-ignore.json`

### Column Aliases

| Tabel | Kolom SQLite | Kolom Drift |
|---|---|---|
| `outletSettings` | `lastLoginUseId` | `lastLoginUserId` |
