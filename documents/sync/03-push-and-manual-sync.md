# 03 — Flow Sync Push & Manual-Sync

**Navigasi:** [Index (README)](./README.md) | [01. Lifecycle & Auto-Sync](./01-lifecycle-and-auto-sync.md) | [02. Pull & Image Storage](./02-pull-and-image-storage.md) | **03. Push & Manual Sync** | [04. API Contracts & Payloads](./04-api-contracts-and-payloads.md)

---

## 1. Manual-Sync dari UI (`Settings → System`)

- **UI**: `lib/features/settings/presentation/section_views/system/system_section.dart`
- **BLoC**: `lib/features/settings/presentation/section_views/system/bloc/setting_system_bloc.dart`

### Alur Eksekusi
1. Saat section dibuka (`SettingSystemLoaded`): membaca `lastSyncTime` asli dari `SyncService.getLastSyncTime()` (`outletSettings.lastSyncTime`) dan menampilkan format `dd/MM/yyyy   HH:mm:ss` (atau `l10n.txt_neverSynced` jika `null`).
2. `SettingSystemBloc` berlangganan `SyncService.events` — setiap kali `SyncCompletedEvent` (baik dari Auto-Sync maupun Manual-Sync) diterima, tampilan `lastSyncTime` otomatis ter-update.
3. Saat tombol **Sync** ditekan (`SettingSystemManualSyncRequested`):
   - Menampilkan fullscreen `GlobalLoaderOverlay` (`context.loaderOverlay.show()`) dan men-disable tombol Sync.
   - Memanggil `SyncService.executeSync(force: true)` (menjalankan seluruh pre-sync guard → Full Pull 3 endpoint + Product Image Download → Batch Push 4 entitas).
   - Menutup `GlobalLoaderOverlay` setelah selesai, lalu menampilkan toast `PopupService` terlokalisasi:
     - Sukses: `l10n.msg_syncSuccess`
     - Sedang berjalan: `l10n.err_syncOngoing`
     - Offline: `l10n.err_noInternet`
     - Outlet suspended: `l10n.err_outletSuspended`
     - Error lain: `l10n.err_syncFailed`

---

## 2. Batch Push Engine (`SyncPushHandler`)

Dikelola oleh `lib/core/sync/data/handlers/sync_push_handler.dart`.

```mermaid
flowchart TD
    Start(["SyncPushHandler.executePush(db)"]) --> Lock{"_isPushRunning?"}
    Lock -- "Ya" --> ReturnEmpty["Return empty SyncPushSummary"]
    Lock -- "Tidak" --> SetLock["Set _isPushRunning = true"]
    SetLock --> P1["1. SyncPushCustomerHandler<br/>(try/catch terisolasi) -> POST /sync/version2"]
    P1 --> P2["2. SyncPushOrderHandler<br/>(try/catch terisolasi) -> POST /sync/version2"]
    P2 --> P3["3. SyncPushShiftSessionHandler<br/>(try/catch terisolasi) -> POST /sync/version2"]
    P3 --> P4["4. SyncPushQrisHistoryHandler<br/>(try/catch terisolasi) -> POST LunaOne"]
    P4 --> Unlock["finally: _isPushRunning = false"]
```

Setiap langkah dibungkus blok `try/catch` terpisah sehingga kegagalan pada satu entitas **tidak menghentikan** entitas berikutnya.

### Ringkasan 4 Handler Push

| Urutan | Handler | Filter Query Drift | Limit | Post-Sync Update (Chunk 20) |
| --- | --- | --- | --- | --- |
| 1 | `SyncPushCustomerHandler` | `tableCustomer`: `isSync IS NULL OR isSync = false` + `tableAddress` (urut `source ASC`) | 50 | `tableCustomer.isSync = true`, `syncDate = now` |
| 2 | `SyncPushOrderHandler` | `tableOrder`: `isSync != true`, `isInvalid != true`, `status IN ['settled', 'voided']` (+ seluruh relasi) & `tableOrderLog`: `isSync = false` | 50 order / 100 log | `orderIds` → `isSync = true, syncDate = now`; `invalidOrderIds` → `isInvalid = true`; `orderLogIds` → `isSync = true` |
| 3 | `SyncPushShiftSessionHandler` | `tableShiftSession`: `isSync = false` AND `shiftClosingDate IS NOT NULL` | 50 | `tableShiftSession.isSync = true` |
| 4 | `SyncPushQrisHistoryHandler` | Hanya jika `auth.haveLunaone() == true`; `tableQrisHistory`: `isSync = false` join `tableOrder` (`orderNumber != null`) | 50 | `qrisHistoryIds` dari response → `isSync = true, syncDate = now` |

---

## 3. Validasi Order Sebelum Push & `validateSyncOrders`

### A. Validasi Order Lokal (`SyncPushOrderHandler`)
- Status `settled`: valid jika `lines.isNotEmpty` **dan** total pembayaran (`double`, dibulatkan 2 desimal) `>=` `order.total` (dibulatkan 2 desimal). *(Memperbaiki bug perbandingan string `.toFixed(2)` pada project legacy.)*
- Status `voided`: valid jika `lines.isNotEmpty`.
- Order yang tidak lolos validasi tidak dikirim ke server dan langsung ditandai `isInvalid = true` di Drift.

### B. Single Order Push & Validate Sync Orders (`SyncService`)
- `SyncService.syncSingleOrder(orderId, force: true)`: mendorong 1 order spesifik (dengan `force: true`, mengabaikan `isSync`/`isInvalid` selama status `settled`/`voided`).
- `SyncService.validateSyncOrders(DateTime date)`: mengambil semua order dengan `isSync == true` pada `closingDate` tanggal tersebut, mengirim ke `POST /sync/validate-order`, lalu me-reset `isSync = false` (chunk 20) untuk setiap ID di `unexistOrderIds` agar dikirim ulang pada siklus push berikutnya.

---

**Lanjut ke:** [04-api-contracts-and-payloads.md](./04-api-contracts-and-payloads.md)
