# Feature Parity & Decision Tracker (Project Awal → Flutter)

Catatan kurasi manual untuk memantau fitur dan perubahan dari project awal (React Native) — baik yang terdeteksi dari perubahan skema **MainDatabase** maupun perubahan non-database (UI, business logic, API).

## Legenda Status

| Status | Arti |
|---|---|
| 🔴 `Todo` | Baru terdeteksi / dicatat, belum dievaluasi atau dikerjakan |
| 🟡 `In Progress` | Sedang diimplementasikan di project Flutter |
| 🟢 `Adopted` | Sudah diterapkan di Flutter (skema & fitur selaras) |
| 🔵 `Adapted` | Diterapkan di Flutter dengan desain/skema berbeda (catat penyesuaiannya) |
| ⚪ `Skipped` | Diputuskan tidak diperlukan di Flutter (tambahkan tabel/kolom terkait ke `schema-ignore.json` bila relevan) |

---

## A. Fitur Terdeteksi dari Perubahan MainDatabase

Baseline dari snapshot `dev_db_4731_5722.sqlite`. Lihat detail kolom lengkap di [`schema-gap-report.md`](./schema-gap-report.md).

| ID | Fitur / Domain | Tabel & Kolom Terkait | Status | Prioritas | Catatan / Keputusan |
|---|---|---|---|---|---|
| `DB-01` | **Combo Set / Package Menu** | **Tabel baru**: `comboSetMenus`, `comboSetItems`<br>**Kolom**: `orderLines` (`comboSetId`, `comboSetMenuId`, `extraCharge`, `extraChargeTotal`), `products` (`productType`) | 🔴 `Todo` | - | Menu paket dengan pilihan sub-item & extra charge |
| `DB-02` | **Kitchen Display System (KDS) & Hold Kitchen** | **Tabel baru**: `kitchenDisplays`, `productVariantToKitchenDisplayRels`<br>**Kolom**: `orderLines` (`firedQty`), `outletSettings` (`isHoldKitchen`) | 🔴 `Todo` | - | Integrasi KDS & fitur tahan/fire pesanan ke dapur |
| `DB-03` | **Split Payment** | **Tabel baru**: `orderSplitPayments`<br>**Kolom**: `orderPayments` (`id`, `payerId`, `payerName`), `orders` (`paymentStatus`) | 🔴 `Todo` | - | Pembayaran terpisah per pembayar + status pembayaran parsial |
| `DB-04` | **Promo v2 (Combined & Item-Level Promo)** | **Tabel baru**: `promoCombineds`, `promoItems`, `promoItemTerms`, `promoItemRewards`, `promoItemVariantTerms`, `promoItemVariantRewards`, `promoOrderLines`<br>**Kolom**: `promos` (`allOutlets`, `itsCombined`, `allPayment`, `useTime`, `promoActivate`, `isMultiple`, `promoType`, `allPromoCombined`, `isFullDay`, `startDateString`, `endDateString`), `promoOrders` (`id`), `promoProductVariantRewards` (`promoProductRewardId`) | 🔴 `Todo` | - | Ekspansi sistem promo (gabung promo, batas jam/hari, item-level reward/term) |
| `DB-05` | **Tips & Shift Cash Flow** | **Kolom**: `orders` (`tips`), `shiftSessions` (`totalTips`, `countTips`, `totalDeposits`, `totalExpenses`, `note`) | 🔴 `Todo` | - | Pencatatan tips pada order dan ringkasan deposit/pengeluaran/tips di shift |
| `DB-06` | **Print Label & Variant Printer Area** | **Tabel baru**: `productVariantToPrinterAreaRels`<br>**Kolom**: `products` (`isPrintLabel`), `productVariants` (`isPrintLabel`), `outletSettings` (`enableSeparatePrintLabel`, `printerAreaSetting`), `printers` (`deviceId`), `printoutTemplates` (`showOrderDate`) | 🔴 `Todo` | - | Cetak label stiker per produk/varian & routing printer area tingkat varian |
| `DB-07` | **Out of Stock, Custom Item & Order Line** | **Kolom**: `productVariants` (`isOutOfStock`), `products` (`unitPrice`, `categoryId`), `orderLines` (`customItemData`, `isDiscountDisabled`, `thirdPartySync`), `orderLineModifiers` (`sortOrder`), `orderMergeds` (`orderMergedIds`) | 🔴 `Todo` | - | Status stok habis varian, custom item di order line, disable diskon per item, urutan modifier |
| `DB-08` | **Discount Min Purchase & Max Amount** | **Kolom**: `discounts` (`minimumPurchaseAmount`, `maximumDiscountAmount`) | 🔴 `Todo` | - | Validasi minimal belanja & batas maksimal nominal diskon |
| `DB-09` | **Outlet Settings, Void Notes & Table Duration** | **Rename tabel Drift**: `tableManagement` → `tableManagements`<br>**Kolom**: `outletSettings` (`name`, `isSuspended`, `outletPictureUrl`, `outletPictureLocal`, `defaultVoidNotes`, `useDefaultVoidNotes`, `currency`, `deviceCode`, `defaultSalesTypeId`, `enableTableDuration`), `tableManagements` (`isActive`) | 🔴 `Todo` | - | Samakan `tableName` Drift menjadi `tableManagements` + catatan void default, durasi meja, mata uang, gambar/status outlet |
| `DB-10` | **QRIS Tracking & Settlement Metadata** | **Kolom**: `qrisHistories` (`orderId`, `rrn`), `qrisBankAcquirers` (`createDateUtc`, `setllementBankName`), `qrisPaymentMethods` (`updateDateUtc`) | 🔴 `Todo` | - | Pelacakan RRN/orderId QRIS dan metadata acquirer |
| `DB-11` | **Customer Note & Kolom Audit/Relasi Minor** | **Kolom**: `customers` (`note`), `pricelists` (`description`, `priceLevelId`), `categories` (`categoryId`), `modifiers` (`modifierId`, `productId`), `salesTypes` (`salesTypeId`), `paymentMethods` (`createdAt`, `updatedAt`) | 🔴 `Todo` | - | Cek apakah kolom foreign key/audit ini dipakai di query Flutter atau bisa di-ignore |

---

## B. Perubahan Fitur Non-Database (UI / Business Logic / API)

Catat di sini perubahan pada project awal yang **tidak** mengubah skema SQLite (misalnya perubahan alur kasir, perhitungan pajak/pembulatan, format struk, endpoint API baru, atau perilaku UI).

| ID | Tanggal | Fitur / Perubahan | Deskripsi Singkat | Status | Catatan / Keputusan |
|---|---|---|---|---|---|
| `FE-01` | _YYYY-MM-DD_ | _(Contoh: Alur cetak struk baru)_ | _(Isi deskripsi perubahan dari project awal)_ | 🔴 `Todo` | - |
