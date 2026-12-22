# Laporan Commit Tiap Anggota — Meat Fresh AI

**Proyek:** Meat Fresh AI — Deteksi Kesegaran Daging Berbasis Citra (PBL Terintegrasi, Semester 5)
**Repository:** [ezreals-ares/PBL_Meat_Freshness](https://github.com/ezreals-ares/PBL_Meat_Freshness)
**Branch yang dilaporkan:** `dev` (branch aktif pengembangan)
**Periode commit:** 9 September 2026 – 22 Desember 2026
**Tanggal laporan dibuat:** 22 Desember 2026, 08.40 WIB
**Sumber data:** Riwayat commit GitHub branch `dev`, dicek langsung pada 22 Desember 2026

## Ringkasan

Total **135 commit** oleh **4 kontributor** di branch `dev` selama periode tersebut.

| Anggota | GitHub | Peran | Commit | Persentase | Commit pertama | Commit terakhir |
|---|---|---|---|---|---|---|
| Nawaf Azril Annaufal | `ezreals-ares` | Project Manager | 112 | 83,0% | 09 Sep 2026 11.12 WIB | 22 Des 2026 08.24 WIB |
| Rafi Abyantara Pratama | `rafi1624` | Mobile Engineer | 14 | 10,4% | 22 Okt 2026 09.26 WIB | 30 Nov 2026 09.04 WIB |
| Adellia Salsa Al Barra | `Adellia03` | QA / Tester — QA Lead | 6 | 4,4% | 12 Okt 2026 09.46 WIB | 02 Des 2026 22.56 WIB |
| Bima Adiwijaya | `bimaadiwijaya8` | ML Engineer | 3 | 2,2% | 21 Okt 2026 16.44 WIB | 03 Des 2026 08.29 WIB |

## Nawaf Azril Annaufal — Project Manager

- **GitHub:** [ezreals-ares](https://github.com/ezreals-ares)
- **Total commit di `dev`:** 112 (86 commit langsung, 26 merge commit)
- **Periode aktif:** 09 Sep 2026 11.12 – 22 Des 2026 08.24 WIB

**Fokus pekerjaan:** inisiasi Flutter, FastAPI (`/predict/svm` dan `/predict/netv2`, autentikasi API key, rate limiting, validasi heuristik non-meat), integrasi Dio dan arsitektur domain/data/presentation, dokumentasi dan README, pengujian E2E Appium WebdriverIO dengan Allure reporting dan pengujian unit data/domain, modularisasi widget home/capture/result, hardening SQLite dan parsing model, optimasi performa (classify-first, shell, preview, riwayat), SettingsScreen dan pengecekan kesehatan server (ServerHealthRepository, endpoint /health), fullscreen image viewer hasil scan, multi-select dan batch delete riwayat, transisi tab dan indikator bottom nav, serta sinkronisasi dokumentasi (README, DOKUMENTASI v1.4.0) dan spesifikasi E2E, migrasi asisten food-safety LLM dari Groq ke Google AI Studio Gemini (fallback model, retry, penanganan 503, render Markdown AI) dan dokumentasi alur training SVM, animasi keyboard dan layout Markdown AskAiBottomSheet, FTUE Coach Marks (core, provider, overlay, dan kontrol settings), live camera viewfinder, upload langsung dari home, dan tur FTUE per layar, perbaikan navigasi (cegah kedip transisi tab, PINDAI LAGI kembali ke tab Scan dari asal mana pun, Back dari Scan/History kembali ke Home, dan cegah refresh riwayat diam-diam), pembatalan request scan dan blokir Back saat analisis, penanganan overlay offline dan spam request, perbaikan kamera (cegah reaktivasi background dan serialisasi operasi controller) serta race cancel/state (P1 #7–#14, P2 #2), migrasi penuh aplikasi ke SVM dan penghapusan endpoint, model, dan ai-edge-litert MobileNetV2 beserta sinkronisasi dokumentasi SVM-only, serta me-merge PR dari branch fs1, fs3, dan fs4, termasuk PR #18 dan PR #19, me-merge branch fs2 dan fs3 ke fs1, dan menambahkan notebook perbandingan SVM vs Random Forest, badge status server online/offline di home, precaching gambar dan ikon aplikasi, start manual sesi kamera, penghapusan ekspor History, kartu server Settings, dan ikon header Result, serta catatan arsitektur dan transisi kamera P1 #15, dark mode, lokalisasi ID/EN, UX daging merah, dan revisi UI, update namespace Android com.meatfresh.ai, release signing, dan metadata pubspec, update DOKUMENTASI.md ke v1.9.0 dan Appium POMs/specs/MainActivity untuk UI yang didesain ulang, serta me-merge PR #20 dari branch fs1, menambahkan temuan perbaikan pasca-v1.9.0 beserta backlog fitur, me-merge PR #22 dari branch fs1, serta mempublikasikan laporan Milestone 3, manual book, presentasi, dan poster dan me-merge PR #23 dari branch fs1.

### Daftar commit

| Tanggal (WIB) | SHA | Pesan commit |
|---|---|---|
| 22 Des 2026 08.24 | `2b8e728` | Merge pull request #23 from ezreals-ares/fs1 |
| 22 Des 2026 08.22 | `052cd16` | docs(milestone3): publish Milestone 3 report, manual book, presentation, and poster |
| 09 Des 2026 19.31 | `e9227aa` | Merge pull request #22 from ezreals-ares/fs1 |
| 09 Des 2026 19.29 | `e659e25` | docs(mobile): add post-v1.9.0 improvement findings and feature backlog |
| 06 Des 2026 10.53 | `749abce` | Merge pull request #20 from ezreals-ares/fs1 |
| 06 Des 2026 10.46 | `f78678a` | docs(mobile): update DOKUMENTASI.md to v1.9.0 |
| 06 Des 2026 10.46 | `05bfe82` | test(e2e): update Appium POMs, specs, and MainActivity for redesigned UI |
| 06 Des 2026 10.46 | `1b6f68f` | feat(mobile): add dark mode, ID/EN localization, red-meat UX, and UI revisions |
| 06 Des 2026 10.46 | `7dd450c` | build(android): update com.meatfresh.ai namespace, release signing, and pubspec metadata |
| 03 Des 2026 21.08 | `9c69782` | docs(mobile): update architecture and P1 #15 camera transition notes |
| 03 Des 2026 21.08 | `c04d2a1` | refactor(ui): remove History export, Settings server card, and Result header icon |
| 03 Des 2026 21.08 | `6b0c232` | fix(capture): add manual camera session start and eliminate transition blinks |
| 03 Des 2026 21.07 | `b3c6eeb` | feat(home): add online/offline server badge, app icon, and image precaching |
| 03 Des 2026 09.47 | `07d164c` | Merge pull request #19 from ezreals-ares/fs1 |
| 03 Des 2026 08.33 | `69f2724` | Merge branch 'fs3' of https://github.com/ezreals-ares/PBL_Meat_Freshness into fs1 |
| 03 Des 2026 08.33 | `8aed7e9` | feat(NB): add notebook svm vs rf |
| 03 Des 2026 00.00 | `8dce4c7` | Merge branch 'fs2' of https://github.com/ezreals-ares/PBL_Meat_Freshness into fs1 |
| 02 Des 2026 21.08 | `1ebf4c7` | Merge pull request #18 from ezreals-ares/fs1 |
| 02 Des 2026 20.58 | `cc5c5f7` | docs: update README, DOKUMENTASI.md, and AutomationTest for SVM-only migration |
| 02 Des 2026 20.57 | `83b60fc` | refactor(fastapi): remove MobileNetV2 endpoint, model, and ai-edge-litert |
| 02 Des 2026 20.57 | `e4c775b` | feat(mobile): migrate app fully to SVM and add connection-check button feedback |
| 02 Des 2026 16.33 | `899275e` | docs(mobile): update audit priorities and mark P1 #10-#14 resolved |
| 02 Des 2026 16.33 | `6e0f594` | fix(scan): eliminate cancel/state races and enforce clean architecture (P1 #11, #13, #14) |
| 02 Des 2026 16.32 | `2d9cb7c` | fix(camera): prevent background reactivation and serialize controller ops (P1 #10, #12) |
| 02 Des 2026 15.52 | `906f13e` | fix(navigation): return to Home tab on Back from Scan or History (P2 #2) |
| 02 Des 2026 15.39 | `4677a4a` | fix(scan): prevent offline overlay hang, request spam, and show top error SnackBar |
| 02 Des 2026 13.55 | `57612c5` | docs(mobile): mark P1 #7 and #8 resolved in DOKUMENTASI.md |
| 02 Des 2026 13.55 | `8eca28b` | fix(scan): support request cancellation and block Back during analysis |
| 02 Des 2026 13.55 | `1533152` | fix(navigation): route PINDAI LAGI back to Scan tab from any origin |
| 02 Des 2026 02.08 | `122e7a0` | style(ui): remove redundant status badges and labels on Home and Scan screens |
| 02 Des 2026 02.08 | `a022a88` | fix(navigation): prevent tab transition blink and silent history refresh |
| 02 Des 2026 01.27 | `21b7b16` | docs: update README.md and MobileApps/DOKUMENTASI.md for live camera, direct upload, and FTUE |
| 02 Des 2026 01.27 | `eb1c12e` | feat(capture): add live camera viewfinder, direct home upload, and screen FTUE tours |
| 02 Des 2026 01.27 | `28dc0f1` | feat(ftue): add FTUE Coach Marks core, provider, overlay, and settings controls |
| 02 Des 2026 01.26 | `e0ff36f` | fix(llm): smooth AskAiBottomSheet keyboard animation and Markdown layout |
| 30 Nov 2026 20.08 | `00d506f` | docs(report): update CommitReport.md |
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
| 28 Nov 2026 23.39 | `1bbaff5` | test(mobile): add domain model tests, update usecase tests, and sync documentation |
| 28 Nov 2026 23.39 | `004afc3` | perf(mobile): switch AnalyzeMeatUseCase to classify-first with null guards and interface contracts |
| 28 Nov 2026 23.39 | `b1ab342` | refactor(mobile): centralize non_meat constant, add value equality, and remove statusEmoji |
| 28 Nov 2026 23.22 | `5493523` | test(mobile): add data layer unit tests and sync documentation |
| 28 Nov 2026 23.22 | `93ee1c7` | perf(mobile): add API upload/timeout guards and collision-safe local image storage |
| 28 Nov 2026 23.22 | `346efb3` | refactor(mobile): decouple model codec, harden parsing, and use exhaustive routing |
| 28 Nov 2026 23.22 | `459274b` | fix(mobile): harden SQLite init, index created_at, and clean up orphan scan images |
| 28 Nov 2026 22.48 | `50a0429` | docs(mobile): update history screen tests and sync v1.3.0 documentation |
| 28 Nov 2026 22.48 | `77ae62e` | perf(mobile): optimize shell, preview, history rendering, and filtering |
| 28 Nov 2026 22.48 | `2455394` | refactor(mobile): modularize home, capture, and result screen widgets |
| 28 Nov 2026 22.48 | `c560740` | refactor(mobile): clean up obsolete widgets and extract shared UI components |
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
- **Total commit di `dev`:** 6 (5 commit langsung, 1 merge commit)
- **Periode aktif:** 12 Okt 2026 09.46 – 02 Des 2026 22.56 WIB

**Fokus pekerjaan:** inisiasi awal proyek (PBL Init) dan rekomendasi penyimpanan, integration test, splash screen, serta merge branch `dev` ke fs2.

### Daftar commit

| Tanggal (WIB) | SHA | Pesan commit |
|---|---|---|
| 02 Des 2026 22.56 | `de1c01d` | splash screen |
| 02 Des 2026 13.07 | `385cb9a` | Merge branch 'dev' into fs2 |
| 23 Nov 2026 04.57 | `b9c6260` | add integration_test |
| 12 Okt 2026 09.57 | `9a4f93d` | PBL Init |
| 12 Okt 2026 09.54 | `adea119` | PBL Init |
| 12 Okt 2026 09.46 | `8d00558` | Menambahkan Rekomendasi Penyimpanan |

## Bima Adiwijaya — ML Engineer

- **GitHub:** [bimaadiwijaya8](https://github.com/bimaadiwijaya8)
- **Total commit di `dev`:** 3
- **Periode aktif:** 21 Okt 2026 16.44 – 03 Des 2026 08.29 WIB

**Fokus pekerjaan:** pelatihan model MobileNetV2 di Google Colab, dikirim via branch fs3 (PR #2 dan PR #4), serta penggantian ikon launcher dan web aplikasi dengan ikon MeatFresh AI.

### Daftar commit

| Tanggal (WIB) | SHA | Pesan commit |
|---|---|---|
| 03 Des 2026 08.29 | `16ec06b` | feat(mobile): replace default launcher and web icons with MeatFresh AI icon |
| 02 Nov 2026 06.46 | `4ac340a` | Dibuat menggunakan Colab |
| 21 Okt 2026 16.44 | `c6c1665` | Dibuat menggunakan Colab |

## Status Branch Lain (per 22 Desember 2026)

| Branch | Keterangan |
|---|---|
| `dev` | Branch aktif. 135 commit, 4 kontributor. Commit terakhir: `Merge pull request #23 from ezreals-ares/fs1` oleh Nawaf, 22 Desember 2026 pukul 08.24 WIB. |
| `fs1` | 131 commit — seluruh isi `dev` sudah masuk fs1 kecuali merge commit PR #19 (`07d164c`), PR #20 (`749abce`), PR #22 (`e9227aa`), dan PR #23 (`2b8e728`). fs1 tidak punya commit baru yang belum masuk `dev`; commit `052cd16` tanggal 22 Desember 2026 (publikasi laporan Milestone 3, manual book, presentasi, dan poster) sudah masuk `dev` lewat PR #23. |
| `fs2` | 99 commit — seluruh isi fs2 kini sudah masuk `dev` lewat PR #19 (merge 3 Des 2026 pukul 09.47 WIB), termasuk `b9c6260` "add integration_test", `385cb9a` "Merge branch 'dev' into fs2", dan `de1c01d` "splash screen" oleh Adellia03. fs2 tertinggal 36 commit dari `dev` (18 commit 2 Desember 2026, 9 commit 3 Desember 2026, 5 commit 6 Desember 2026, 2 commit 9 Desember 2026, dan 2 commit 22 Desember 2026). |
| `fs3` | 115 commit — 2 commit Bima (Colab, 21 Okt dan 1 Nov 2026) dan commit ikon `16ec06b` (3 Des 2026) sudah masuk `dev` lewat PR #19. fs3 tertinggal 20 commit dari `dev`: `b9c6260` "add integration_test" (23 Nov 2026), `385cb9a` "Merge branch 'dev' into fs2" dan `de1c01d` "splash screen" (pekerjaan Adellia03 dari fs2, 2 Des 2026), `8dce4c7` (merge fs2 ke fs1), `8aed7e9` (notebook svm vs rf), `69f2724` (merge fs3 ke fs1), `07d164c` (merge PR #19), dan 4 commit fs1 tanggal 3 Desember 2026 (`b3c6eeb`, `6b0c232`, `c04d2a1`, `9c69782`), serta 5 commit tanggal 6 Desember 2026 termasuk merge PR #20 (`749abce`), 2 commit tanggal 9 Desember 2026 (`e659e25` dan merge PR #22 `e9227aa`), dan 2 commit tanggal 22 Desember 2026 (`052cd16` dan merge PR #23 `2b8e728`). |
| `fs4` | 58 commit — commit `d2a3e5f` LLM Groq oleh Rafi (30 Nov 2026 09.04 WIB) kini sudah masuk `dev` lewat PR #17. Sebelumnya isinya pekerjaan Rafi (redesign UI 22 Nov 2026), sudah di-merge ke `dev` lewat PR #11. fs4 tertinggal 77 commit dari `dev` (6 commit 22 November 2026, 1 commit 23 November 2026, 1 commit 24 November 2026, 15 commit 28 November 2026, 9 commit 29 November 2026, 7 commit 30 November 2026, 20 commit 2 Desember 2026, 9 commit 3 Desember 2026, 5 commit 6 Desember 2026, 2 commit 9 Desember 2026, dan 2 commit 22 Desember 2026). |
| `production` | 133 commit — `dev` di-merge ke `production` lewat PR #21 (merge 6 Des 2026 pukul 10.55 WIB, `42587d9`). Production kini berisi 131 commit `dev` (per 6 Desember 2026) ditambah 2 merge commit (`62b401c` PR #16 dan `42587d9` PR #21); ini merge kedua dari `dev` ke `production`. Production kini tertinggal 4 commit dari `dev`: `e659e25` dan merge PR #22 (`e9227aa`) tanggal 9 Desember 2026, serta `052cd16` dan merge PR #23 (`2b8e728`) tanggal 22 Desember 2026. |
