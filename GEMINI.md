# Luna POS Project Rules

---

## Architecture & Library Constraints

When writing code for the Luna POS project, adhere to the following library constraints:

1. **State Management**: Use `flutter_bloc` exclusively. Do not use Riverpod, Provider, or GetX.
2. **Dependency Injection**: Use `get_it` and `injectable`. Use the `@injectable` and `@singleton` annotations.
3. **Networking**: Use `dio` along with `retrofit` for generating API clients.
4. **Navigation**: Use `go_router` for routing.
5. **Functional Programming**: Use `dartz` (e.g., `Either`, `Option`) for error handling and return types where appropriate.
6. **Data Models**: Use `equatable` for state and model value equality, and `json_serializable` for JSON parsing.
7. **Code Generation**: All generated files must follow the `.g.dart` or `.freezed.dart` conventions.

---

## Project Structure — Simplified Clean Architecture (Feature First)

This project follows a simplified **Clean Architecture - Feature First** pattern. You MUST adhere to this directory structure when creating or modifying features:

### Global Directory Structure

- `lib/features/`: Contains all app features. Features may be grouped by domain and contain sub-features (e.g., `lib/features/auth/login`).
- `lib/core/`: Contains generic app-level infrastructure (e.g., `di`, `firebase`, `navigation`, `network`, `theme`, `database`).
- `lib/shared/`: Contains shared `widgets`, `utilities`, `services`, and `domain` models used across multiple features.

### Feature Layer Structure

Inside every specific feature or sub-feature (e.g., `lib/features/auth/login/`), maintain three simplified layers:

1. **`data/` Layer**
   - `datasources/`: Remote (API/Firebase) or local (Drift) data sources / services.
   - `models/`: Data models (`json_serializable`/Freezed) that map external data to domain entities.
   - `repositories/`: Concrete repository classes directly (e.g., `LoginRepository` annotated with `@lazySingleton` or `@injectable`). Do **not** create separate abstract repository interfaces. Repositories coordinate datasources, handle errors (e.g., returning `Future<Either<Failure, Entity>>`), and map models to domain entities.

2. **`domain/` Layer**
   - `entities/`: Pure Dart objects representing core business models.
   - _(Do **not** create `domain/repositories/` abstract interfaces or `domain/usecases/` classes — keep the domain layer focused on entities.)_

3. **`presentation/` Layer**
   - `bloc/`: State management (Events, States, and Blocs) using `flutter_bloc`. Blocs directly inject and call concrete repositories from `data/repositories/`.
   - `views/`: _(Opsional, untuk fitur dengan pemisahan layout responsive)_ View terpisah per ukuran layar (`[feature]_compact_view.dart`, `[feature]_expanded_view.dart`, opsional `[feature]_medium_view.dart`).
   - `widgets/`: UI components specific to this feature.
   - `[feature]_page.dart` (or `[feature]_nav_view.dart`): The main UI screen/entrypoint for the feature.

**CRITICAL RULES:**

- **Do NOT bypass the BLoC layer from UI.** Pages and widgets must not call `datasources/` or `repositories/` directly; UI communicates only through `bloc/`.
- **Blocs communicate directly with concrete repositories** in `data/repositories/` and work with `domain/entities/`.
- **Keep `domain/entities/` independent** of `data/` and `presentation/` (pure Dart objects without Flutter UI, Drift, or Retrofit dependencies).

---

## Local Database Stack

The local database for this Flutter project is **Drift**. Firestore is still retained and used for certain cloud/remote features, but all local, offline-first data must be stored in Drift.

### Database Implementation Guidelines

1. **Multi-Database Support**: The app uses a multi-database architecture where each outlet or user may have their own database. Therefore, database connections MUST accept a dynamic `databaseName` parameter. Never hardcode the database name.
2. **Cross-Platform Readiness**: This project targets Web, Windows, Android, and iOS. You MUST configure Drift using conditional exports to support both Native (via `NativeDatabase` + `sqlite3_flutter_libs`) and Web (via `WasmDatabase`).
3. **Web Support (WasmDatabase)**: On the web platform, use `WasmDatabase.open` pointing to `sqlite3.wasm` and `drift_worker.dart.js`.
4. **Code Generation**: Use `build_runner` to generate Drift tables and DAOs.
5. **Direct Local Connection**: Do NOT create or use any local backend service to manage the local database. The Flutter app connects directly to the local Drift databases from the Data layer.

### Connection Setup Reference

When creating the database connection, always use a multi-platform structure with conditional exports.

**1. Shared Interface (`connection.dart`)**

```dart
export 'connection_unsupported.dart'
  if (dart.library.ffi) 'connection_native.dart'
  if (dart.library.html) 'connection_web.dart';
```

**2. Web Implementation (`connection_web.dart`)**

