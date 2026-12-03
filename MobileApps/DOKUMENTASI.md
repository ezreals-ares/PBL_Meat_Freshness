# 🥩 MeatFresh AI — Dokumentasi Proyek Lengkap

> Aplikasi Flutter untuk **deteksi kesegaran daging** menggunakan kamera & API FastAPI (SVM / Support Vector Machine), dengan antarmuka **Modern Soft-Elevated (Fresh Meat Culinary)** dan arsitektur **Clean Architecture + SOLID**.

---

## Daftar Isi

1. [Gambaran Umum Aplikasi](#1-gambaran-umum-aplikasi)
2. [Teknologi & Dependensi](#2-teknologi--dependensi)
3. [Struktur Folder (Project Tree)](#3-struktur-folder-project-tree)
4. [Arsitektur Aplikasi](#4-arsitektur-aplikasi)
5. [Penjelasan Setiap File](#5-penjelasan-setiap-file)
   - [Entry Point](#-entry-point)
   - [Core Layer](#-core-layer)
   - [Data Layer — API (FastAPI + Dio)](#-data-layer--api-fastapi--dio)
   - [Data Layer — Database (SQLite)](#-data-layer--database-sqlite)
   - [Data Layer — Models & Errors](#-data-layer--models--errors)
   - [Data Layer — Repository](#-data-layer--repository)
   - [Domain Layer](#-domain-layer)
   - [Presentation Layer — Providers](#-presentation-layer--providers-state-management)
   - [Presentation Layer — Screens & Theme](#-presentation-layer--screens--theme)
   - [Presentation Layer — Widgets](#-presentation-layer--widgets)
   - [Tests](#-tests)
6. [Alur Kerja Aplikasi](#6-alur-kerja-aplikasi)
7. [Database Schema](#7-database-schema)
8. [Sistem Desain (Fresh Meat Culinary)](#8-sistem-desain-fresh-meat-culinary)
9. [Refactor Clean Architecture, SOLID & Integrasi API](#9-refactor-clean-architecture-solid--integrasi-api)
10. [Status Pengembangan & TODO](#10-status-pengembangan--todo)
11. [Audit Kelayakan Produksi & Rencana Perbaikan](#11-audit-kelayakan-produksi--rencana-perbaikan)

---

## 1. Gambaran Umum Aplikasi

**MeatFresh AI** adalah aplikasi mobile berbasis Flutter yang membantu pengguna mendeteksi kesegaran daging secara visual menggunakan kamera atau galeri smartphone. Gambar dikirim ke backend **FastAPI** (`/predict/svm`) untuk divalidasi dan diklasifikasikan ke dalam tiga kategori kesegaran (serta status penolakan jika objek bukan daging):

| Label | Kode | Emoji | Warna |
|-------|------|-------|-------|
| Segar | `fresh` | ✅ | Hijau Rosemary (`#1E8E5A`) |
| Setengah Segar | `half_fresh` | ⚠️ | Kuning Emas (`#F5B81E`) |
| Busuk | `spoiled` | ⛔ | Merah Peringatan (`#D9363E`) |
| Bukan Daging *(ditolak)* | `non_meat` | 🚫 | Burgundy (`#5C242C`) |

Hasil scan daging yang valid dan salinan gambarnya disimpan secara lokal menggunakan **SQLite** sehingga riwayat tetap tersedia secara offline. Untuk objek `non_meat`, file salinan langsung dihapus dan hasil tidak dimasukkan ke riwayat.

---

## 2. Teknologi & Dependensi

| Package | Versi | Kegunaan |
|---------|-------|---------|
| `flutter` | SDK | Framework UI utama |
| `dio` | ^5.11.1 | HTTP client untuk request multipart ke API FastAPI |
| `provider` | ^6.1.5 | State management (`ChangeNotifier`) |
| `sqflite` | ^2.4.2 | Database SQLite lokal |
| `path` | ^1.9.1 | Utilitas path file |
| `path_provider` | ^2.1.5 | Akses direktori sistem (`Documents`, App Data) |
| `image_picker` | ^1.1.2 | Ambil foto dari kamera cadangan / pilih dari galeri |
| `camera` | ^0.12.1 | Live camera viewfinder langsung di halaman Pindai |
| `permission_handler` | ^11.3.1 | Manajemen izin kamera & storage |
| `google_fonts` | ^6.2.1 | Font SpaceGrotesk & PlusJakartaSans |
| `intl` | ^0.19.0 | Format tanggal & waktu |
| `cupertino_icons` | ^1.0.8 | Ikon iOS-style cadangan |

**Dev dependencies:**
- `flutter_lints` ^6.0.0 — Enforces Dart best practices
- `flutter_test` — Unit & widget testing

---

## 3. Struktur Folder (Project Tree)

```text
MobileApps/
│
├── lib/                                   ← Source code utama Flutter (Dart)
│   ├── main.dart                          ← Entry point + wiring DI terpusat
│   ├── app.dart                           ← Root widget MaterialApp
│   │
│   ├── core/                              ← Fondasi murni Dart lintas layer
│   │   ├── cancellation.dart              ← Sinyal pembatalan murni Dart (`CancellationSignal`)
│   │   ├── constants.dart                 ← Konstanta global (label, threshold, disclaimer)
│   │   ├── failures.dart                  ← Sealed class Failure (Network, Server, Local, Validation, Cancelled)
│   │   └── format.dart                    ← Fungsi murni pemformatan tanggal
│   │
│   ├── data/                              ← Layer akses data (API, SQLite, Storage)
│   │   ├── api/                           ← FastAPI + Dio
│   │   │   ├── api_endpoints.dart         ← Base URL, endpoint /predict/svm, timeout
│   │   │   ├── dio_client.dart            ← Factory konfigurasi Dio (BaseOptions)
│   │   │   └── meat_prediction_remote_datasource.dart  ← Upload multipart & mapping DioException
│   │   ├── db/                            ← SQLite
│   │   │   ├── db_helper.dart             ← Singleton DB, buat schema tabel
│   │   │   └── classification_dao.dart    ← CRUD operations ke tabel DB
│   │   ├── errors/
│   │   │   └── app_exceptions.dart        ← Exception internal khusus Data Layer
│   │   ├── models/                        ← Mapper eksternal (JSON & SQLite)
│   │   │   ├── classification_model.dart  ← Model SQLite + konversi toEntity()
│   │   │   ├── llm_advice_model.dart      ← Parsing JSON /llm/advice (Gemini)
│   │   │   ├── model_type_codec.dart      ← Codec murni Dart ('svm' ↔ enum)
│   │   │   └── prediction_response_model.dart ← Parsing JSON FastAPI + normalisasi label
│   │   └── repositories/                  ← Implementasi kontrak domain (konversi Exception → Failure)
│   │       ├── local_ftue_preferences_repository.dart ← Persistensi status FTUE (JSON lokal)
│   │       ├── sqlite_classification_repository.dart  ← SqliteClassificationRepository
│   │       ├── local_image_storage_repository.dart    ← LocalImageStorageRepository
│   │       ├── remote_llm_advice_repository.dart      ← RemoteLlmAdviceRepository
│   │       ├── remote_meat_classifier_repository.dart ← RemoteMeatClassifierRepository
│   │       └── remote_server_health_repository.dart   ← RemoteServerHealthRepository
│   │
│   ├── domain/                            ← Business logic & kontrak (100% murni Dart)
│   │   ├── models/
│   │   │   ├── classification_result.dart ← Entity utama hasil klasifikasi
│   │   │   ├── ftue_preferences.dart      ← Entity preferensi panduan FTUE
│   │   │   ├── llm_advice.dart            ← Entity rekomendasi AI Gemini
│   │   │   ├── prediction_model_type.dart ← Enum identitas model AI (svm)
│   │   │   └── prediction_output.dart     ← Entity output prediksi dari classifier
│   │   ├── repositories/                  ← Kontrak abstrak (mengembalikan Record + Failure)
│   │   │   ├── classification_repository.dart
│   │   │   ├── ftue_preferences_repository.dart
│   │   │   ├── image_storage_repository.dart
│   │   │   ├── llm_advice_repository.dart
│   │   │   ├── meat_classifier_repository.dart
│   │   │   └── server_health_repository.dart
│   │   └── usecases/
│   │       └── analyze_meat_usecase.dart  ← Orkestrasi prediksi AI → simpan gambar & riwayat
│   │
│   └── presentation/                      ← Layer UI (bebas Dio, SQLite, & Data Layer)
│       ├── shell_screen.dart              ← Wrapper navigasi (Bottom Nav Bar) + refresh riwayat
│       ├── home/
│       │   ├── home_screen.dart           ← Orkestrator halaman beranda
│       │   └── widgets/
│       │       ├── home_hero_card.dart    ← Hero foto daging segar + CTA Mulai Cek
│       │       └── home_section_cards.dart ← Kartu aksi cepat & rekomendasi penyimpanan
│   │       ├── capture/
│   │       │   ├── capture_camera_service.dart ← Abstraksi & kontrol live camera viewfinder
│   │       │   ├── capture_screen.dart        ← Pengambilan foto live camera & galeri
│   │       │   ├── scan_flow_helper.dart      ← Helper bersama alur galeri → pratinjau → analisis
│   │       │   └── widgets/
│   │       │       ├── capture_action_card.dart ← Kartu tombol Kamera & Galeri
│   │       │       └── capture_viewfinder.dart ← Viewfinder live camera, standby MULAI KAMERA, flash, tap-to-focus
│   │       ├── preview/
│   │       │   └── preview_screen.dart        ← Pratinjau foto sebelum analisis
│   │       ├── result/
│   │       │   ├── result_screen.dart         ← Orkestrator tampilan hasil / penolakan non-daging
│   │       │   └── widgets/                   ← Sub-widget hasil (Verdict, Confidence, Probabilities, Non-Meat, Preview, Tombol)
│   │       │       ├── ai_markdown_text.dart  ← Renderer Markdown ringan untuk jawaban Gemini
│   │       │       ├── ask_ai_section.dart    ← Kartu & bottom sheet Tanya AI Gemini
│   │       │       ├── freshness_result_cards.dart
│   │       │       ├── non_meat_rejection_view.dart
│   │       │       ├── result_action_button.dart
│   │       │       └── result_image_preview.dart
│   │       ├── history/
│   │       │   ├── history_screen.dart        ← Daftar riwayat SliverList, 4 filter status, & multi-select/hapus
│   │       │   └── widgets/
│   │       │       └── history_card.dart      ← Kartu riwayat dengan thumbnail cacheWidth & mode pilih
│   │       ├── settings/
│   │       │   ├── settings_screen.dart       ← Halaman Pengaturan (model default, status server, izin, FTUE, panduan)
│   │       │   └── widgets/
│   │       │       └── settings_cards.dart    ← Kartu seksi Pengaturan (DefaultModel, ServerStatus, Permissions, Ftue, Guide, About)
│   │       ├── providers/                     ← State management
│   │       │   ├── ftue_provider.dart         ← State panduan Coach Marks FTUE
│   │       │   ├── scan_provider.dart         ← State alur scan [DI via AnalyzeMeatUseCase]
│   │       │   └── history_provider.dart      ← State halaman riwayat [DI via ClassificationRepository]
│   │       ├── theme/                         ← Desain sistem & ekstensi UI
│   │       │   ├── theme.dart                 ← Palet warna Fresh Meat Culinary & tema Material 3
│   │       │   └── result_ui_ext.dart         ← Extension UI (statusColor, statusIcon, statusAdvice)
│   │       └── widgets/                       ← Komponen UI reusable lintas screen
│   │           ├── coach_mark_overlay.dart    ← Overlay spotlight & tooltip FTUE Coach Marks
│   │           ├── curved_app_bar.dart        ← Header burgundy melengkung (Preview & Result)
│           ├── loading_overlay.dart       ← Overlay loading modern (`AppLoadingOverlay`)
│           ├── pressable_scale.dart       ← Pembungkus tekan interaktif (`AnimatedScale` + haptic)
│           ├── safety_notice_card.dart    ← Kartu catatan keamanan pangan reusable
│           ├── status_badge.dart          ← Badge pill status kesegaran (`StatusBadge`)
│           └── vector_illustrations.dart  ← CustomPainter latar viewfinder & empty state
│
├── android/                               ← Konfigurasi Android native (izin CAMERA, STORAGE, INTERNET)
├── assets/
│   ├── images/
│   │   ├── hero_fresh_meat.jpg            ← Foto hero daging segar untuk Beranda
│   │   └── icon_app.png                   ← Ikon aplikasi (header Beranda & launcher)
│   └── model/                             ← Direktori asset model
├── test/                                  ← Unit & widget tests (135 test)
│   ├── analyze_meat_usecase_test.dart
│   ├── ask_ai_section_test.dart
│   ├── capture_screen_test.dart
│   ├── classification_model_test.dart
│   ├── domain_models_test.dart
│   ├── format_test.dart
│   ├── ftue_coach_mark_test.dart
│   ├── history_screen_test.dart
│   ├── local_image_storage_repository_test.dart
│   ├── prediction_response_model_test.dart
│   ├── providers_race_test.dart
│   ├── redesign_screens_test.dart
│   ├── remote_meat_classifier_repository_test.dart
│   ├── scan_cancel_flow_test.dart
│   ├── settings_screen_test.dart
│   ├── sqlite_classification_repository_test.dart
│   └── widget_test.dart
├── pubspec.yaml                           ← Deklarasi dependensi & assets
├── pubspec.lock                           ← Lock file versi dependensi
├── analysis_options.yaml                  ← Konfigurasi lint Dart
├── env.example.json                       ← Template --dart-define-from-file untuk build/run
├── BUILDGUIDE.md                          ← Panduan konfigurasi & build APK (debug/release)
└── DOKUMENTASI.md                         ← File ini
```

---

## 4. Arsitektur Aplikasi

Proyek ini mengikuti pola **Clean Architecture (Layer-first)** dengan arah dependensi ketat menuju ke dalam (**Domain**).

```text
┌─────────────────────────────────────────────────────────┐
│                   PRESENTATION LAYER                    │
│                                                         │
│  ShellScreen (Bottom Nav)                               │
│  ├── HomeScreen → SettingsScreen                        │
│  ├── CaptureScreen → PreviewScreen → ResultScreen       │
│  └── HistoryScreen                                      │
│                                                         │
│  Providers (ChangeNotifier)                             │
│  ├── ScanProvider    → bergantung pada AnalyzeMeatUseCase│
│  └── HistoryProvider → bergantung pada ClassificationRepo│
└────────────────────┬────────────────────────────────────┘
                     │ bergantung pada (abstraksi + Failure)
┌────────────────────▼────────────────────────────────────┐
│                    DOMAIN LAYER                         │
│                                                         │
│  Use Case : AnalyzeMeatUseCase                          │
│  Entities : ClassificationResult, PredictionOutput,     │
│             PredictionModelType, LlmAdvice              │
│  Kontrak  : ClassificationRepository,                   │
│             MeatClassifierRepository,                   │
│             ImageStorageRepository,                     │
│             ServerHealthRepository,                     │
│             LlmAdviceRepository                         │
└────────────────────┬────────────────────────────────────┘
                     │ mengimplementasikan kontrak
┌────────────────────▼────────────────────────────────────┐
│                     DATA LAYER                          │
│                                                         │
│  SqliteClassificationRepository → ClassificationDao → DB  │
│  RemoteMeatClassifierRepository → RemoteDataSource → Dio│
│  RemoteServerHealthRepository   → RemoteDataSource → Dio│
│  RemoteLlmAdviceRepository      → RemoteDataSource → Dio│
│  LocalImageStorageRepository    → File Storage          │
│  Models: ClassificationModel, PredictionResponseModel,  │
│          LlmAdviceModel                                 │
└─────────────────────────────────────────────────────────┘
                     │ fondasi (Dart murni)
┌────────────────────▼────────────────────────────────────┐
│                     CORE LAYER                          │
│                                                         │
│  constants.dart │ failures.dart │ format.dart           │
└─────────────────────────────────────────────────────────┘
```

**Aturan Dependensi (Dependency Rule):**
- **Presentation** hanya mengenal **Domain** dan **Core** (0 import `dio`, `sqflite`, atau `data/`).
- **Domain** dan **Core** 100% **murni Dart** (0 import `package:flutter`, `dio`, `sqflite`, atau `data/`/`presentation/`).
- **Data** mengimplementasikan kontrak Domain, menampung detail HTTP/SQLite/JSON, dan menangkap seluruh exception untuk dikonversi menjadi `Failure`.
- **Composition Root (Wiring DI)** dilakukan terpusat di `main.dart`.

---

## 5. Penjelasan Setiap File

---

### 📌 Entry Point

#### `lib/main.dart`

File paling awal yang dieksekusi Flutter saat aplikasi dijalankan, sekaligus berfungsi sebagai **Composition Root (Wiring Dependency Injection)**.

**Yang dilakukan:**
1. `WidgetsFlutterBinding.ensureInitialized()` — memastikan binding Flutter siap sebelum plugin digunakan.
2. `SystemChrome.setPreferredOrientations([portraitUp])` — mengunci orientasi aplikasi ke **portrait**.
3. `SystemChrome.setSystemUIOverlayStyle(...)` — membuat **status bar transparan** dengan ikon gelap.
4. **Wiring DI terpusat:** merakit `DioClient.create()`, `MeatPredictionRemoteDataSourceImpl`, `RemoteMeatClassifierRepository`, `RemoteServerHealthRepository`, `LocalImageStorageRepository`, `ClassificationDao`, `SqliteClassificationRepository`, dan `AnalyzeMeatUseCase`.
5. `runApp(MultiProvider(...))` — menyuntikkan `ServerHealthRepository`, `ScanProvider`, dan `HistoryProvider` ke widget tree.

#### `lib/app.dart`

Root widget aplikasi `MeatFreshApp` (`StatelessWidget`) yang membangun `MaterialApp` dengan tema `buildAppTheme()` dari `presentation/theme/theme.dart` dan `home: const ShellScreen()`.

---

### 🧱 Core Layer *(Murni Dart)*

#### `lib/core/constants.dart`

Menyimpan konstanta global lintas layer (tanpa URL/endpoint backend):
- `appName`: `'MeatFresh AI'`
- `nonMeatLabel`: `'non_meat'`
- `labels`: `['fresh', 'half_fresh', 'spoiled']`
- `labelDisplayNames`: peta kode label → teks Indonesia (`SEGAR`, `SETENGAH SEGAR`, `BUSUK`, `BUKAN DAGING`)
- `lowConfidenceThreshold`: `0.5`
- `disclaimer`: teks peringatan keamanan pangan di layar hasil

#### `lib/core/failures.dart`

Hierarki `sealed class Failure` yang digunakan sebagai representasi error dalam bentuk **data** pada return record `({..., Failure? failure})`:
- `NetworkFailure(message)` — tidak ada koneksi internet, timeout, atau server tidak dapat dijangkau.
- `ServerFailure(message, {statusCode})` — server mengembalikan HTTP 4xx/5xx atau format respons tidak valid.
- `LocalFailure(message)` — operasi penyimpanan SQLite atau file lokal gagal.
- `ValidationFailure(message)` — validasi input bisnis gagal di domain layer.

#### `lib/core/format.dart`

Fungsi murni `formatScanTimestamp(DateTime dateTime)` menggunakan `DateFormat('dd MMM, HH:mm')` agar `HistoryScreen` tidak memanggil `DateFormat` langsung di widget dan dapat diuji dengan unit test.

---

### 🌐 Data Layer — API (FastAPI + Dio)

#### `lib/data/api/api_endpoints.dart`

Konfigurasi terpusat untuk endpoint dan kredensial backend FastAPI dengan mode ketat melalui `--dart-define` / `--dart-define-from-file=env.json` (panduan lengkap di `BUILDGUIDE.md`, template di `env.example.json`):
- `baseUrl`: `String.fromEnvironment('API_BASE_URL', defaultValue: '')` (wajib diisi; tidak ada URL *hardcode* di kode sumber)
- `apiKey`: `String.fromEnvironment('API_KEY', defaultValue: '')` (dikirim via header `X-API-Key` bila terisi)
- `predictSvm`: `'/predict/svm'`, `llmAdvice`: `'/llm/advice'`, `health`: `'/health'`, `maxUploadBytes`: `10 * 1024 * 1024` (10MB, selaras dengan batas FastAPI)
- `timeout`: `Duration(seconds: int.fromEnvironment('API_TIMEOUT_SECONDS', defaultValue: 30))`
- `normalizeAndValidateBaseUrl(raw)`: menolak nilai kosong serta memvalidasi skema `http`/`https`, host non-kosong, dan normalisasi trailing slash.

#### `lib/data/api/dio_client.dart`

Factory `DioClient.create({baseUrl, apiKey, timeout})` yang memvalidasi `timeout > Duration.zero` dan `baseUrl` lewat `ApiEndpoints.normalizeAndValidateBaseUrl(...)`, lalu menyiapkan instance `Dio` dengan `BaseOptions` (`connectTimeout`, `sendTimeout`, `receiveTimeout`, header `Accept: application/json`, dan header `X-API-Key` saat `apiKey` diisi).

#### `lib/data/api/meat_prediction_remote_datasource.dart`

Kontrak `MeatPredictionRemoteDataSource` dan implementasinya `MeatPredictionRemoteDataSourceImpl`:
- Memeriksa keberadaan file lokal, ukuran > 0 byte, dan batas maksimal `ApiEndpoints.maxUploadBytes` (10MB) sebelum upload untuk menghindari pengiriman sia-sia (melempar `ImageProcessingException`).
- Mengirim gambar sebagai `multipart/form-data` (field `'file'`) melalui `_dio.post(...)` agar boundary multipart dikelola otomatis oleh Dio.
- Memetakan `DioException` (timeout, connection error, HTTP `400`/`401`/`403`/`413`/`422`/`429` dengan pembacaan `Retry-After`/`5xx`, bad certificate, `SocketException`) serta menormalisasi `detail` non-kosong menjadi `NetworkException` atau `InferenceException`.

---

### 💾 Data Layer — Database (SQLite)

#### `lib/data/db/db_helper.dart`

**Singleton** yang mengelola koneksi ke database SQLite `meatfresh.db` secara aman terhadap *concurrent cold start* via `_dbFuture` (versi 3, mendukung migrasi otomatis `onUpgrade` dari v1 → v2 → v3), mengeksekusi `CREATE TABLE classifications`, serta menambahkan index `idx_classifications_created_at` pada `(created_at DESC)`.

#### `lib/data/db/classification_dao.dart`

**Data Access Object (DAO)** — satu-satunya kelas yang menyentuh query SQL untuk tabel `classifications`. Menerima `DbHelper` opsional melalui constructor untuk kebutuhan testing.

| Method | Return | Keterangan |
|--------|--------|-----------|
| `insert(ClassificationModel model)` | `Future<int>` | Simpan model baru ke SQLite, return ID yang di-generate |
| `getAll()` | `Future<List<ClassificationModel>>` | Ambil semua record, urut terbaru dulu (`created_at DESC`) |
| `getImagePathById(id)` | `Future<String?>` | Ambil `image_path` satu baris untuk sinkronisasi hapus file |
| `getAllImagePaths()` | `Future<List<String>>` | Ambil seluruh `image_path` non-kosong untuk pembersihan massal |
| `delete(id)` | `Future<int>` | Hapus satu record by ID |
| `deleteAll()` | `Future<int>` | Hapus semua record |

---

### 🧩 Data Layer — Models & Errors

#### `lib/data/errors/app_exceptions.dart`

Hierarki exception internal khusus Data Layer (`AppException`, `InferenceException`, `NetworkException`, `ImageProcessingException`). Exception ini hanya hidup di `lib/data/` dan wajib diubah menjadi `Failure` di layer repository.

#### `lib/data/models/model_type_codec.dart`

Codec murni Dart (`ModelTypeCodec.tryParse`, `ModelTypeCodec.encode`) yang memisahkan pemetaan string eksternal (`'svm'`) ↔ `PredictionModelType` agar `ClassificationModel` dan `PredictionResponseModel` tidak saling bergantung (baris DB legacy `'netv2'` dipetakan aman sebagai `null`).

#### `lib/data/models/classification_model.dart`

**Data Model** yang memperluas `ClassificationResult` untuk serialisasi SQLite secara defensif (`toMap()`, `fromMap()` tahan terhadap JSON/tanggal korup dan nilai `model_used` tak dikenal), `fromEntity()` (lengkap dengan `isMeat` & `rejectionReason`), serta `toEntity()`. Bebas dari import Flutter UI.

#### `lib/data/models/prediction_response_model.dart`

Model JSON response dari endpoint FastAPI (`/predict/svm`). Memvalidasi keberadaan `label` (melempar `InferenceException` bila kosong), menormalisasi label `'half-fresh'` → `'half_fresh'`, memetakan string model (`'svm'`) lewat `ModelTypeCodec` / `parseModelType(...)`, membaca field validasi non-daging (`is_meat`, `reason`, `meat_coverage`), melakukan clamp `confidence` ke `0.0..1.0`, dan mengonversinya menjadi entity murni via `toEntity()`.

---

### 📦 Data Layer — Repository

#### `lib/data/repositories/sqlite_classification_repository.dart`

`SqliteClassificationRepository` mengimplementasikan `ClassificationRepository` dari domain. Membungkus operasi `ClassificationDao` dalam `try-catch` dengan `developer.log`, mengonversi `ClassificationModel` menjadi entity via `.toEntity()`, mengembalikan `LocalFailure` jika terjadi error, dan membersihkan file fisik gambar via `ImageStorageRepository.deleteScanImage(...)` ketika catatan dihapus lewat `delete(id)` / `deleteAll()`.

#### `lib/data/repositories/remote_meat_classifier_repository.dart`

`RemoteMeatClassifierRepository` mengimplementasikan `MeatClassifierRepository`. Memetakan `PredictionModelType.svm` secara *exhaustive* via `_endpointFor(modelType)` ke `ApiEndpoints.predictSvm`, mencatat error dengan `developer.log`, lalu menangkap `NetworkException` / `ImageProcessingException` / `AppException` menjadi `ServerFailure`, `NetworkFailure`, atau `LocalFailure`.

#### `lib/data/repositories/remote_server_health_repository.dart`

`RemoteServerHealthRepository` mengimplementasikan `ServerHealthRepository`. Mengukur waktu respons endpoint `/health` melalui `MeatPredictionRemoteDataSource.checkHealth()` menggunakan `Stopwatch` dan memetakan `NetworkException` / `AppException` menjadi `NetworkFailure` atau `ServerFailure`.

#### `lib/data/repositories/local_image_storage_repository.dart`

`LocalImageStorageRepository` mengimplementasikan `ImageStorageRepository`. Memeriksa eksistensi file sumber, menyalin file gambar sementara (kamera/galeri) ke direktori privat `Documents/scan_images/scan_<microseconds>_<seq>.ext` agar bebas bentrokan nama, menyediakan `deleteScanImage(imagePath)` untuk membersihkan salinan saat request gagal/non-daging/riwayat dihapus, dan mendukung injeksi fungsi `getDocumentsDirectory` untuk testing.

---

### 🏛️ Domain Layer *(100% Murni Dart)*

#### `lib/domain/models/classification_result.dart`

Entity murni yang merepresentasikan satu hasil scan (`id`, `imagePath`, `meatType`, `result`, `confidence`, `createdAt`, `modelType`, `probabilities`, `segmentationFallback`, `isMeat`, `rejectionReason`) beserta helper murni Dart (`displayName`, `isNonMeat`, `isLowConfidence`, `confidencePercent`, `copyWith`) serta value equality (`==`, `hashCode`, `toString`).

#### `lib/domain/models/prediction_model_type.dart`

Enum identitas model bisnis `enum PredictionModelType { svm }` tanpa detail string/URL backend.

#### `lib/domain/models/prediction_output.dart`

Entity hasil prediksi AI (`label`, `confidence`, `modelType`, `probabilities`, `segmentationFallback`, `isMeat`, `rejectionReason`, `meatCoverage`) beserta getter `isNonMeat` dan value equality (`==`, `hashCode`, `toString`).

#### Kontrak Repository (`lib/domain/repositories/` — `abstract interface class`)
- `classification_repository.dart` — kontrak `save`, `getAll`, `delete`, `deleteAll` berbasis `({..., Failure? failure})`.
- `meat_classifier_repository.dart` — kontrak `classify({required imagePath, required modelType})`.
- `image_storage_repository.dart` — kontrak `saveScanImage(sourcePath)` dan `deleteScanImage(imagePath)`.
- `server_health_repository.dart` — kontrak `checkHealth()` berbasis `({int? latencyMs, Failure? failure})`.

#### `lib/domain/usecases/analyze_meat_usecase.dart`

Use case `AnalyzeMeatUseCase` (mendukung injeksi `clock` untuk pengujian deterministik) yang mengorkestrasi 3 kontrak repository secara berurutan tanpa operator `!`:
1. Validasi & trim path gambar (mengembalikan `ValidationFailure` jika kosong).
2. Kirim gambar sumber langsung ke FastAPI sesuai `modelType` via `MeatClassifierRepository` (tanpa menulis file ke storage lebih dulu jika API gagal atau hasil non-daging).
3. Jika `output.isNonMeat`, kembalikan `ClassificationResult(..., isMeat: false)` langsung tanpa menyentuh storage maupun SQLite.
4. Untuk daging valid, salin gambar ke penyimpanan permanen via `ImageStorageRepository`.
5. Simpan `ClassificationResult` ke SQLite via `ClassificationRepository` (jika gagal, salinan gambar langsung dihapus via `deleteScanImage`).

---

### 🖥️ Presentation Layer — Providers (State Management)

#### `lib/presentation/providers/scan_provider.dart`

Mengelola state alur pindai (`idle → imageSelected → processing → success / error`) dengan model aktif **SVM** (`PredictionModelType.svm`) serta status pengecekan koneksi pra-analisis (`isCheckingConnection`, `isBusy`). Menerima `AnalyzeMeatUseCase` via constructor DI dan membaca `outcome.failure` tanpa `try-catch`.

#### `lib/presentation/providers/history_provider.dart`

Mengelola state daftar riwayat (`items`, `filteredItems`, `activeFilter`, `isLoading`, `errorMessage`) beserta state seleksi hapus massal (`isSelectionMode`, `selectedIds`, `isAllFilteredSelected`, `toggleSelectAllFiltered()`, `deleteSelected()`, `deleteAll()`). Menerima `ClassificationRepository` via constructor DI dan memproses `Failure` tanpa `try-catch`.

---

### 🖥️ Presentation Layer — Screens & Theme

- `lib/presentation/shell_screen.dart` — Bottom Navigation Bar 3 tab (**BERANDA**, **PINDAI**, **RIWAYAT**) dengan indikator pill bergeser halus (`AnimatedPositioned` + `AnimatedContainer` + `AnimatedSwitcher`), animasi transisi antar tab (`AnimationController` fade + slide + scale lembut), serta `TickerMode` untuk menghentikan animasi `CaptureScreen` saat tab tidak aktif; otomatis memanggil `HistoryProvider.loadHistory()` setiap kali tab **RIWAYAT** dipilih.
- `lib/presentation/home/home_screen.dart` — Beranda dengan ikon aplikasi (`icon_app.png`) di header, tombol **Pengaturan** di pojok kanan atas AppBar, hero foto daging segar (`hero_fresh_meat.jpg`) + gradasi merah daging, tombol **MULAI CEK**, aksi cepat (`PressableScale`), rekomendasi penyimpanan, dan `SafetyNoticeCard`.
- `lib/presentation/settings/settings_screen.dart` — Halaman **PENGATURAN** (tes koneksi `/health` server AI, status & permintaan izin kamera/galeri + buka pengaturan sistem, panduan foto akurat, tentang aplikasi SVM, dan disclaimer).
- `lib/presentation/capture/capture_screen.dart` — Header melengkung burgundy-ruby, viewfinder interaktif berdenyut dengan status **standby** (`CaptureCameraStatus.idle`) dan tombol **`MULAI KAMERA`** (`Key('capture_start_camera_button')`). Kamera **tidak** menyala otomatis saat tab Pindai dibuka; aktivasi bersifat **sesi-scoped** lewat flag `_isCameraSessionStarted`: tap `MULAI KAMERA` (atau tombol izin/retry pada viewfinder) menandai sesi dimulai, sub-rute (`PreviewScreen`/`ResultScreen`) hanya **melepas** kamera tanpa mereset sesi sehingga kamera **menyala lagi otomatis** saat kembali ke Pindai, sedangkan berpindah tab ke Beranda/Riwayat **mereset sesi** + melepas kamera ke `idle` (nol frame drop dari auto-start saat transisi tab). Tombol utama `CaptureShutterButton` (`Key('capture_shutter_button')`) bersifat **dua langkah**: saat `idle` berlabel **`MULAI KAMERA`** (menyalakan kamera), saat `initializing` nonaktif berlabel **`MENYIAPKAN...`**, dan saat `ready` berlabel **`AMBIL FOTO`** (memotret) — ditambah tips foto, pengambilan foto dari kamera/galeri, loading overlay `AppLoadingOverlay`, serta sinkronisasi `HistoryProvider.loadHistory()` saat hasil valid (`isMeat == true`). Transisi sub-rute bebas kedip (*no-blink*): frame beku `_frozenCapturePath` **dipertahankan** selama `PreviewScreen`/`ResultScreen` dianimasikan masuk maupun saat kamera menyala ulang otomatis (`_isResumingCamera` + `preserveFrozenUntilReady`) sampai status `ready` tercapai, sehingga `"Kamera Belum Aktif"`, `"Menyalakan kamera..."`, dan `'MENYIAPKAN...'` tidak pernah berkedip di tengah animasi.
- `lib/presentation/preview/preview_screen.dart` — Menggunakan `CurvedAppBar` + *floating control sheet* dengan tombol **`ANALISIS DAGING`** (menampilkan *spinner* `'MEMERIKSA KONEKSI...'` saat pre-check `/health`) dan **`PILIH FOTO LAIN`**.
- `lib/presentation/result/result_screen.dart` — Orkestrator halaman hasil yang memisahkan sub-widget di `result/widgets/` (`VerdictCard`, `AskAiCard`/`AskAiBottomSheet` asisten **Google AI Studio Gemini**, `ConfidenceCard`, `ProbabilitiesCard`, `ResultImagePreview` dengan *fullscreen pinch-to-zoom* saat gambar diketuk, `NonMeatRejectionView`, `ResultActionButton`) serta memakai `CurvedAppBar` dan `SafetyNoticeCard`.
- `lib/presentation/history/history_screen.dart` — Menggunakan `CustomScrollView` + `SliverList.builder` (*lazy-loading*) dengan `HistoryCard` di `history/widgets/`, 4 chip filter status (**SEMUA**, **SEGAR**, **SETENGAH SEGAR**, **BUSUK**), tombol `HAPUS SEMUA` di mode normal, serta bar seleksi **PILIH SEMUA**, **BATAL**, dan **HAPUS TERPILIH** di mode pilih.
- `lib/presentation/theme/theme.dart` — Palet `AppColors`, `AppShadows`, `AppRadius`, `AppSpacing`, `AppTextStyles`, dan `buildAppTheme()`.
- `lib/presentation/theme/result_ui_ext.dart` — Extension `ClassificationResultUiExt` (`statusColor`, `statusSoftColor`, `statusInkColor`, `statusIcon`, `statusAdvice`) khusus UI Flutter.

---

### 🎨 Presentation Layer — Widgets

Terletak di `lib/presentation/widgets/`:
- `curved_app_bar.dart` — Header burgundy melengkung reusable untuk halaman detail.
- `loading_overlay.dart` — Overlay/inline loading indicator modern (`AppLoadingOverlay`).
- `pressable_scale.dart` — Pembungkus animasi tekan lembut (`AnimatedScale` + haptic) lintas screen.
- `safety_notice_card.dart` — Kartu catatan keamanan pangan reusable.
- `status_badge.dart` — Badge pill status (`FRESH`, `HALF-FRESH`, `SPOILED`).
- `vector_illustrations.dart` — `ScannerBackdropPainter` untuk viewfinder `CaptureScreen` dan `EmptyHistoryIllustration` untuk kondisi riwayat kosong.

---

### 🧪 Tests

- `test/ask_ai_section_test.dart` — Widget test `AskAiCard` & `AskAiBottomSheet` (konsultasi Gemini AI, pertanyaan lanjutan, `safetyWarning`, error & `Coba Lagi` pada `360dp`).
- `test/analyze_meat_usecase_test.dart` — Menguji alur *classify-first* SVM, `clock` deterministik, `NetworkFailure` & penolakan `non_meat` tanpa menyentuh storage/SQLite, `ValidationFailure`, pembersihan gambar saat `save()` DB gagal, rollback pembatalan, serta *null guard* tanpa `!`.
- `test/domain_models_test.dart` — Menguji `ClassificationResult` & `PredictionOutput` (`displayName`, `isNonMeat`, `isLowConfidence`, clamping `confidencePercent`, dan *value equality*).
- `test/classification_model_test.dart` — Menguji serialisasi `toMap`/`fromMap`/`toEntity` SQLite, kompatibilitas baris v1 dan baris legacy `'netv2'`, `fromEntity` (`isMeat`/`rejectionReason`), dan ketahanan terhadap JSON/tanggal/model korup.
- `test/prediction_response_model_test.dart` — Menguji parsing JSON FastAPI (`/predict/svm`), normalisasi `'half-fresh'` → `'half_fresh'`, `segmentation_fallback`, penolakan `is_meat: false`, error saat `label` kosong, serta ketahanan terhadap tipe field tak terduga.
- `test/remote_meat_classifier_repository_test.dart` — Menguji request multipart `Dio`, normalisasi `baseUrl`, header `X-API-Key`, validasi `timeout <= 0`, *fail-fast* file hilang/0-byte/>10MB, HTTP `401`/`403`/`413`/`429`/`500` (detail spasi kosong), timeout/`SocketException`, respons `non_meat`, serta `RemoteServerHealthRepository.checkHealth()` menggunakan fake `HttpClientAdapter`.
- `test/local_image_storage_repository_test.dart` — Menguji penyalinan ekstensi (`.png`/default `.jpg`), penamaan unik beruntun tanpa bentrokan, `LocalFailure` saat file sumber hilang, dan `deleteScanImage`.
- `test/sqlite_classification_repository_test.dart` — Menguji `save`/`getAll`/`delete`/`deleteAll`, pemetaan error DAO ke `LocalFailure`, pembersihan gambar saat hapus (termasuk deduplikasi `image_path`), serta guard agar gambar tidak terhapus bila `delete` 0 baris atau DB gagal.
- `test/history_screen_test.dart` — Widget regression test kartu `half_fresh`, 4 chip status filter, mode pilih (`PILIH` / `PILIH SEMUA`), hapus terpilih, dan `HAPUS SEMUA` pada layar sempit `360dp`.
- `test/providers_race_test.dart` — Unit test race condition & proteksi state pada `HistoryProvider` (`List.unmodifiable`, reset `errorMessage`, hapus per-ID tanpa `deleteAll`, pembatalan `loadHistory()` usang), `ScanProvider` (batal saat `selectImage()`, null outcome -> `ScanState.error`), dan `FtueProvider` (`load()` vs mutasi pengguna).
- `test/settings_screen_test.dart` — Widget test `SettingsScreen` untuk tes koneksi `/health` server, manajemen status/permintaan izin perangkat, serta panduan & tentang aplikasi.
- `test/capture_screen_test.dart` — Widget test `CaptureScreen`: kamera tidak menyala otomatis saat mount maupun saat berpindah tab `Beranda <-> Pindai <-> Riwayat`, standby `MULAI KAMERA` (`Key('capture_start_camera_button')`), tombol utama dua langkah (`MULAI KAMERA` → `AMBIL FOTO`) pada 360dp, inisialisasi manual, **sesi kamera otomatis lanjut saat kembali dari `PreviewScreen` (`PILIH FOTO LAIN`) maupun `ResultScreen` (`pushReplacement` → pop)**, rute penutup lain yang melepas kamera lalu menyalakannya lagi saat pop (dan tetap `idle` bila sesi belum dimulai), reset sesi saat keluar tab, izin kamera, fallback, flash, tap-to-focus, dan pemotretan ke `PreviewScreen`. Regresi **anti-kedip** (*no-blink*) menahan `initialize()` kedua dengan `Completer<void>` dan memastikan `"Kamera Belum Aktif"`, `"Menyalakan kamera..."`, dan `'MENYIAPKAN...'` tidak pernah muncul selama animasi push `CaptureScreen → PreviewScreen` maupun selama kamera re-inisialisasi saat kembali dari `PreviewScreen`/`ResultScreen`/rute non-kamera.
- `test/redesign_screens_test.dart` — Widget test layar `HomeScreen` (ikon aplikasi aset `icon_app.png`, termasuk navigasi ke `SettingsScreen`), `ShellScreen` (transisi antar tab & kamera idle, plus sesi kamera Pindai yang otomatis lanjut setelah sub-rute ditutup), `CaptureScreen`, `PreviewScreen`, dan `ResultScreen` pada viewport `360dp`.
- `test/format_test.dart` — Menguji fungsi murni `formatScanTimestamp`.
- `test/widget_test.dart` — Smoke test rendering `MeatFreshApp` dengan wiring DI.

---

## 6. Alur Kerja Aplikasi

```text
[Buka Aplikasi]
      │
      ▼
[HomeScreen] ──── tombol "MULAI CEK" ────►
      │                                   │
      │                                   ▼
      │                           [CaptureScreen]
      │                           ┌──────────────┐
      │                           │ Kamera       │
      │                           │ atau Galeri  │
      │                           └──────┬───────┘
      │                                  │ foto dipilih
      │                                  ▼
      │                           [PreviewScreen]
      │                           ┌──────────────────────┐
      │                           │ Tampilkan foto       │
      │                           │ [PILIH FOTO LAIN] ◄──┤ kembali
      │                           │ [ANALISIS DAGING]    │
      │                           └──────┬───────────────┘
      │                                  │ tap ANALISIS DAGING
      │                                  ▼
      │                    ScanProvider.analyzeImage()
      │                    → AnalyzeMeatUseCase.call()
      │                    ┌──────────────────────────────────────────┐
      │                    │ 1. RemoteMeatClassifierRepository        │
      │                    │    (Dio POST /predict/svm)              │
      │                    │ 2. Validasi output.isNonMeat             │
      │                    └──────────────┬───────────────────────────┘
      │                                   │
      │               ┌───────────────────┼───────────────────┐
      │               ▼                   ▼                   ▼
      │         [isMeat: true]     [isMeat: false]      [ERROR (Failure)]
      │               │                   │                   │
      │               ▼                   ▼                   ▼
      │   Simpan gambar & SQLite   Skip storage &      Skip storage &
      │   + loadHistory()          SQLite              SQLite + SnackBar Failure
      │               │                   │
      │               ▼                   ▼
      │       [ResultScreen]      [ResultScreen]
      │       (Verdict Segar/     (Kartu Penolakan
      │        Half/Busuk)         Bukan Daging)
      │               │
      ▼               ▼
[HistoryScreen] ◄─────┘ (auto-refresh saat tab Riwayat dibuka)
```

---

## 7. Database Schema

**File:** `meatfresh.db` (SQLite lokal, versi 3)

**Tabel: `classifications`** *(index: `idx_classifications_created_at` pada `created_at DESC`)*

| Kolom | Tipe | Constraint | Keterangan |
|-------|------|-----------|-----------|
| `id` | `INTEGER` | `PRIMARY KEY AUTOINCREMENT` | ID unik auto-increment |
| `image_path` | `TEXT` | `NOT NULL` | Path absolut file gambar |
| `meat_type` | `TEXT` | — | Jenis daging (nullable, untuk fitur mendatang) |
| `result` | `TEXT` | `NOT NULL` | Kode hasil: `fresh`, `half_fresh`, `spoiled` |
| `confidence` | `REAL` | `NOT NULL` | Confidence score: 0.0 – 1.0 |
| `created_at` | `TEXT` | `NOT NULL` | Timestamp ISO 8601 |
| `model_used` | `TEXT` | — | Model AI yang dipakai (`svm`; baris lama `netv2` kompatibel dibaca) |
| `probabilities_json` | `TEXT` | — | JSON distribusi probabilitas tiap kelas |
| `segmentation_fallback` | `INTEGER` | — | Flag fallback segmentasi SVM (`0` / `1` / `null`) |

---

## 8. Sistem Desain (Fresh Meat Culinary)

| Elemen | Implementasi di MeatFresh AI |
|--------|------------------------------|
| **Palet warna daging** | Merah ruby daging (`#A61D28` / `#7D121C`), burgundy plum (`#5C242C`), terracotta hangat (`#D96B43`), dan emas kontras tinggi (`#F5B81E`) |
| **Warna semantik kesegaran** | Segar (`#1E8E5A`), Setengah Segar (`#F5B81E`), Busuk (`#D9363E`) |
| **Permukaan & border** | Kanvas hangat `#FBF7F6`, kartu putih `#FFFFFF` dengan *hairline border* `#EFE3E1` dan sudut membulat (`12–28px`) |
| **Elevasi & animasi** | *Soft ambient shadow*, *colored glow* pada CTA utama, animasi `AnimatedScale` + *haptic feedback* |
| **Tipografi** | `PlusJakartaSans` dengan angka tabular untuk skor kepercayaan & probabilitas |
| **Visual hero** | Foto daging segar penuh (`assets/images/hero_fresh_meat.jpg`) menyatu dengan gradasi merah daging |

---

## 9. Refactor Clean Architecture, SOLID & Integrasi API

### 📊 Perbandingan Sebelum vs Sesudah

| Aspek | ❌ Sebelum Refactor | ✅ Sesudah Refactor |
|-------|---------------------|---------------------|
| **Klasifikasi AI** | Mock acak lokal di `TfliteService` (di-`new` langsung oleh `ScanProvider`). | Terhubung penuh ke FastAPI (`/predict/svm`) via **`Dio`** di `lib/data/api/`. `TfliteService` & MobileNetV2 dihapus. |
| **Domain Entity & Model** | `ClassificationResult` mengimpor Flutter (`Color`, `IconData`) serta memiliki `toMap()`/`fromMap()`. | Entity murni Dart di `domain/models/`; mapper SQLite & JSON terpisah di `data/models/` (`ClassificationModel`, `PredictionResponseModel`). |
| **Error Handling** | Exception dilempar sampai `ScanProvider`/`HistoryProvider` dan ditangani `try-catch`. | Menggunakan `sealed class Failure` + record `({..., Failure? failure})`. Exception hanya internal `lib/data/errors/`. |
| **Sterilitas `core/` & `presentation/`** | `theme.dart`, `result_ui_ext.dart`, `app_exceptions.dart` ada di `core/`; `DateFormat` dipanggil langsung di `HistoryScreen`. | `core/` 100% murni Dart (`constants`, `failures`, `format`); tema & widgets di `presentation/`; `DateFormat` dipindah ke `core/format.dart`. |
| **Dependency Injection** | Provider membuat dependency konkret sendiri (`ClassificationRepository()`, `TfliteService()`). | Semua dependensi dirakit di `main.dart` dan disuntikkan via constructor ke `AnalyzeMeatUseCase`, `ScanProvider`, dan `HistoryProvider`. |
| **Sinkronisasi Riwayat** | Hasil scan baru belum muncul di tab Riwayat sebelum restart aplikasi. | `HistoryProvider.loadHistory()` dipanggil saat scan sukses di `CaptureScreen` dan setiap kali tab Riwayat dipilih di `ShellScreen`. |

### 🔍 Bukti Verifikasi
- **Grep sterilitas layer (Presentation, Widgets, Domain, Core, Data)**: **0 pelanggaran** arah dependensi.
- **`flutter analyze`**: **`No issues found!`**.
- **`flutter test`**: **`All tests passed!`** (11/11 test unit & widget lulus).

---

## 10. Status Pengembangan & TODO

### ✅ Sudah Selesai
- [x] Refactor Clean Architecture (Domain, Data, Presentation, Core) & prinsip SOLID
- [x] Integrasi endpoint FastAPI `/predict/svm` (full migrasi SVM) menggunakan `dio` di `lib/data/api/`
- [x] Error handling berbasis `Failure` + record (`NetworkFailure`, `ServerFailure`, `LocalFailure`, `ValidationFailure`)
- [x] Use case bisnis `AnalyzeMeatUseCase` & injeksi dependensi terpusat di `main.dart`
- [x] Database SQLite lokal (`meatfresh.db`) & sinkronisasi otomatis daftar riwayat setelah scan
- [x] Sistem desain **Fresh Meat Culinary** & seluruh 6 layar UI (Home, Capture, Preview, Result, History, Settings)
- [x] **Migrasi penuh ke model SVM** — MobileNetV2 (`netv2` / `/predict/netv2`) dihapus menyeluruh di `MobileApps/`, `FastAPI/`, dan `AutomationTest/`; UI Pratinjau & Pengaturan disederhanakan ke alur langsung SVM (`ANALISIS DAGING`)
- [x] **Tampilan detail probabilitas, info SVM fallback, & fullscreen preview** — `modelType`, `probabilities`, dan `segmentationFallback` disimpan di SQLite (v3, terindeks pada `created_at DESC`) dan ditampilkan di `ResultScreen` serta `HistoryScreen`; foto hasil pindai mendukung ketuk untuk *fullscreen pinch-to-zoom*
- [x] **Menu Pengaturan & status koneksi server** — `SettingsScreen` menyediakan cek `/health` server AI, status/permintaan izin kamera & galeri, panduan foto, serta info aplikasi SVM & disclaimer
- [x] **Multi-select & hapus massal riwayat** — `HistoryScreen` mendukung mode **PILIH / PILIH SEMUA**, **BATAL**, **HAPUS TERPILIH**, dan **HAPUS SEMUA**
- [x] **Asisten AI Google AI Studio (Gemini)** — Endpoint `POST /llm/advice` (`FastAPI/llm_service.py`) terhubung melalui `RemoteLlmAdviceRepository` ke `AskAiCard`/`AskAiBottomSheet` di `ResultScreen` & `NonMeatRejectionView`, lengkap dengan rendering Markdown (`AiMarkdownText`) dan animasi keyboard bottom sheet yang mulus
- [x] **Live camera viewfinder & pintasan unggah Beranda** — `CaptureScreen` menyediakan pratinjau kamera langsung (`CaptureCameraService` + `camera`) yang dinyalakan **manual** lewat tombol `MULAI KAMERA`, tombol flash, tap-to-focus, dan tombol galeri ringkas; kartu **UNGGAH** di `HomeScreen` langsung membuka galeri lalu `PreviewScreen` via `scan_flow_helper.dart`
- [x] **FTUE Coach Marks interaktif** — `CoachMarkOverlay` & `FtueProvider` memandu pengguna baru di Beranda (4 langkah), Pindai (3 langkah), dan Riwayat (3 langkah), disertai switch aktif/nonaktif dan tombol **Ulangi Panduan** di `SettingsScreen`
- [x] **Validasi non-daging (Opsi C) & pembersihan *orphan image*** — `isMeat: false` ditolak di `ResultScreen` tanpa disimpan ke SQLite
- [x] **Ikon aplikasi di header Beranda** — `HomeScreen` menampilkan `assets/images/icon_app.png` (46×46, `BoxFit.cover`, sudut `AppRadius.md`, glow lembut) dengan `errorBuilder` fallback ke ikon `restaurant_menu_rounded`
- [x] **Kamera Pindai manual (MULAI KAMERA)** — `CaptureScreen` tidak lagi menyalakan kamera otomatis saat tab/rute dibuka atau saat app `resumed`; viewfinder menampilkan standby `Kamera Belum Aktif` + tombol **`MULAI KAMERA`**, dan kamera selalu dilepas kembali ke `idle` saat tab/rute ditinggalkan atau app `inactive`/`paused`. Coach Marks Pindai tetap tampil pada status `idle`
- [x] **Sesi kamera Pindai berkelanjutan (`_isCameraSessionStarted`)** — pengguna cukup menekan `MULAI KAMERA` **sekali**; kembali dari `PreviewScreen` (`PILIH FOTO LAIN`/Back) atau `ResultScreen` (`PINDAI LAGI`/Back) menyalakan kamera lagi secara otomatis (`initializeCount == 2`) tanpa tap ulang. Berpindah tab ke **Beranda**/**Riwayat** mereset sesi dan melepas kamera ke `idle`, jadi transisi `Beranda <-> Pindai <-> Riwayat` tetap bebas frame drop dari auto-start. Guard **P1 #10** tetap terjaga: saat `PreviewScreen` melakukan `pushReplacement` ke `ResultScreen`, `_isHostingRouteCurrent == false` membuat kamera tidak pernah menyala di balik layar hasil
- [x] Unit & widget tests (`135/135` lulus) + E2E Appium (`AutomationTest/`, `4/4` spec lulus) + FastAPI `py_compile` (`OK`)
- [x] Verifikasi `flutter analyze` bersih (`No issues found!`)

### 🚧 Masih TODO

#### Prioritas Sedang
- [x] **Izin kamera/storage eksplisit** — `CaptureScreen` memeriksa & meminta izin kamera via `DeviceCaptureCameraService` (`permission_handler`)
- [ ] **Kolom `meat_type`** — UI untuk input jenis daging (ayam, sapi, kambing, dll.)
- [ ] **Export riwayat** — fitur ekspor ke CSV atau PDF

#### Prioritas Rendah
- [ ] **Pengaturan lanjutan** — dark mode toggle, bahasa, ukuran font

---

## 11. Audit Kelayakan Produksi & Rencana Perbaikan

> Hasil audit menyeluruh terhadap `MobileApps/` (diperbarui Desember 2026) untuk mempersiapkan aplikasi agar layak digunakan secara nyata oleh pengguna (*production-ready*).

### 🔴 P0 — Kritis (Wajib Sebelum Rilis)

| # | Temuan | Lokasi | Solusi yang Disarankan |
|---|--------|--------|------------------------|
| 1 | ~~**Belum ada validasi objek non-daging**~~ — **✅ Selesai (Opsi C — Heuristik).** `FastAPI/` menambahkan `meat_validator.py` (cek cakupan segmentasi daging minimal & ambang *confidence*/entropi) serta field `is_meat` & `reason`. `MobileApps/` menolak penyimpanan SQLite, membersihkan *orphan file* lewat `deleteScanImage()`, dan menampilkan kartu penolakan khusus di `ResultScreen`. | `FastAPI/meat_validator.py`, `FastAPI/main.py`, `lib/domain/usecases/analyze_meat_usecase.dart`, `lib/presentation/result/result_screen.dart` | *(Opsional lanjutan)* Tambahkan model biner `meat` vs `non_meat` (*two-stage gatekeeper*) di `FastAPI/` untuk akurasi penolakan lebih tinggi pada objek berwarna menyerupai daging. |
| 2 | ~~**URL backend di-hardcode ke host sementara tanpa autentikasi**~~ — **✅ Selesai.** URL *hardcode* dihapus total (`API_BASE_URL` memakai mode ketat `defaultValue: ''`). Konfigurasi kini wajib disuntikkan via `--dart-define` / `--dart-define-from-file=env.json` (`env.example.json`, panduan di `BUILDGUIDE.md`), divalidasi di `DioClient`, mengirim `X-API-Key`, serta memetakan HTTP `401`/`403`/`429`. Backend `FastAPI/` dilengkapi autentikasi `X-API-Key` & *sliding-window rate limiter*. | `lib/data/api/api_endpoints.dart`, `dio_client.dart`, `meat_prediction_remote_datasource.dart`, `BUILDGUIDE.md`, `FastAPI/security.py`, `FastAPI/main.py` | Terapkan `--dart-define-from-file=env.json` saat build rilis sesuai `BUILDGUIDE.md` dengan domain HTTPS permanen, `API_KEY` rahasia, dan `REQUIRE_API_KEY=true`. |
| 3 | ~~**Default model aktif masih `netv2`, bukan `svm`, & belum persisten**~~ — **✅ Selesai (Migrasi Penuh SVM).** Aplikasi kini memakai **SVM** sepenuhnya: MobileNetV2 (`netv2`, `/predict/netv2`, `.tflite`, `ai-edge-litert`, dan pemilih model UI di `PreviewScreen`/`SettingsScreen`) dihapus dari `MobileApps/`, `FastAPI/`, dan `AutomationTest/`, sambil menjaga kompatibilitas baca baris SQLite lama. | `lib/domain/models/prediction_model_type.dart`, `lib/presentation/providers/scan_provider.dart`, `lib/presentation/preview/preview_screen.dart`, `lib/presentation/settings/settings_screen.dart`, `FastAPI/main.py` | Semua pindai otomatis memakai SVM (`/predict/svm`). |
| 4 | **Konfigurasi release Android masih template bawaan & belum ada fallback error startup** — `namespace` masih `com.example.flutter_application_1`, build `release` memakai `debug` keystore, ikon launcher masih bawaan Flutter, serta `DioClient.create()` di `main.dart` belum dibungkus `try/catch` bila `API_BASE_URL` kosong. | `android/app/build.gradle.kts`, `android/app/src/main/res/mipmap-*`, `lib/main.dart` | Selaraskan `namespace`, siapkan *release keystore* resmi, pasang ikon aplikasi MeatFresh AI, dan tampilkan layar error konfigurasi yang aman jika `DioClient.create()` gagal. |

### 🟠 P1 — Bug Fungsional & Kebocoran Storage

| # | Temuan | Lokasi | Solusi yang Disarankan |
|---|--------|--------|------------------------|
| 5 | ~~**Kolom pencarian riwayat**~~ — **✅ Disederhanakan.** Fitur *search bar* dan ikon filter kanan dihapus sesuai desain terbaru agar fokus pada 4 filter chip status (`SEMUA`, `SEGAR`, `SETENGAH SEGAR`, `BUSUK`). | `lib/presentation/history/history_screen.dart`, `lib/presentation/providers/history_provider.dart` | Penyaringan riwayat menggunakan 4 filter status. |
| 6 | ~~**Kebocoran file gambar (*orphan files*)**~~ — **✅ Selesai.** `AnalyzeMeatUseCase` mengklasifikasi langsung dari file sumber sehingga API gagal maupun non-daging tidak pernah menulis salinan gambar, dan menghapus salinan bila `save()` SQLite gagal; `SqliteClassificationRepository.delete(id)` & `deleteAll()` juga membersihkan file gambar lokal terkait via `ImageStorageRepository`. | `lib/domain/usecases/analyze_meat_usecase.dart`, `lib/data/repositories/sqlite_classification_repository.dart`, `lib/data/db/classification_dao.dart` | Pembersihan file gambar lokal sudah tersinkronisasi penuh dengan siklus hidup data SQLite. |
| 7 | ~~**Loading overlay belum memblokir tombol Back & cancel request**~~ — **✅ Selesai.** `PreviewScreen` dibungkus `PopScope` (Back saat analisis = batalkan), overlay `AppLoadingOverlay` memiliki tombol **BATALKAN**, dan pembatalan diteruskan lewat `CancellationSignal` (murni Dart) → `CancelToken` Dio. Hasil yang dibatalkan tidak menulis storage/SQLite (`CancelledFailure`), dan navigasi hasil memakai context route Pratinjau sehingga tidak lagi mengganti route root. | `lib/core/cancellation.dart`, `lib/presentation/widgets/loading_overlay.dart`, `lib/presentation/preview/preview_screen.dart`, `lib/presentation/capture/scan_flow_helper.dart`, `lib/presentation/providers/scan_provider.dart`, `lib/domain/usecases/analyze_meat_usecase.dart`, `lib/data/api/meat_prediction_remote_datasource.dart` | Pembatalan analisis sudah terintegrasi end-to-end. |
| 8 | ~~**Tombol `PINDAI LAGI` salah arah saat dibuka dari Riwayat**~~ — **✅ Selesai.** `ResultScreen` menerima callback `onScanAgain`; `PINDAI LAGI`/`AMBIL ULANG FOTO` kembali ke root lalu berpindah ke tab **PINDAI** (dari Riwayat via `HistoryScreen.onRequestScan`, dari Beranda via `onNavigateToTab(1)`). | `lib/presentation/result/result_screen.dart`, `lib/presentation/result/widgets/non_meat_rejection_view.dart`, `lib/presentation/history/history_screen.dart`, `lib/presentation/shell_screen.dart`, `lib/presentation/home/home_screen.dart` | Navigasi PINDAI LAGI konsisten dari semua asal. |
| 9 | ~~**`deleteAll()` belum ada di UI & pilih banyak riwayat**~~ — **✅ Selesai.** `HistoryScreen` kini menyediakan bar **PILIH / PILIH SEMUA**, **HAPUS TERPILIH**, dan **HAPUS SEMUA** beserta konfirmasi; tombol `EKSPOR` tetap placeholder. | `lib/presentation/history/history_screen.dart`, `lib/presentation/providers/history_provider.dart` | Tinggal implementasikan ekspor CSV/PDF jika dibutuhkan. |
| 10 | ~~**Kamera aktif kembali di balik `ResultScreen` pasca-`pushReplacement`**~~ — **✅ Selesai.** `ShellScreen` membatasi `isCaptureActive` dengan `_isRouteTop`, dan `CaptureScreen` melacak `_isHostingRouteCurrent` lewat `ModalRoute.of(context)?.isCurrent` di `didChangeDependencies()` sehingga live camera tetap nonaktif selama tertutup `ResultScreen`; kamera hanya menyala kembali **setelah** rute hasil ditutup bila sesi kamera pengguna (`_isCameraSessionStarted`) masih berlangsung di tab Pindai. | `lib/presentation/capture/capture_screen.dart`, `lib/presentation/shell_screen.dart` | Kamera hanya aktif kembali saat tab Pindai benar-benar terlihat di rute teratas. |
| 11 | ~~**Race condition batal + analisis ulang cepat (`AppLoadingOverlay`)**~~ — **✅ Selesai.** `AppLoadingOverlay.show()` mengembalikan token generasi (`_activeToken`), `hide({int? token})` mengabaikan token usang serta membungkus `remove()` dalam `try/catch`, dan `startMeatAnalysis()` memeriksa `scanProvider.requestGeneration` agar request lama yang terlambat *unwind* tidak menutup overlay baru atau memicu SnackBar palsu. | `lib/presentation/capture/scan_flow_helper.dart`, `lib/presentation/widgets/loading_overlay.dart` | Pembatalan & analisis ulang beruntun kini terisolasi per generasi request. |
| 12 | ~~**Edge-case lifecycle kamera pada `CaptureScreen` & `CaptureCameraService`**~~ — **✅ Selesai.** Tombol shutter (`CaptureShutterButton`) dinonaktifkan & `_handleCaptureAction()` diblokir saat status kamera `idle`/`initializing`, `_isRouteCovered` dilindungi `try/finally`, serta `takePicture()`, `toggleFlash()`, dan `setFocusPoint()` diantrekan melalui `_runSerialized`. | `lib/presentation/capture/capture_screen.dart`, `lib/presentation/capture/capture_camera_service.dart` | Seluruh operasi controller tersinkronisasi aman tanpa race init/dispose. |
| 13 | ~~**Race condition & manajemen state di `ScanProvider`, `HistoryProvider`, `FtueProvider`, `AnalyzeMeatUseCase`, & `DbHelper`**~~ — **✅ Selesai.** Menambahkan guard `dispose()` & pembatalan generasi di provider (`ScanProvider.isBusy`, `selectImage`/`clearSelection` membatalkan request aktif, null outcome -> `ScanState.error`), rollback baris DB saat pembatalan terjadi di `AnalyzeMeatUseCase.save()`, `HistoryProvider.items` sebagai `List.unmodifiable`, reset `_errorMessage` & hapus per-ID di `deleteSelected()`, antrean simpan & tulis atomik FTUE (temp file + rename), serta sinkronisasi `_openEpoch` pada `DbHelper.close()`. | `lib/presentation/providers/scan_provider.dart`, `lib/presentation/preview/preview_screen.dart`, `lib/presentation/providers/history_provider.dart`, `lib/presentation/providers/ftue_provider.dart`, `lib/data/repositories/local_ftue_preferences_repository.dart`, `lib/domain/usecases/analyze_meat_usecase.dart`, `lib/data/db/db_helper.dart` | Manajemen state & I/O lokal aman terhadap pembatalan, dispose, dan pemanggilan konkuren. |
| 14 | ~~**Pelanggaran batas Clean Architecture di `scan_flow_helper.dart` & klasifikasi error `Dio`/`PredictionResponseModel`**~~ — **✅ Selesai.** `scan_flow_helper.dart` tidak lagi mengimpor `dart:io` maupun `data/api/api_endpoints.dart` dan menggunakan `ServerHealthRepository` dari `Provider` + `ScanProvider.isBusy`; `MeatPredictionRemoteDataSourceImpl` memakai timeout terikat pada `/health`, memetakan `HandshakeException`/`TlsException`/`HttpException` ke `NetworkException`, dan membedakan pesan error non-prediksi; `PredictionResponseModel` melakukan clamp `confidence` ke `0.0..1.0` & mendukung `fallbackModelType` dari model yang diminta. | `lib/presentation/capture/scan_flow_helper.dart`, `lib/data/api/meat_prediction_remote_datasource.dart`, `lib/data/models/prediction_response_model.dart`, `lib/data/repositories/remote_meat_classifier_repository.dart` | Batas Clean Architecture bersih dan pemetaan error/skor model lebih presisi. |
| 15 | ~~**Kedipan visual (`blink`) saat transisi `CaptureScreen` ⇄ `PreviewScreen`/`ResultScreen`**~~ — **✅ Selesai.** (a) *Capture → Preview*: `didUpdateWidget()` tidak lagi memanggil `_deactivateCamera(clearFrozenCapture: true)` saat Pindai hanya ditutup sub-rute — `clearFrozenCapture: false` dipakai dan pemanggilan dilewati bila `_isRouteCovered && _cameraStatus == idle`, sehingga frame beku tetap tampil selama animasi push dan `shutterLabel` bertahan `'AMBIL FOTO'` (bukan `'MULAI KAMERA'`). (b) *Kembali dari Preview/Result*: `_frozenCapturePath` tidak lagi dibuang di `_handleCaptureAction()` `finally`, `didUpdateWidget()`, maupun awal `_activateCamera()` selama `_isCameraSessionStarted`; `_activateCamera(preserveFrozenUntilReady: true)` dari `_maybeResumeCameraSession()` menahan frame beku sampai status terminal (`ready`/`permissionDenied`/`permissionPermanentlyDenied`/`unavailable`/`error`) lalu melepasnya atomik di dalam `setState`, ditambah flag `_isResumingCamera` yang menahan `shutterLabel` di `'AMBIL FOTO'` (bukan `'MENYIAPKAN...'`) dan parameter `suppressInitializingIndicator` pada `CaptureViewfinder` untuk auto-resume tanpa frame beku. Start manual `MULAI KAMERA` tetap menampilkan `"Menyalakan kamera..."` & `'MENYIAPKAN...'`. | `lib/presentation/capture/capture_screen.dart`, `lib/presentation/capture/widgets/capture_viewfinder.dart`, `test/capture_screen_test.dart` | Empat widget test regresi anti-kedip menahan `initialize()` kedua via `Completer<void>` dan memverifikasi `"Kamera Belum Aktif"`, `"Menyalakan kamera..."`, dan `'MENYIAPKAN...'` tidak pernah muncul selama transisi. |

### 🟡 P2 — UX, Performa & Keandalan Lapangan

- [x] **Izin kamera/galeri & status perangkat (`permission_handler`)** — `SettingsScreen` menampilkan status izin Kamera & Galeri/Foto beserta tombol minta izin & pintasan **BUKA PENGATURAN SISTEM** (`openAppSettings()`).
- [x] **Navigasi Back & pintasan Beranda** — `ShellScreen` kini dibungkus `PopScope(canPop: _currentIndex == 0)` sehingga tombol Back di tab `PINDAI`/`RIWAYAT` kembali ke `BERANDA` dulu sebelum keluar; kartu **UNGGAH** di `HomeScreen` langsung membuka galeri menuju `PreviewScreen`, dan ikon `Settings` di AppBar terhubung ke `SettingsScreen`.
- [x] **Efisiensi animasi `CaptureScreen`** — `CaptureScreen` kini dibungkus `TickerMode(enabled: _currentIndex == 1, ...)` di `ShellScreen` sehingga `_pulseController` berhenti otomatis saat tab `PINDAI` tidak aktif.
- [ ] **Resiliensi error, feedback hapus, & empty state `HistoryScreen`** — tambahkan tombol `COBA LAGI` di `_buildErrorState` serta `RefreshIndicator` di `HistoryScreen`; cek `errorMessage` sebelum menampilkan SnackBar sukses hapus; arahkan empty state saat `items.isEmpty` ke tab Pindai (bukan `RESET FILTER` *no-op*); keluar dari mode pilih banyak saat Back ditekan; tambahkan panduan pencahayaan & input opsional `meat_type`.
- [ ] **Safety fallback `StatusBadge` & perbaikan `AskAiBottomSheet`** — ubah fallback `StatusBadge.fromResult` agar label tak dikenal/`non_meat` tidak tampil hijau `FRESH`; perbaiki kontras chip `half_fresh` di `AskAiBottomSheet` (`statusInkColor`), cegah overflow keyboard di layar sempit (`~640dp`), dan dukung pembatalan `/llm/advice` saat sheet ditutup.
- [ ] **Penyempurnaan FTUE Coach Marks & guard picker/izin** — perbaiki tombol `Kembali` pada `CoachMarkOverlay` agar tidak *loop* jika ada langkah dilewati, tutup overlay FTUE saat Back ditekan, ukur ulang saat `didChangeMetrics()`, tambahkan `ModalBarrier`/`Semantics(scopesRoute: true)` pada frame awal, cegah double-tap `ImagePicker` di `HomeScreen`/`CaptureScreen`, dan beri arahan `openAppSettings()` saat izin `permanentlyDenied` di `SettingsScreen`.

### 🔵 P3 — Pengujian, Build & Dokumentasi

- [x] **Build ulang APK & regresi E2E pasca-redesain** — `AutomationTest` (Appium + WebdriverIO + Allure) terpasang dan seluruh 4 spec (`home`, `capture`, `history`, `navigation`) lulus.
- [ ] **Widget tests lanjutan, aset, & aksesibilitas** — selaraskan `pubspec.yaml` (deklarasikan font `PlusJakartaSans` / hapus entri `- assets/model/` & deskripsi `"On-device..."` yang usang), tambahkan guard `isNaN`/clamp pada `.toInt()` persentase di `freshness_result_cards.dart` & `history_card.dart`, perbaiki potensi tabrakan badge `ResultImagePreview` & tinggi tetap `56dp` bottom nav pada text-scale besar, serta lengkapi `Semantics(button: true)` di `PressableScale` dan perbesar target sentuh `<44dp`.

---

*Dokumentasi ini diperbarui berdasarkan analisis source code proyek MeatFresh AI (`MobileApps/` & `FastAPI/`).*
*Versi: 1.5.2 (Transisi Pindai ⇄ Pratinjau/Hasil Bebas Kedip + Sesi Kamera Berkelanjutan + Live Camera Viewfinder + FTUE Coach Marks) | Flutter SDK: ^3.13.1 | Terakhir diperbarui: Desember 2026*
