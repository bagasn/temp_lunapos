# 02 — Flow Sync Pull & Multi-Platform Product Image Storage

**Navigasi:** [Index (README)](./README.md) | [01. Lifecycle & Auto-Sync](./01-lifecycle-and-auto-sync.md) | **02. Pull & Image Storage** | [03. Push & Manual Sync](./03-push-and-manual-sync.md) | [04. API Contracts & Payloads](./04-api-contracts-and-payloads.md)

---

## 1. Perbandingan Full Sync (`force == true`) vs Incremental Sync (`force == false`)

Dikelola oleh `SyncPullHandler.executePull(db, force: force)` di `lib/core/sync/data/handlers/sync_pull_handler.dart`.

| Aspek | Incremental Sync (`force == false`) | Full Sync (`force == true` atau `lastSyncTime == null`) |
| --- | --- | --- |
| **Pemicu Umum** | `BootPage`, `AutoSyncService` (tiap 3 menit) | `AuthOutletBloc` (select outlet), Manual Sync (`Settings → System`) |
| **Eskalasi Otomatis** | Jika `outletSettings.lastSyncTime == null`, otomatis dieskalasi ke **Full Sync** | Selalu Full Sync |
| **Endpoint yang Dipanggil** | **1 endpoint**: `POST /pos/initial-data` | **3 endpoint paralel**: `POST /pos/initial-data/v2`, `/pos/initial-data/product`, `/pos/initial-data/promo` |
| **Nilai `serverTime` di Request** | `outletSetting.lastSyncTime.toUtc().toIso8601String()` | `null` |
| **Strategi Penulisan Drift** | **Delta Upsert saja** (tanpa `softDeleteAll` / hard-delete agar data lokal yang tidak berubah tetap aman) | **Soft-delete / Hard-delete sebelum Upsert** (kecuali `outletSettings` & `customers`) |
| **Download Gambar Produk** | Non-blocking (`unawaited`) di background | Blocking (`await`), memicu phase `SyncPhase.downloadingImages` |

---

## 2. Alur Persistensi Drift (`SyncPullHandler`)

1. Seluruh penulisan entitas dijalankan di dalam **1 transaksi Drift tunggal** (`db.transaction(...)`).
2. Setiap daftar record di-insert dengan `InsertMode.insertOrReplace` dalam potongan (**chunk 500 baris**) via `db.batch(...)`.
3. **`tableOutletSetting` (`id == 1`)**:
   - Jika baris `id == 1` sudah ada: lakukan targeted `update` agar preferensi lokal POS (`lastLoginUser`, `lastLoginUserId`, `autoLockScreen`, `useRounding`, `requiredTable`, dll.) **tidak tertimpa kosong**.
   - Jika belum ada: lakukan `insert` baru dengan default kolom non-nullable.
   - `lastSyncTime` selalu diperbarui dari `serverTime` response server.
4. **Strategi Delete pada Full Sync (`effectiveForce == true`)**:
   - **Soft Delete (`deleted = true`) sebelum Upsert**: `taxes`, `users`, `areas`, `tables`, `salesTypes`, `discounts`, `paymentMethods`, `priceLevelPricelists`, `categories`, `modifiers`, `modifierItems`, `products`, `productVariants`, `pricelists`, `priceTiers`, `comboSetMenus`, `comboSetItems`, `promos`, `promoExtensions`, `promoCombineds`, `promoToPaymentMethodRels`, `promoToSalesTypeRels`, `promoProductTerms`, `promoProductVariantTerms`, `promoProductRewards`, `promoProductVariantRewards`.
   - **Hard Delete sebelum Upsert**: `areaToUserRels`, `priceLevels`, `productCategoryRelations`, `productToUserRels`, `productModifierRelations`, `employees` (bila list tidak kosong), `employeeToProductCommissionRelations` (bila list tidak kosong).
   - **Tanpa Delete (Upsert saja)**: `outletSettings`, `customers` (+ `addresses` hasil parsing JSON `customer.address`).
5. **Default Printer Area**: Setelah transaksi commit, `_ensureDefaultPrinterAreas(db)` memastikan minimal 3 area default (`Main`, `Captain Order`, `Label`) tersedia.

---

## 3. Multi-Platform Product Image Storage (`lib/core/image_storage/`)

