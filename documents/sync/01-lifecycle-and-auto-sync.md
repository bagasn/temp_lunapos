# 01 — Lifecycle Aplikasi, Pre-Sync Guards & Auto-Sync Scheduler

**Navigasi:** [Index (README)](./README.md) | **01. Lifecycle & Auto-Sync** | [02. Pull & Image Storage](./02-pull-and-image-storage.md) | [03. Push & Manual Sync](./03-push-and-manual-sync.md) | [04. API Contracts & Payloads](./04-api-contracts-and-payloads.md)

---

## 1. Alur Lifecycle Aplikasi (Server Mode Only)

```mermaid
sequenceDiagram
    actor User
    participant Boot as BootPage
    participant Outlet as AuthOutletBloc
    participant Setting as SettingSystemBloc
    participant Auto as AutoSyncService
    participant Sync as SyncService
    participant Cloud as Cloud API

    Note over Boot,Cloud: Skenario 1: Normal Boot (Sudah Login & Punya Active Outlet)
    User->>Boot: Buka Aplikasi
    Boot->>Auto: start() (jadwalkan timer 3 menit)
    Boot--)Sync: unawaited executePull(force: false, source: boot)
    Note right of Boot: Non-blocking agar app tetap bisa masuk saat offline

    Note over Outlet,Cloud: Skenario 2: Pilih Outlet Pertama Kali / Ganti Outlet
    User->>Outlet: Pilih Outlet
    Outlet->>Outlet: AuthOutletRepository.selectOutlet() (buka MainDatabase)
    Outlet->>Sync: await executePull(force: true, source: selectOutlet)
    Sync->>Cloud: GET /outlet/v1/outlet-info + 3 endpoint Pull (/v2, /product, /promo)
    Cloud-->>Sync: Data lengkap
    Sync-->>Outlet: Right(SyncResult)
    Outlet->>Auto: start()

    Note over Setting,Cloud: Skenario 3: Ganti Outlet / Logout
    User->>Setting: Konfirmasi Ganti Outlet / Logout
    Setting->>Auto: stop() (cancel Timer & reset retry counter)
    Setting->>Setting: closeMainDatabase() & clear preferences
```

---

## 2. Concurrency Lock & Anti-Tabrakan (`SyncService`)

`SyncService` didaftarkan sebagai **`@singleton`** di `get_it`, sehingga seluruh aplikasi (Auto-Sync, Manual-Sync, Boot, Select Outlet) berbagi **1 instance** dan **1 flag lock** (`_isSyncing`).

| Sumber Pemicu (`SyncTriggerSource`) | Method | Perilaku Jika `_isSyncing == true` |
| --- | --- | --- |
| `manual` / `boot` / `selectOutlet` | `executeSync`, `executePull`, `executePush` | Mengembalikan `Left(SyncFailure.ongoing())` tanpa membatalkan proses sync yang sedang berjalan. |
| `auto` | `executeScheduledSync()` | Mengembalikan `Right(SyncResult.skipped())` (tidak menambah `consecutiveFailures` dan tidak menampilkan error), lalu `AutoSyncService` menjadwalkan siklus timer berikutnya. |

Blok `finally` pada `_runSync()` menjamin `_isSyncing` **selalu** di-reset menjadi `false` walaupun terjadi exception.

---

## 3. Urutan Pre-Sync Guards (`SyncService._runSync`)

