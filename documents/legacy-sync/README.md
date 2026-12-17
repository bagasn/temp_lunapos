# Legacy Sync — Tracking Perubahan Project Awal (MainDatabase & Fitur)

Folder ini digunakan untuk menjaga *awareness* terhadap perkembangan project awal (React Native) — baik perubahan skema local **MainDatabase** maupun perubahan fitur — agar dapat dievaluasi dan diterapkan secara bertahap ke project Flutter ini.

> **Cakupan:** Pelacakan skema otomatis di sini **khusus untuk `MainDatabase`**. `SettingDatabase` dan `MasterDatabase` dikelola mandiri mengikuti arsitektur project Flutter ini. Tabel internal migrasi project lama (`SequelizeMeta`) juga diabaikan secara otomatis karena project ini menggunakan metode migrasi sendiri.

---

## Struktur File

| File | Dikelola oleh | Fungsi |
|---|---|---|
| [`snapshots/main_schema.json`](./snapshots/main_schema.json) | Otomatis (`--update`) | Snapshot struktur tabel, kolom, dan indeks dari file `.sqlite` MainDatabase terbaru di `.dummy/`. Ter-track di Git meski `.dummy/` di-ignore. |
| [`schema-changelog.md`](./schema-changelog.md) | Otomatis (`--update`) | Log kronologis perubahan antar snapshot (tabel/kolom ditambah, diubah, atau dihapus). |
| [`schema-gap-report.md`](./schema-gap-report.md) | Otomatis (`--update`) | Perbandingan terkini antara snapshot `main_schema.json` vs definisi Drift di `lib/core/database/tables/main/`, sudah difilter dengan `schema-ignore.json`. |
| [`schema-ignore.json`](./schema-ignore.json) | Manual | Daftar alias nama tabel/kolom serta tabel/kolom yang sengaja di-skip/berbeda di Flutter beserta alasannya agar gap report bebas noise. |
| [`feature-parity-tracker.md`](./feature-parity-tracker.md) | Manual | Daftar fitur yang terdeteksi dari perubahan DB maupun catatan fitur non-DB (UI/flow/API), lengkap dengan status keputusan (`Todo`, `In Progress`, `Adopted`, `Adapted`, `Skipped`). |

---

## Alur Kerja (Setiap Ada Update `.sqlite` Baru)

### 1. Letakkan Dump MainDatabase Terbaru ke `.dummy/`
Salin file `.sqlite` MainDatabase terbaru dari project awal ke folder `.dummy/` (folder ini di-ignore oleh Git).
- Skrip otomatis mendeteksi file `.sqlite` terbaru di `.dummy/` yang bukan `setting`/`master` (atau tentukan manual dengan `--file`).

### 2. Preview Perubahan (`--compare`, Read-Only)
Jalankan dari root project untuk melihat perubahan tanpa memodifikasi file dokumentasi:
```bash
python3 scripts/sync_legacy_schema.py --compare
```
Atau dengan path file spesifik:
```bash
python3 scripts/sync_legacy_schema.py --file .dummy/dev_db_xxxx.sqlite --compare
```

Output akan menampilkan:
1. **Delta vs Snapshot Sebelumnya**: tabel baru/hilang, dan kolom baru/hilang/berubah sejak pengecekan terakhir.
2. **Gap vs Drift Saat Ini**: tabel/kolom yang belum ada di `lib/core/database/tables/main/`.

### 3. Simpan Snapshot & Perbarui Laporan (`--update`)
Jika hasil preview sudah sesuai, jalankan:
```bash
python3 scripts/sync_legacy_schema.py --update
```
Perintah ini akan:
- Memperbarui `snapshots/main_schema.json` (hanya jika ada perubahan skema).
- Menambahkan entri bertanggal baru ke `schema-changelog.md` (idempotent — tidak membuat duplikat jika tidak ada perubahan).
- Me-regenerate `schema-gap-report.md` sesuai kondisi Drift terkini.

### 4. Triage & Catat Keputusan
- Buka [`schema-gap-report.md`](./schema-gap-report.md) untuk meninjau tabel/kolom yang belum diterapkan di Drift.
- Kelompokkan temuan baru ke [`feature-parity-tracker.md`](./feature-parity-tracker.md) dan tentukan statusnya (`🔴 Todo`, `🟡 In Progress`, `🟢 Adopted`, `🔵 Adapted`, atau `⚪ Skipped`).
- Jika ada tabel/kolom yang **sengaja tidak diadopsi** atau **berbeda nama** di Flutter, tambahkan ke [`schema-ignore.json`](./schema-ignore.json) beserta alasannya, lalu jalankan `--update` lagi agar hilang dari daftar gap aktif.

### 5. Setelah Mengimplementasikan Perubahan di Drift
Setiap kali Anda selesai menambahkan tabel/kolom ke `lib/core/database/tables/main/`, jalankan:
```bash
python3 scripts/sync_legacy_schema.py --update
```
untuk me-refresh `schema-gap-report.md`, lalu ubah status fitur terkait di `feature-parity-tracker.md` menjadi `🟢 Adopted` (atau `🔵 Adapted`).

---

## Menggunakan `schema-ignore.json`

```json
{
  "tableAliases": {
    "namaTabelDiSqlite": "namaTabelDiDrift"
  },
  "columnAliases": {
    "namaTabelDiSqlite": {
      "namaKolomDiSqlite": "namaKolomDiDrift"
    }
  },
  "ignoredTables": {
    "namaTabelDiSqlite": {
      "reason": "Alasan mengapa tabel ini tidak diperlukan / berbeda desain di Flutter"
    }
  },
  "ignoredColumns": {
    "namaTabelDiSqlite": {
      "namaKolomDiSqlite": {
        "reason": "Alasan mengapa kolom ini tidak diperlukan di Flutter"
      }
    }
  }
}
```