Dirancang tanpa menyimpan `BLOB` gambar di SQLite/Drift, menggunakan *conditional imports* agar aman di Android, iOS, Desktop, dan Flutter Web (JS & Wasm).

```dart
// lib/core/image_storage/product_image_storage.dart
export 'product_image_storage_base.dart';
export 'product_image_storage_stub.dart'
    if (dart.library.ffi) 'product_image_storage_native.dart'
    if (dart.library.js_interop) 'product_image_storage_web.dart';
```

### A. Hashing Key (Wajib SHA-256)
- `hashProductImageKey(String rawKey)` di `product_image_storage_base.dart` **selalu meng-hash setiap key** (misal `product.id`) menjadi 64-karakter lowercase hex SHA-256 via `package:crypto`.
- Menghindari karakter terlarang path (`/`, `\`, `?`, `:`, `..`) di seluruh OS maupun IndexedDB. Key kosong/whitespace melempar `ArgumentError`.

### B. Implementasi Per Platform

| Platform | File | Mekanisme Penyimpanan | Penanganan Error |
| --- | --- | --- | --- |
| **Native** (Android, iOS, Windows, macOS, Linux) | `product_image_storage_native.dart` | `dart:io` + `path_provider` (`getApplicationDocumentsDirectory`) → subfolder `product_images/<sha256>.img` (`flush: true`, `create(recursive: true)`) | Error I/O di-catch & di-log (`getImage` → `null`, `exists` → `false`) |
| **Web** (JS & Wasm) | `product_image_storage_web.dart` | IndexedDB via `package:web` & `dart:js_interop` (DB `pos_product_images` v1, store `images`, binary `JSUint8Array`, lazy singleton `IDBDatabase`, best-effort `navigator.storage.persist()`) | Error kuota / Incognito / blocked di-catch graceful tanpa crash UI |
| **Stub** | `product_image_storage_stub.dart` | Melempar `UnsupportedError` | Fallback kompilasi |

### C. Sinkronisasi Gambar (`ProductImageSyncService`)
- Dipanggil otomatis oleh `SyncPullHandler` **setelah transaksi Drift commit** (tidak menahan lock database selama download jaringan).
- Menggunakan `@Named('basicDio') Dio` (`ResponseType.bytes`, timeout 20 detik).
- **Skip existing**: jika `!forceRefresh && await storage.exists(productId)` → lewati unduhan.
- **Batasi konkurensi**: batch kecil **4 unduhan paralel** per iterasi.
- **Isolasi error**: kegagalan 1 gambar (timeout, 404, atau CORS Web) dicatat lewat `LogUtil.w` tanpa membatalkan gambar lain maupun proses sync utama.
- **Cleanup produk dihapus**: produk dengan `deleted == true` otomatis dihapus gambar lokalnya + di-evict dari `ProductImageMemoryCache`.

### D. Widget UI (`lib/shared/widgets/widgets/product_image.dart`)
Urutan prioritas render `ProductImage(productKey: ..., imageUrl: ...)`:
1. **Memory Cache LRU** (`ProductImageMemoryCache`, max 100 entri) → langsung render `Image.memory(..., gaplessPlayback: true)` tanpa flicker saat scrolling.
2. **Local Storage** (`ProductImageStorageBase.getImage(productKey)`) → simpan ke memory cache → render `Image.memory`.
3. **Network Fallback** → jika belum tersimpan lokal dan `imageUrl` valid (`http`/`https`), render `Image.network` (tidak menggunakan `cached_network_image`).
4. **Placeholder / Error** → tampilkan `errorWidget` / `placeholder` rapi jika offline atau gagal memuat.

### E. Catatan Konfigurasi Server untuk Flutter Web (CORS & COEP)
Agar `ProductImageSyncService` dapat mengunduh bytes gambar produk lintas domain di Flutter Web dan menyimpannya ke IndexedDB, server gambar/CDN harus mengirimkan header:
- `Access-Control-Allow-Origin: <origin-app>` (atau `*`)
- `Cross-Origin-Resource-Policy: cross-origin` *(wajib bila aplikasi Web mengaktifkan `Cross-Origin-Embedder-Policy: require-corp` untuk Wasm/SharedArrayBuffer Drift)*

---

**Lanjut ke:** [03-push-and-manual-sync.md](./03-push-and-manual-sync.md)
