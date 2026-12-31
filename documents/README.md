# Luna POS Documentation

Folder ini menyimpan seluruh dokumentasi internal yang dibutuhkan untuk pengembangan dan pemeliharaan project **Luna POS (Flutter)**.

## Daftar Dokumentasi

| Folder / Dokumen | Fungsi |
|---|---|
| [`sync/`](./sync/README.md) | Dokumentasi arsitektur & alur kerja aktual fitur **Sync** (`lib/core/sync/`) dan **Product Image Storage** (`lib/core/image_storage/`) di Flutter (Server Mode, tanpa middleware). |
| [`legacy-sync/`](./legacy-sync/README.md) | Catatan, snapshot skema, laporan gap, dan pelacakan paritas fitur terhadap project awal (React Native) — khusus untuk **MainDatabase** dan catatan fitur. |

> **Catatan:** Database lain (`SettingDatabase` dan `MasterDatabase`) dikelola secara mandiri dengan aturan tersendiri di project ini dan tidak di-track di `legacy-sync/`.
