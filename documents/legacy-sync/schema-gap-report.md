# MainDatabase Schema Gap Report (Legacy SQLite vs Flutter Drift)

> File ini di-generate otomatis oleh `python3 scripts/sync_legacy_schema.py --update`.
> Jangan edit manual — untuk menyaring item yang sengaja di-skip atau berbeda nama, edit [`schema-ignore.json`](./schema-ignore.json) lalu jalankan `--update` ulang.

## Ringkasan

| Metrik | Nilai |
|---|---|
| Sumber Snapshot | `dev_db_4731_5722.sqlite` |
| Snapshot Diambil | `2026-12-07T10:34:49Z` |
| Total Tabel di Legacy SQLite | 72 |
| Total Tabel di Drift (`lib/core/database/tables/main/`) | 72 |
| Tabel Cocok (Matched / Aliased) | 72 |
| **Tabel Baru Belum Ada di Drift** | **0** |
| **Tabel Existing dengan Kolom Kurang di Drift** | **0** (0 kolom) |
| Tabel Khusus Drift (Tidak Ada di SQLite) | 0 |
| Item Di-ignore (`schema-ignore.json`) | 0 tabel, 4 kolom |

---

## 1. Tabel Baru Belum Ada di Drift (0)

_Tidak ada tabel baru yang belum diterapkan di Drift._

---

## 2. Kolom Belum Ada di Tabel Drift Existing (0 tabel, 0 kolom)

_Semua tabel yang cocok sudah memiliki kolom lengkap._

---

## Konfigurasi Aktif dari `schema-ignore.json`

### Column Aliases

| Tabel | Kolom SQLite | Kolom Drift |
|---|---|---|
| `outletSettings` | `lastLoginUseId` | `lastLoginUserId` |
| `qrisBankAcquirers` | `createDateUtc` | `createdDateUtc` |
| `qrisBankAcquirers` | `setllementBankName` | `settlementBankName` |
| `qrisPaymentMethods` | `updateDateUtc` | `updatedDateUtc` |

### Ignored Columns

| Tabel | Kolom | Alasan |
|---|---|---|
| `categories` | `categoryId` | Artefak foreign key Sequelize di SQLite legacy; PK adalah id dan relasi ke produk memakai productCategoryRelations |
| `modifiers` | `modifierId` | Artefak foreign key Sequelize di SQLite legacy; PK adalah id |
| `modifiers` | `productId` | Artefak foreign key Sequelize di SQLite legacy; relasi ke produk memakai productModifierRelations |
| `salesTypes` | `salesTypeId` | Kolom redundan legacy Sequelize; PK adalah id |
