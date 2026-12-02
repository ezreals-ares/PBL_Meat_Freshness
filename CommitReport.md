# Laporan Commit Tiap Anggota — Meat Fresh AI

**Proyek:** Meat Fresh AI — Deteksi Kesegaran Daging Berbasis Citra (PBL Terintegrasi, Semester 5)
**Repository:** [ezreals-ares/PBL_Meat_Freshness](https://github.com/ezreals-ares/PBL_Meat_Freshness)
**Branch yang dilaporkan:** `dev` (branch aktif pengembangan)
**Periode commit:** 9 September 2026 – 30 November 2026
**Tanggal laporan dibuat:** 30 November 2026, 20.08 WIB
**Sumber data:** Riwayat commit GitHub branch `dev`, dicek langsung pada 30 November 2026

## Ringkasan

Total **95 commit** oleh **4 kontributor** di branch `dev` selama periode tersebut.

| Anggota | GitHub | Peran | Commit | Persentase | Commit pertama | Commit terakhir |
|---|---|---|---|---|---|---|
| Nawaf Azril Annaufal | `ezreals-ares` | Project Manager | 76 | 80.0% | 09 Sep 2026 11.12 WIB | 30 Nov 2026 20.07 WIB |
| Rafi Abyantara Pratama | `rafi1624` | Mobile Engineer | 14 | 14.7% | 22 Okt 2026 09.26 WIB | 30 Nov 2026 09.04 WIB |
| Adellia Salsa Al Barra | `Adellia03` | QA / Tester — QA Lead | 3 | 3.2% | 12 Okt 2026 09.46 WIB | 12 Okt 2026 09.57 WIB |
| Bima Adiwijaya | `bimaadiwijaya8` | ML Engineer | 2 | 2.1% | 21 Okt 2026 16.44 WIB | 02 Nov 2026 06.46 WIB |

## Nawaf Azril Annaufal — Project Manager

- **GitHub:** [ezreals-ares](https://github.com/ezreals-ares)
- **Total commit di `dev`:** 76 (57 commit langsung, 19 merge commit)
- **Periode aktif:** 09 Sep 2026 11.12 – 30 Nov 2026 20.07 WIB

**Fokus pekerjaan:** inisiasi Flutter, FastAPI (`/predict/svm` dan `/predict/netv2`, autentikasi API key, rate limiting, validasi heuristik non-meat), integrasi Dio dan arsitektur domain/data/presentation, dokumentasi dan README, pengujian E2E Appium WebdriverIO dengan Allure reporting dan pengujian unit data/domain, modularisasi widget home/capture/result, hardening SQLite dan parsing model, optimasi performa (classify-first, shell, preview, riwayat), SettingsScreen dan pengecekan kesehatan server (ServerHealthRepository, endpoint /health), fullscreen image viewer hasil scan, multi-select dan batch delete riwayat, transisi tab dan indikator bottom nav, serta sinkronisasi dokumentasi (README, DOKUMENTASI v1.4.0) dan spesifikasi E2E, migrasi asisten food-safety LLM dari Groq ke Google AI Studio Gemini (fallback model, retry, penanganan 503, render Markdown AI) dan dokumentasi alur training SVM, serta me-merge PR dari branch fs1, fs3, dan fs4.

### Daftar commit

| Tanggal (WIB) | SHA | Pesan commit |
|---|---|---|
| 30 Nov 2026 20.07 | `8f65093` | Merge pull request #17 from ezreals-ares/fs1 |
| 30 Nov 2026 20.05 | `1f4ee68` | docs(report): update CommitReport.md |
| 30 Nov 2026 12.57 | `835abc7` | fix(mobile): render AI Markdown responses and extend LLM receive timeout |
| 30 Nov 2026 12.57 | `c5720aa` | fix(llm): add Gemini fallback models, retry logic, and 503 handling |
| 30 Nov 2026 10.13 | `2194e73` | feat(llm): merge fs4 and migrate food-safety assistant from Groq to Google AI Studio Gemini |
| 30 Nov 2026 09.55 | `842d3a7` | feat(docs): add SVM training flow documentation for meat freshness classification |
| 29 Nov 2026 00.57 | `c273b4c` | Merge pull request #15 from ezreals-ares/fs1 |
| 29 Nov 2026 00.56 | `9b71965` | docs: sync root README, MobileApps DOKUMENTASI, and AutomationTest README |
| 29 Nov 2026 00.49 | `1f3d83a` | feat(mobile): add fullscreen image viewer on scan results and sync documentation |
| 29 Nov 2026 00.49 | `b76c0ba` | feat(mobile): add multi-select, select-all, batch delete, and delete-all in HistoryScreen |
| 29 Nov 2026 00.49 | `aaaa106` | feat(mobile): add SettingsScreen and replace HomeScreen top-right action |
| 29 Nov 2026 00.49 | `64eda00` | feat(mobile): add ServerHealthRepository and /health check endpoint |
| 29 Nov 2026 00.16 | `dea7f7a` | test(e2e): sync history E2E specs and mobile docs with UI updates |
| 29 Nov 2026 00.16 | `35b08b2` | refactor(mobile): remove search bar and filter icon from HistoryScreen |
| 29 Nov 2026 00.16 | `dca1d78` | feat(mobile): add smooth tab transition and sliding bottom nav indicator in ShellScreen |
| 28 Nov 2026 23.46 | `2fa5d63` | Merge pull request #14 from ezreals-ares/fs1 |
| 28 Nov 2026 23.39 | `b1ab342` | refactor(mobile): centralize non_meat constant, add value equality, and remove statusEmoji |
| 28 Nov 2026 23.39 | `1bbaff5` | test(mobile): add domain model tests, update usecase tests, and sync documentation |
| 28 Nov 2026 23.39 | `004afc3` | perf(mobile): switch AnalyzeMeatUseCase to classify-first with null guards and interface contracts |
| 28 Nov 2026 23.22 | `5493523` | test(mobile): add data layer unit tests and sync documentation |
| 28 Nov 2026 23.22 | `93ee1c7` | perf(mobile): add API upload/timeout guards and collision-safe local image storage |
| 28 Nov 2026 23.22 | `459274b` | fix(mobile): harden SQLite init, index created_at, and clean up orphan scan images |
| 28 Nov 2026 23.22 | `346efb3` | refactor(mobile): decouple model codec, harden parsing, and use exhaustive routing |
| 28 Nov 2026 22.48 | `77ae62e` | perf(mobile): optimize shell, preview, history rendering, and filtering |
| 28 Nov 2026 22.48 | `50a0429` | docs(mobile): update history screen tests and sync v1.3.0 documentation |
| 28 Nov 2026 22.48 | `c560740` | refactor(mobile): clean up obsolete widgets and extract shared UI components |
| 28 Nov 2026 22.48 | `2455394` | refactor(mobile): modularize home, capture, and result screen widgets |
| 28 Nov 2026 19.50 | `61521d2` | Merge pull request #13 from ezreals-ares/fs1 |
| 28 Nov 2026 19.42 | `aa6991f` | feat(mobile): handle non-meat rejection and clean up scan images |
| 28 Nov 2026 19.42 | `9a4eff6` | feat(fastapi): add heuristic non-meat validation for predictions |
| 24 Nov 2026 00.29 | `411aa7d` | docs(report): update CommitReport.md |
| 22 Nov 2026 13.56 | `39e7794` | feat: add CommitReport.md |
| 22 Nov 2026 13.43 | `aa193fc` | Merge pull request #12 from ezreals-ares/fs1 |
| 22 Nov 2026 13.40 | `41b2910` | feat: add LICENSE file and update README.md with project details and usage instructions |
| 22 Nov 2026 13.07 | `6004bad` | Merge branch 'dev' of https://github.com/ezreals-ares/PBL_Meat_Freshness into fs1 |
| 22 Nov 2026 13.01 | `9ddbde9` | test(e2e): add Appium WebdriverIO suite with Allure reporting |
| 22 Nov 2026 12.09 | `f66ce29` | Merge pull request #11 from ezreals-ares/fs4 |
| 22 Nov 2026 11.27 | `0604b3e` | Merge pull request #10 from ezreals-ares/fs1 |
| 20 Nov 2026 02.22 | `7439290` | feat(mobile): require dart-define API config, API key header, and build guide |
| 20 Nov 2026 01.28 | `ccf537c` | feat(fastapi): add API key auth and sliding-window rate limiting |
| 16 Nov 2026 20.37 | `2ff76d0` | Merge pull request #9 from ezreals-ares/fs1 |
| 16 Nov 2026 20.35 | `9dc7b64` | docs(mobile): update DOKUMENTASI.md for FastAPI Dio, DB v2, and high-priority UI |
| 16 Nov 2026 20.35 | `d8f32ea` | test(mobile): test prediction metadata persistence and usecase propagation |
| 16 Nov 2026 20.35 | `7a41298` | feat(presentation): add NetV2/SVM model selector and probability/fallback UI |
| 16 Nov 2026 20.35 | `43b361e` | feat(domain,data): persist prediction model type, probabilities, and SVM fallback |
| 16 Nov 2026 19.54 | `4e93588` | Merge pull request #8 from ezreals-ares/fs1 |
| 16 Nov 2026 19.53 | `61405d7` | fix(presentation): refresh history immediately after scan and on tab switch |
| 16 Nov 2026 19.47 | `a772a8e` | Merge pull request #7 from ezreals-ares/fs1 |
| 16 Nov 2026 19.45 | `0166785` | Merge branch 'dev' into fs1 |
| 16 Nov 2026 19.42 | `47b86a8` | Merge pull request #6 from ezreals-ares/fs4 |
| 16 Nov 2026 19.04 | `2b5ace7` | test(mobile): update widget test and add unit tests for usecase, Dio repo, model, and format |
| 16 Nov 2026 19.04 | `00e14cf` | refactor(presentation): sterilize core/presentation layers, wire DI, and use Failure state |
| 16 Nov 2026 19.03 | `2b51ac5` | feat(data): configure FastAPI Dio client, remote classifier, and Failure-based repositories |
| 16 Nov 2026 19.02 | `0a960c6` | refactor(domain): add Failure contracts, prediction entities, and AnalyzeMeatUseCase |
| 16 Nov 2026 19.01 | `e1ef8cc` | chore(mobile): add dio dependency and internet permission |
| 16 Nov 2026 14.29 | `5f362dd` | feat(fastapi): add /predict/svm and /predict/netv2 endpoints |
| 09 Nov 2026 09.48 | `8fdc2c7` | Merge pull request #5 from ezreals-ares/fs1 |
| 09 Nov 2026 09.06 | `84b25c7` | style: add one layer (MobileApps) |
| 09 Nov 2026 09.04 | `846ffcf` | feat(add): FastAPI init |
| 09 Nov 2026 09.00 | `33815b0` | feat: remove DOKUMENTASI.md from .gitignore |
| 09 Nov 2026 09.00 | `29aab7d` | feat(add): Documentation Change |
| 09 Nov 2026 08.59 | `8f9d6e7` | feat: update widget tests to include dependency injection for ScanProvider and HistoryProvider |
| 09 Nov 2026 08.58 | `9e5ed73` | feat: enhance dependency injection in main.dart for ScanProvider and HistoryProvider |
| 09 Nov 2026 08.56 | `99f8755` | feat: refactor providers to use constructor injection for dependencies |
| 09 Nov 2026 08.55 | `5e05bfb` | feat: update ClassificationResult model and add ClassificationRepository interface |
| 09 Nov 2026 08.54 | `90662bb` | feat: refactor classification data handling with ClassificationModel and update DAO methods |
| 09 Nov 2026 08.50 | `ac54024` | feat: add ClassificationResult extension for UI representation |
| 02 Nov 2026 07.00 | `01855fc` | Merge pull request #4 from ezreals-ares/fs3 |
| 22 Okt 2026 19.31 | `9efcd17` | Merge pull request #3 from ezreals-ares/fs1 |
| 22 Okt 2026 19.27 | `9a18d9e` | docs(readme): update readme & gitignore |
| 21 Okt 2026 18.09 | `44f3f5a` | Merge pull request #2 from ezreals-ares/fs3 |
| 12 Okt 2026 07.38 | `0b3b6cf` | Merge remote-tracking branch 'origin/dev' into fs1 |
| 12 Okt 2026 07.27 | `4ec02e7` | PBL Init |
| 10 Sep 2026 01.46 | `0f88b21` | Merge pull request #1 from ezreals-ares/fs1 |
| 10 Sep 2026 01.43 | `ef05122` | Flutter Init |
| 09 Sep 2026 11.12 | `941c3e7` | Initial commit |

## Rafi Abyantara Pratama — Mobile Engineer

- **GitHub:** [rafi1624](https://github.com/rafi1624)
- **Total commit di `dev`:** 14 (13 commit langsung, 1 merge commit)
- **Periode aktif:** 22 Okt 2026 09.26 – 30 Nov 2026 09.04 WIB

**Fokus pekerjaan:** implementasi dan redesign aplikasi Flutter — tema neo-brutalist, dashboard, kamera/scan, hasil klasifikasi, riwayat scan, navigasi, widget, serta model ShuffleNet; dan asisten LLM Groq untuk food-safety.

### Daftar commit

| Tanggal (WIB) | SHA | Pesan commit |
|---|---|---|
| 30 Nov 2026 09.04 | `d2a3e5f` | feat (llm) : tambah llm groq |
| 22 Nov 2026 12.07 | `4f831b9` | test: add widget tests for history and redesigned screens |
| 22 Nov 2026 12.07 | `f15f6f7` | feat(history): update scan history list UI and filter chips |
| 22 Nov 2026 12.07 | `116cf65` | feat(result): modernize classification result verdict and confidence display |
| 22 Nov 2026 12.07 | `25fa7e2` | feat(scan): redesign camera viewfinder and preview confirmation flow |
| 22 Nov 2026 12.07 | `b27938b` | feat(home): redesign dashboard layout and hero banner |
| 22 Nov 2026 12.07 | `accf833` | feat(navigation): redesign bottom navigation bar with haptic feedback |
| 22 Nov 2026 12.06 | `21965b4` | feat(widgets): implement redesigned neo-brutalist card, badge, and illustration components |
| 22 Nov 2026 12.06 | `344ec67` | chore(assets): add hero image and configure pubspec assets |
| 22 Nov 2026 12.06 | `f4f3edd` | style(theme): update typography, colors, and neo-brutalist theme |
| 16 Nov 2026 06.59 | `9a3dd5c` | fix: bug history |
| 09 Nov 2026 09.59 | `c3bafb8` | refactor: syncronize |
| 09 Nov 2026 09.50 | `fb1e6cc` | Merge branch 'dev' of https://github.com/ezreals-ares/PBL_Meat_Freshness into fs4 |
| 22 Okt 2026 09.26 | `25666f6` | feat(model): add model shufflenet |

## Adellia Salsa Al Barra — QA / Tester — QA Lead

- **GitHub:** `Adellia03`
- **Total commit di `dev`:** 3
- **Periode aktif:** 12 Okt 2026 09.46 – 12 Okt 2026 09.57 WIB

**Fokus pekerjaan:** inisiasi awal proyek (PBL Init) dan rekomendasi penyimpanan.

### Daftar commit

| Tanggal (WIB) | SHA | Pesan commit |
|---|---|---|
| 12 Okt 2026 09.57 | `9a4f93d` | PBL Init |
| 12 Okt 2026 09.54 | `adea119` | PBL Init |
| 12 Okt 2026 09.46 | `8d00558` | Menambahkan Rekomendasi Penyimpanan |

## Bima Adiwijaya — ML Engineer

- **GitHub:** [bimaadiwijaya8](https://github.com/bimaadiwijaya8)
- **Total commit di `dev`:** 2
- **Periode aktif:** 21 Okt 2026 16.44 – 02 Nov 2026 06.46 WIB

**Fokus pekerjaan:** pelatihan model MobileNetV2 di Google Colab, dikirim via branch fs3 (PR #2 dan PR #4).

### Daftar commit

| Tanggal (WIB) | SHA | Pesan commit |
|---|---|---|
| 02 Nov 2026 06.46 | `4ac340a` | Dibuat menggunakan Colab |
| 21 Okt 2026 16.44 | `c6c1665` | Dibuat menggunakan Colab |

## Status Branch Lain (per 30 November 2026)

| Branch | Keterangan |
|---|---|
| `dev` | Branch aktif. 95 commit, 4 kontributor. Commit terakhir: `Merge pull request #17 from ezreals-ares/fs1` oleh Nawaf, 30 November 2026 pukul 20.07 WIB. |
| `fs1` | 92 commit — seluruh isi fs1 sudah masuk `dev` lewat PR #17 (merge 30 Nov 2026 pukul 20.07 WIB). fs1 tertinggal 3 commit dari `dev`: merge commit `c273b4c` (PR #15), `1f4ee68` (update CommitReport.md), dan merge commit `8f65093` (PR #17) itu sendiri. |
| `fs4` | 58 commit — commit `d2a3e5f` LLM Groq oleh Rafi (30 Nov 2026 09.04 WIB) kini sudah masuk `dev` lewat PR #17. Sebelumnya isinya pekerjaan Rafi (redesign UI 22 Nov 2026), sudah di-merge ke `dev` lewat PR #11. |
| `fs3` | 3 commit — 2 commit Bima (Colab, 21 Okt dan 1 Nov 2026) ditambah initial commit. Keduanya sudah masuk `dev` lewat PR #2 dan PR #4. |
| `fs2` | 64 commit — berisi 63 commit `dev` per 22 November 2026 ditambah 1 commit `b9c6260` "add integration_test" oleh Adellia03 (23 Nov 2026 04.57 WIB). Commit tambahan ini belum di-merge ke `dev`, dan fs2 tertinggal 32 commit dari `dev`: `411aa7d` (update CommitReport.md, 24 Nov 2026), 15 commit 28 November 2026, 9 commit 29 November 2026, `1f4ee68` (update CommitReport.md, 30 Nov 2026), 5 commit LLM 30 November 2026, dan merge PR #17 (`8f65093`). |
| `production` | 89 commit — `dev` di-merge ke `production` lewat PR #16 (merge 29 Nov 2026 pukul 14.40 WIB, `62b401c`). Production kini berisi seluruh 88 commit `dev` ditambah merge commit tersebut; ini merge pertama dari `dev` ke `production`. |
