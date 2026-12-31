# Dokumentasi Flow Fitur Sync — Luna POS (Flutter)

Dokumentasi ini memetakan alur kerja aktual fitur **Sync** (`lib/core/sync/`) dan **Multi-Platform Product Image Storage** (`lib/core/image_storage/` + `lib/shared/widgets/widgets/product_image.dart`) pada project Flutter **Luna POS**.

Seluruh dokumentasi disusun berdasarkan fakta implementasi kode saat ini (tanpa middleware NestJS, khusus **Server Mode** — direct Flutter ↔ Cloud API & local Drift `MainDatabase`).

> **Maintenance:** Setiap kali terjadi perubahan pada alur sync, endpoint, guard, timer, atau image storage, gunakan skill proyek `.gemini/skills/update-sync-docs/SKILL.md` agar seluruh dokumen di folder ini tetap sinkron dengan source code.

---

## Daftar Dokumen

| No | File | Cakupan |
| --- | --- | --- |
| 0 | [README.md](./README.md) | Indeks dokumen, arsitektur umum, pemetaan file kunci, registrasi DI, dan konfigurasi Base URL / Dio interceptors |
| 1 | [01-lifecycle-and-auto-sync.md](./01-lifecycle-and-auto-sync.md) | Lifecycle Boot / SelectOutlet / ChangeOutlet / Logout, `AutoSyncService` (one-shot recursive Timer 3m/30s), `SyncService` concurrency lock, pre-sync guards (Internet & Outlet Suspended), dan `Stream<SyncEvent>` |
| 2 | [02-pull-and-image-storage.md](./02-pull-and-image-storage.md) | Alur Pull (`force == false` 1 endpoint vs `force == true` 3 endpoint), strategi delete/upsert Drift, serta `ProductImageStorage` (SHA-256 key hashing, Native `dart:io`, Web IndexedDB JS/Wasm, `ProductImageSyncService`, widget `ProductImage`, catatan CORS/COEP) |
| 3 | [03-push-and-manual-sync.md](./03-push-and-manual-sync.md) | Manual-Sync UI (`Settings → System`), Batch Push Engine (`Customer → Order/OrderLog → ShiftSession → QRIS History`), validasi order lokal, dan `validateSyncOrders` |
| 4 | [04-api-contracts-and-payloads.md](./04-api-contracts-and-payloads.md) | Referensi kontrak Retrofit endpoint, struktur request/response DTO, filter query Drift, dan post-sync update |

---

## 1. Arsitektur Umum (Server Mode — Tanpa Middleware)

```mermaid
flowchart LR
    subgraph Callers["Entry Points & UI"]
        Boot["BootPage"]
        Outlet["AuthOutletBloc"]
        Setting["SettingSystemBloc / SystemSection"]
        LoginPos["LoginPosRepository"]
        ProdUI["ProductImage Widget"]
    end

    subgraph SyncCore["lib/core/sync/ (Singletons)"]
        AutoSvc["AutoSyncService (@singleton)<br/>One-shot Timer 3m / 30s retry"]
        SyncSvc["SyncService (@singleton)<br/>Lock _isSyncing + Broadcast Stream"]
        NetChk["NetworkCheckerBase (@module)"]
        PullH["SyncPullHandler"]
        PushH["SyncPushHandler<br/>Customer -> Order -> Shift -> QRIS"]
        PosApi["SyncApiService (Retrofit + authDio)"]
        LunaApi["SyncLunaoneApiService (Retrofit + lunaoneDio)"]
    end

    subgraph ImgCore["lib/core/image_storage/"]
        ImgSync["ProductImageSyncService"]
        ImgStore["ProductImageStorageBase (@module)<br/>Native: dart:io (.img) | Web: IndexedDB"]
    end

    subgraph Local["Local Storage"]
        MainDB[("Drift MainDatabase (72 Tables)")]
        ImgFS[("Native: product_images/{sha256}.img<br/>Web: IndexedDB pos_product_images")]
    end

    subgraph Cloud["Cloud APIs"]
        PosCloud["BASEURL_POS"]
        LunaCloud["BASEURL_LUNAONE"]
        CDN["Product Image CDN / URLs"]
    end

    Boot --> AutoSvc
    Boot --> SyncSvc
    Outlet --> SyncSvc
    Outlet --> AutoSvc
    Setting --> SyncSvc
    Setting --> AutoSvc
    LoginPos --> AutoSvc
    AutoSvc --> SyncSvc

    SyncSvc --> NetChk
    SyncSvc --> PosApi
    SyncSvc --> PullH
    SyncSvc --> PushH

    PullH --> PosApi
    PullH --> MainDB
    PullH --> ImgSync
    ImgSync --> CDN
    ImgSync --> ImgStore
    ProdUI --> ImgStore
    ImgStore --> ImgFS

    PushH --> MainDB
    PushH --> PosApi
    PushH --> LunaApi

    PosApi --> PosCloud
    LunaApi --> LunaCloud
```

---

## 2. Pemetaan File Kunci

### A. Subsistem Sync (`lib/core/sync/`)