```dart
import 'package:drift/wasm.dart';
import 'package:drift/drift.dart';

DatabaseConnection connectDatabase(String dbName) {
  return DatabaseConnection.delayed(Future(() async {
    final result = await WasmDatabase.open(
      databaseName: dbName,
      sqlite3Uri: Uri.parse('sqlite3.wasm'),
      driftWorkerUri: Uri.parse('drift_worker.dart.js'),
    );

    if (result.missingFeatures.isNotEmpty) {
      print('Using ${result.chosenImplementation} due to missing browser features: ${result.missingFeatures}');
    }
    return result.resolvedExecutor;
  }));
}
```

**3. Native Implementation (`connection_native.dart`)**

```dart
import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';
import 'package:sqlite3_flutter_libs/sqlite3_flutter_libs.dart';

DatabaseConnection connectDatabase(String dbName) {
  return DatabaseConnection.delayed(Future(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, '$dbName.sqlite'));

    if (Platform.isAndroid) {
      await applyWorkaroundToOpenSqlite3OnOldAndroidVersions();
    }

    final cachebase = (await getTemporaryDirectory()).path;
    sqlite3.tempDirectory = cachebase;

    return NativeDatabase.createInBackground(file);
  }));
}
```

### Database Architecture & App Database Manager

The application manages direct connections for three different local databases through `AppDatabaseManager` (`lib/core/database/app_database_manager.dart`).

#### 1. SettingDatabase

- **Purpose**: Stores User/Tenant data when the user logs in.

#### 2. MasterDatabase

- **Purpose**: A static database sourced from the application's assets. It is used to store static data to help application functionality.

#### 3. MainDatabase

- **Purpose**: The primary database that stores data for Point-of-Sales needs.
- **Usage Constraints**:
  - It can only be used after the User/Tenant has completed the outlet login (2-step login process: normal username/password login -> select outlet).
  - This is a multi-database system. The connection to `MainDatabase` is done manually and depends on the outlet chosen by the user (a user can have more than one outlet).

---

## L10n (Localization) Rules

### Mandatory Usage

- **WAJIB** menggunakan `AppLocalizations.of(context)!` (dialiaskan `l10n`) untuk **semua** teks yang tampil ke pengguna.
- **DILARANG** menggunakan hardcoded string dalam widget, misalnya:
  - ❌ `Text('Simpan')`
  - ✅ `Text(l10n.btn_save)`

### Cara Mengakses L10n

Selalu buat alias lokal `l10n` di dalam fungsi `build`:

```dart
@override
Widget build(BuildContext context) {
  final l10n = AppLocalizations.of(context)!;
  return Text(l10n.btn_save);
}
```

### Konvensi Penamaan Key ARB

Key ARB menggunakan format **`prefix_camelCase` berbahasa Inggris**:

| Prefix   | Kategori      | Kapan digunakan                                                                           | Contoh Key            | Contoh Nilai                                           |
| -------- | ------------- | ----------------------------------------------------------------------------------------- | --------------------- | ------------------------------------------------------ |
| `title_` | Judul halaman | Heading/title utama sebuah halaman atau dialog                                            | `title_orderList`     | `"Daftar Order"`                                       |
| `lbl_`   | Label         | Teks label dengan _WordCapitalize_ (huruf besar tiap kata)                                | `lbl_transactionDate` | `"Tanggal Transaksi"`                                  |
| `txt_`   | Text          | Teks biasa tanpa aturan kapitalisasi khusus                                               | `txt_welcomeBack`     | `"Selamat datang kembali!"`                            |
| `btn_`   | Button        | Teks pada tombol — dipisah dari `lbl_`/`txt_` karena bisa berbeda pengucapan antar bahasa | `btn_save`            | `"Simpan"`                                             |
| `msg_`   | Message       | Pesan non-error seperti isi dialog, konfirmasi, snackbar, atau notifikasi informasi       | `msg_confirmDelete`   | `"Apakah Anda yakin ingin menghapus data ini?"`        |
| `err_`   | Error message | Pesan error atau validasi                                                                 | `err_invalidEmail`    | `"Alamat email tidak valid"`                           |
| `desc_`  | Description   | Kalimat panjang agar key tidak terlalu panjang                                            | `desc_forgotPassword` | `"Untuk mereset kata sandi, masukkan alamat email..."` |

### Format Penulisan di ARB

Setiap key **harus disertai** metadata `@key` dengan `description`:

```json
"btn_save": "Simpan",
"@btn_save": { "description": "Save button" },

"lbl_transactionDate": "Tanggal Transaksi",
"@lbl_transactionDate": { "description": "Transaction date label" },

"msg_confirmDelete": "Apakah Anda yakin ingin menghapus data ini?",
"@msg_confirmDelete": { "description": "Confirmation message before deleting data" },

"err_invalidEmail": "Alamat email tidak valid",
"@err_invalidEmail": { "description": "Invalid email error message" },

"desc_forgotPassword": "Untuk mereset kata sandi, masukkan alamat email yang Anda gunakan untuk login ke Luna. Link akan dikirim ke email Anda untuk mengatur ulang kata sandi",
"@desc_forgotPassword": { "description": "Forgot password instruction" }
```