```mermaid
flowchart TD
    Start(["Panggilan Sync"]) --> G1{"1. _isSyncing == true?"}
    G1 -- "Ya (auto)" --> Skip["Return Right(SyncResult.skipped())"]
    G1 -- "Ya (manual/lainnya)" --> FailLock["Return Left(SyncFailure.ongoing)"]
    G1 -- "Tidak" --> Lock["Set _isSyncing = true"]

    Lock --> G2{"2. hasActiveOutlet && mainDb != null?"}
    G2 -- "Tidak" --> FailDb["Emit SyncFailedEvent + Return Left(noActiveOutlet / databaseNotReady)"]

    G2 -- "Ya" --> G3{"3. NetworkChecker.hasInternetConnection()?"}
    G3 -- "false" --> FailNet["Emit SyncFailedEvent + Return Left(SyncFailure.noInternet)"]

    G3 -- "true" --> G4["4. GET /outlet/v1/outlet-info"]
    G4 --> PersistSusp["Update tableOutletSetting.isSuspended (id=1)"]
    PersistSusp --> IsSusp{"isSuspended == true?"}
    IsSusp -- "Ya" --> FailSusp["Emit OutletSuspendedEvent + SyncFailedEvent + Return Left(outletSuspended)"]
    IsSusp -- "Tidak" --> UnsuspCheck["Jika sebelumnya suspended -> Emit OutletUnsuspendedEvent"]

    UnsuspCheck --> EmitStart["Emit SyncStartedEvent"]
    EmitStart --> DoPull{"pull == true?"}
    DoPull -- "Ya" --> Pull["SyncPullHandler.executePull(db, force)"]
    DoPull -- "Tidak" --> DoPush{"push == true?"}
    Pull --> DoPush
    DoPush -- "Ya" --> Push["SyncPushHandler.executePush(db)"]
    DoPush -- "Tidak" --> Done["Emit SyncCompletedEvent + Return Right(SyncResult)"]
    Push --> Done

    FailDb --> Unlock["finally: _isSyncing = false"]
    FailNet --> Unlock
    FailSusp --> Unlock
    Done --> Unlock
```

> **Peningkatan dibanding Legacy:** Pengecekan koneksi internet (`NetworkChecker`) dijalankan **sebelum** panggilan HTTP `GET /outlet/v1/outlet-info` agar perangkat offline gagal secara instan tanpa menunggu timeout HTTP.

---

## 4. Mekanisme Auto-Sync Scheduler (`AutoSyncService`)

`AutoSyncService` adalah `@singleton` yang memakai **one-shot recursive `Timer`** (bukan `Timer.periodic`), sehingga jeda waktu **selalu dihitung ulang setelah eksekusi sync selesai** (tidak akan pernah menumpuk).

### Aturan Interval

| Kondisi `_consecutiveFailures` | Interval Timer Berikutnya |
| --- | --- |
| `0` (Normal / setelah sukses) | **3 menit** (`Duration(minutes: 3)`) |
| `1` s/d `9` (Gagal sementara) | **30 detik** (`Duration(seconds: 30)`) |
| `>= 10` (Gagal berkepanjangan) | Kembali ke **3 menit** (`Duration(minutes: 3)`) |

- Jika `executeScheduledSync()` mengembalikan `Right(SyncResult(skipped: true))`, `_consecutiveFailures` **tidak diubah**.
- Jika `hasActiveOutlet` menjadi `false` di tengah siklus, scheduler otomatis memanggil `stop()`.
- `stop()` membatalkan `Timer`, mengeset `_isRunning = false`, me-reset `_consecutiveFailures = 0`, dan memancarkan `SyncSchedulerStoppedEvent`.

---

## 5. Broadcast Events & Status Stream (`SyncService`)

Pengganti WebSocket Socket.IO legacy:

- `SyncService.events` (`Stream<SyncEvent>` broadcast):
  - `SyncStartedEvent(source, pull, push, force)`
  - `SyncCompletedEvent(source, result)` — dipakai `SettingSystemBloc` untuk memperbarui tampilan `lastSyncTime` secara otomatis.
  - `SyncFailedEvent(source, failure)`
  - `OutletSuspendedEvent()`
  - `OutletUnsuspendedEvent()`
  - `SyncSchedulerStartedEvent(nextInterval)`
  - `SyncSchedulerStoppedEvent()`
- `SyncService.statusStream` (`Stream<SyncStatus>` broadcast) & `SyncService.currentStatus`:
  - Menyimpan snapshot terkini: `isSyncing`, `phase` (`idle`, `checkingGuards`, `pulling`, `downloadingImages`, `pushing`, `success`, `failed`), `source`, `isOutletSuspended`, `lastSyncTime`, `lastError`.

---

**Lanjut ke:** [02-pull-and-image-storage.md](./02-pull-and-image-storage.md)