| File | Peran |
| --- | --- |
| `services/sync_service.dart` | `@singleton` orkestrator utama: concurrency lock (`_isSyncing`), pre-sync guards (active outlet/DB, internet, outlet suspended), eksekusi Pull/Push, serta broadcast `Stream<SyncEvent>` & `Stream<SyncStatus>`. |
| `services/auto_sync_service.dart` | `@singleton` scheduler berbasis one-shot recursive `Timer` (3 menit normal, 30 detik retry pada gagal ke-1..9). |
| `services/network_checker*.dart` | Conditional import cek koneksi internet (`dart.library.ffi` → DNS lookup `InternetAddress.lookup`; `dart.library.js_interop` → `window.navigator.onLine`). |
| `services/sync_module.dart` | `@module` DI untuk mendaftarkan `NetworkCheckerBase` sebagai `@lazySingleton`. |
| `data/datasources/sync_api_service.dart` | Retrofit client POS API (`authDio`, `ApiEndpoints.baseUrlPos`). |
| `data/datasources/sync_lunaone_api_service.dart` | Retrofit client LunaOne API (`lunaoneDio`, `ApiEndpoints.baseUrlLunaone`). |
| `data/handlers/sync_pull_handler.dart` | Orkestrator Pull (`force == false` 1 endpoint `/pos/initial-data` vs `force == true` 3 endpoint `/v2`, `/product`, `/promo`), transaksi Drift chunk 500, dan trigger `ProductImageSyncService`. |
| `data/handlers/sync_push_handler.dart` | Orkestrator Batch Push berurutan dengan lock internal & isolasi error per entitas. |
| `data/handlers/sync_push_customer_handler.dart` | Push unsynced customers + addresses (`POST /sync/version2`). |
| `data/handlers/sync_push_order_handler.dart` | Validasi & push orders + orderLogs (`POST /sync/version2`) serta `validateSyncOrders` (`POST /sync/validate-order`). |
| `data/handlers/sync_push_shift_session_handler.dart` | Push closed shift sessions (`POST /sync/version2`). |
| `data/handlers/sync_push_qris_history_handler.dart` | Push QRIS histories ke LunaOne (`POST /pos/payment-transaction/update/invoice-number`). |
| `domain/entities/sync_status.dart`, `sync_result.dart`, `sync_event.dart` | Pure Dart `Equatable` models & sealed `SyncEvent`. |

### B. Product Image Storage & Widget

| File | Peran |
| --- | --- |
| `lib/core/image_storage/product_image_storage_base.dart` | Kontrak `ProductImageStorageBase`, helper `hashProductImageKey` (SHA-256 wajib untuk semua key), dan `ProductImageMemoryCache` (LRU max 100 entri). |
| `lib/core/image_storage/product_image_storage.dart` | Entry point conditional export (`stub` / `native` / `web`). |
| `lib/core/image_storage/product_image_storage_native.dart` | Implementasi Native (`dart:io`, `path_provider`, `path`) ke `<appDocs>/product_images/<sha256>.img` dengan `flush: true`. |
| `lib/core/image_storage/product_image_storage_web.dart` | Implementasi Web JS & Wasm (`dart:js_interop` + `package:web`) ke IndexedDB `pos_product_images` / store `images`. |
| `lib/core/image_storage/product_image_storage_module.dart` | `@module` DI untuk `ProductImageStorageBase`. |
| `lib/core/image_storage/product_image_sync_service.dart` | Unduh gambar batch paralel (concurrency 4 via `basicDio`), skip existing, isolasi error, hapus gambar produk yang dihapus. |
| `lib/shared/widgets/widgets/product_image.dart` | Reusable widget `ProductImage` (LRU memory cache → local storage → `Image.network` fallback → placeholder/errorWidget). |

### C. Callers Lifecycle & UI

| File | Integrasi Sync |
| --- | --- |
| `lib/features/boot/boot_page.dart` | Jika `isLoggedIn && hasActiveOutlet`: start `AutoSyncService` + fire-and-forget `SyncService.executePull(force: false, source: boot)`. |
| `lib/features/auth/select_outlet/presentation/bloc/auth_outlet_bloc.dart` | Saat pilih outlet: `SyncService.executePull(force: true, source: selectOutlet)` → start `AutoSyncService`. Saat logout: `AutoSyncService.stop()`. |
| `lib/features/auth/login_pos/data/repositories/login_pos_repository.dart` | Saat `changeOutlet()`: panggil `AutoSyncService.stop()` sebelum menutup `MainDatabase`. |
| `lib/features/settings/presentation/section_views/system/bloc/setting_system_bloc.dart` & `system_section.dart` | Menampilkan `lastSyncTime` asli (auto-update via `SyncService.events`), tombol Manual Sync (`executeSync(force: true)` + `GlobalLoaderOverlay` + `PopupService` l10n), dan stop `AutoSyncService` saat ganti outlet. |

---

## 3. Base URL & Dio Clients (`lib/core/network/`)

| Client (`DioModule`) | Base URL (`ApiEndpoints`) | Interceptors |
| --- | --- | --- |
| `authDio` | `BASEURL_POS` (`ApiEndpoints.baseUrlPos`) | `LocaleInterceptor`, `AuthInterceptor`, `RefreshTokenInterceptor`, `PrettyDioLogger` |
| `lunaoneDio` | `BASEURL_LUNAONE` (`ApiEndpoints.baseUrlLunaone`) | `LocaleInterceptor`, `AuthLunaoneInterceptor`, `RefreshTokenInterceptor`, `PrettyDioLogger` |
| `basicDio` | URL absolut gambar produk | `LocaleInterceptor`, `PrettyDioLogger` (tanpa header Auth POS agar kompatibel dengan CDN eksternal) |

---

**Lanjut ke:** [01-lifecycle-and-auto-sync.md](./01-lifecycle-and-auto-sync.md)