Untuk string dengan **placeholder (interpolasi)**:

```json
"txt_totalItem": "Total ({count} items)",
"@txt_totalItem": {
  "description": "Total with item count",
  "placeholders": { "count": { "type": "int" } }
}
```

Dipanggil di Dart sebagai: `l10n.txt_totalItem(cartItems.length)`

Tipe placeholder yang valid: `String`, `int`, `double`, `DateTime`.

### Aturan saat Menambah String Baru

1. Tambahkan key baru ke **`lib/l10n/intl_id.arb`** (Bahasa Indonesia, wajib diisi).
2. Tambahkan key yang sama ke **`lib/l10n/intl_en.arb`** (Bahasa Inggris, terjemahkan).
3. Setiap key harus memiliki metadata `@key` beserta field `description`.
4. Jalankan `flutter gen-l10n` untuk meng-_generate_ ulang `app_localizations.dart`.

### Penggunaan pada Widget

```dart
// Stateless
class MyWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ElevatedButton(
      onPressed: () {},
      child: Text(l10n.btn_save),
    );
  }
}

// Stateful
class _MyState extends State<MyWidget> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Text(l10n.txt_welcomeBack);
  }
}
```

---

## Loading State Rules (`loader_overlay` & `AppLoadingWidget`)

### Default: Fullscreen Global Loader Overlay (Proses Krusial)

- **Secara default**, setiap proses/aksi krusial (mis. login, pilih outlet, verifikasi PIN, simpan/hapus data, pembayaran, koneksi/cetak printer, sinkronisasi) **WAJIB** menggunakan fullscreen `GlobalLoaderOverlay` yang sudah dikonfigurasi di `lib/app.dart` dengan widget `AppLoadingWidget` (`lib/shared/widgets/widgets/app_loading_widget.dart`) agar pengguna tidak dapat melakukan aksi lain selama proses berlangsung.
- Panggil `context.loaderOverlay.show()` (atau `context.loaderOverlay.show(progress: 'Pesan kustom')`) saat state loading dimulai, dan selalu tutup dengan `if (context.loaderOverlay.visible) context.loaderOverlay.hide();` saat proses selesai/gagal serta **sebelum** melakukan navigasi route.
- **Jangan** membuat wrapper `LoaderOverlay(...)` lokal baru di halaman atau dialog (cukup gunakan `GlobalLoaderOverlay` dari `lib/app.dart`), dan **jangan** menambah spinner ganda di dalam tombol jika fullscreen overlay sudah aktif (cukup disable tombolnya).

### Pengecualian (Excluded — Gunakan Loading Inline)

Loading berikut **tidak** boleh menggunakan fullscreen `GlobalLoaderOverlay` agar tidak memblokir interaksi halaman:

- Loading data list atau grid (mis. daftar outlet, daftar user POS, daftar produk, daftar transaksi).
- Pagination / infinite scroll dan live search / filter.
- Initial load data tampilan tab/section (mis. tab Settings) yang bukan aksi mutasi krusial.

---

## Shared Widget Usage Rules

### `SearchInputWidget` (`lib/shared/widgets/widgets/text_field/search_input_widget.dart`)

- Saat menggunakan `SearchInputWidget`, **WAJIB** menggunakan nilai default `debounceDuration` yaitu **`350ms`** (jangan mengisi/meng-override parameter `debounceDuration` kecuali diminta secara eksplisit oleh pengguna).
- Pertahankan nilai default `debounceDuration = const Duration(milliseconds: 350)` pada definisi `SearchInputWidget`.

---

## Responsive Layout Rules (`ResponsiveLayout`)

- Setiap kali membuat atau merefactor halaman yang memisahkan tampilan versi **portrait / sempit** dan **landscape / lebar**, **WAJIB** menggunakan widget `ResponsiveLayout` (`lib/shared/widgets/responsive/responsive_layout.dart`) — jangan membuat pengecekan manual `OrientationBuilder` atau `MediaQuery.orientationOf` terpisah.
- Ikuti pola struktur dan penamaan seperti pada fitur Login (`lib/features/auth/login/presentation/`):
  - **`[feature]_page.dart`**: Menyediakan `BlocProvider`, `BlocListener`, controller/state lokal, dan komponen bersama (mis. `_buildForm()`), lalu merender `ResponsiveLayout(compact: ..., expanded: ...)` (dan opsional `medium: ...`).
  - **`presentation/views/[feature]_compact_view.dart`**: Layout untuk layar sempit / portrait (`compact`).
  - **`presentation/views/[feature]_expanded_view.dart`**: Layout untuk layar lebar / landscape (`expanded`, `width >= 840 && width > height`).
  - **`presentation/widgets/`**: Komponen UI bersama yang di-inject ke `compact` dan `expanded` view agar state dan business logic tidak terduplikasi.
