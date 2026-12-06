# Alur Pelatihan Model Klasifikasi Kesegaran Daging Menggunakan SVM (`SVM.ipynb`)

Dokumentasi ini menjelaskan secara lengkap alur (*flow*) pelatihan model **Support Vector Machine (SVM)** pada notebook [`SVM.ipynb`](./SVM.ipynb) untuk mengklasifikasikan citra daging menjadi tiga kelas: **`FRESH`** (`0`), **`HALF-FRESH`** (`1`), dan **`SPOILED`** (`2`).

---

## Ringkasan Alur (End-to-End Pipeline)

```mermaid
flowchart TD
    A["1. Konfigurasi & Seed<br/>(IMG_SIZE=224x224, N_AUG=2, SEED=42)"] --> B["2. Download Dataset Kaggle<br/>(meat_dataset, 2.266 citra)"]
    B --> C["3. Split Bawaan & Pelabelan<br/>Train: 1.815 | Test: 451"]
    C --> D["4. Resize 224x224 (BGR)"]
    D --> E1["Data Train<br/>+ N_AUG=2 Augmentasi Acak<br/>(5.445 sampel)"]
    D --> E2["Data Test<br/>+ 4 Variasi Cahaya Evaluasi<br/>(2.255 sampel)"]
    E1 --> F["5. Normalisasi Piksel (0.0 - 1.0)"]
    E2 --> F
    F --> G["6. Segmentasi Area Daging<br/>(White-Patch + HSV + Lab + Morfologi)"]
    G --> H1["Set Fitur Dasar<br/>(202 dimensi)"]
    G --> H2["Set Fitur Lanjutan<br/>(183 dimensi)"]
    H1 --> I["7. Tuning SVM (RBF)<br/>3-Fold StratifiedGroupKFold<br/>(C & gamma_x)"]
    H2 --> I
    I --> J["8. Pilih Set Fitur Terbaik via Skor CV<br/>(Terpilih: Lanjutan = 90.34%)"]
    J --> K["9. Training Model Akhir<br/>(StandardScaler + SVC RBF, probability=True)"]
    K --> L["10. Evaluasi Test, Uji Ketahanan Cahaya & Foto Lapangan"]
    L --> M["11. Simpan Artefak<br/>(.pkl & svm_config_v3.json)"]
```

---

## 1. Konfigurasi & Hyperparameter Global

Semua konstanta utama ditetapkan di awal notebook untuk menjaga konsistensi dan reprodusibilitas (`SEED = 42`):

| Parameter | Nilai | Keterangan |
| :--- | :--- | :--- |
| `CLASS_NAMES` | `["FRESH", "HALF-FRESH", "SPOILED"]` | Urutan label kelas (`0`, `1`, `2`) |
| `IMG_SIZE` | `(224, 224)` | Resolusi input citra setelah resize |
| `N_AUG` | `2` | Jumlah salinan augmentasi acak per gambar **train** |
| `AUG` | `rotation=20`, `shift=0.10`, `zoom=0.20`, `flip=True`, `brightness=(0.6, 1.4)`, `color_shift=0.15`, `gamma=(0.8, 1.25)` | Rentang augmentasi geometri & pencahayaan/warna |
| `SHIFT_NAMES` | `["terang", "gelap", "hangat", "dingin"]` | 4 kondisi cahaya deterministik (khusus **evaluasi**, tidak dipakai saat training) |
| `N_SPLITS` | `3` | Jumlah fold pada `StratifiedGroupKFold` |
| `C_GRID` | `[1, 10, 100]` | Kandidat parameter regularisasi SVM |
| `GAMMA_MULT` | `[0.3, 1, 3]` | Pengali gamma (`gamma = GAMMA_MULT / jumlah_fitur`) |

---

## 2. Dataset & Pembagian Data

Notebook menggunakan *Meat Freshness Image Dataset* dari Kaggle (total **2.266 citra**) yang diekstrak ke direktori `meat_dataset`.

- Pelabelan otomatis berdasarkan awalan nama file (`label_from_name`):
  - `HALF-FRESH*` → `1`
  - `FRESH*` → `0`
  - `SPOILED*` → `2`
- Pembagian dataset menggunakan struktur folder bawaan:
  - Folder `train` → **Data Train** (**1.815 gambar**)
  - Folder `valid` → **Data Test** (**451 gambar**)

| Kelas | Label | Jumlah Train | Jumlah Test |
| :--- | :---: | :---: | :---: |
| `FRESH` | `0` | 675 | 178 |
| `HALF-FRESH` | `1` | 630 | 159 |
| `SPOILED` | `2` | 510 | 114 |
| **Total** | | **1.815** | **451** |

---

## 3. Preprocessing, Augmentasi & Variasi Cahaya

### 3.1 Preprocessing Dasar
1. **`load_and_resize(path)`**: membaca gambar menggunakan OpenCV (`cv2.imread`, format BGR `uint8` 0–255) dan mengubah ukurannya menjadi `224 × 224`.
2. **`normalize01(img_u8)`**: mengubah tipe data ke `float32` dan membagi nilai piksel dengan `255.0` sehingga berada pada rentang `0.0 – 1.0`.

### 3.2 Augmentasi Data Train (`augment`)
Hanya diterapkan pada **data train** sebanyak `N_AUG = 2` salinan per gambar asli (sehingga total sampel train menjadi `1.815 + 3.630 = 5.445` sampel). Setiap salinan mendapat kombinasi acak:
- **Geometri** (`cv2.warpAffine` dengan `BORDER_REPLICATE` & `cv2.flip`):
  - Rotasi: `±20°`
  - Zoom: `0.8× – 1.2×`
  - Pergeseran (*shift*): `±10%` lebar/tinggi gambar
  - Flip horizontal: peluang `50%`
- **Cahaya & Warna**:
  - Brightness multiplier: `[0.6, 1.4]`
  - Color shift (gain per channel BGR): `1 ± 0.15` (`[0.85, 1.15]`)
  - Gamma correction: `[0.8, 1.25]`

### 3.3 Variasi Cahaya Data Test (`lighting_variant`)
Hanya diterapkan pada **data test** untuk mengukur ketahanan (*robustness*) model terhadap perubahan pencahayaan, sehingga total sampel evaluasi menjadi `451 × 5 = 2.255` sampel:
- `asli`: tanpa perubahan
- `terang`: intensitas `× 1.35`
- `gelap`: intensitas `× 0.65`
- `hangat`: multiplier BGR `[0.85, 1.0, 1.15]` (lebih merah/kuning)
- `dingin`: multiplier BGR `[1.15, 1.0, 0.85]` (lebih biru)

---

## 4. Segmentasi Area Daging (`segment_meat`)

Agar latar belakang (nampan, plastik, meja kayu) tidak memengaruhi fitur warna maupun tekstur, setiap gambar disegmentasi terlebih dahulu sebelum ekstraksi fitur:

1. **Koreksi Cahaya Sementara (`white_patch`)**: menyesuaikan gain tiap channel berdasarkan persentil ke-98 (dibatasi pada rentang `[0.7, 1.4]`), lalu dihaluskan dengan `GaussianBlur` kernel `7×7`. *Catatan: koreksi ini hanya dipakai untuk membentuk mask segmentasi, bukan untuk menghitung fitur warna.*
2. **Threshold Warna Daging (HSV)**: piksel kandidat daging harus memenuhi:
   - Hue (`H`): `<= 55°` atau `>= 290°` (rentang merah, pink, cokelat)
   - Saturation (`S`): `>= 0.12`
   - Value (`V`): `>= 0.10`
3. **Eliminasi Meja Kayu / Nampan**: area yang memiliki sudut warna Lab `hab = atan2(b*, max(a*, 1e-3)) >= 40°` (kekuningan-cokelat), `V < 0.65`, `S >= 0.25`, **menyentuh tepi gambar** (jarak `<= 2 px` dari sisi), dan luasnya `>= 1%` luas gambar akan dibuang dari mask. Bercak gelap di tengah daging tetap dipertahankan karena tidak menyentuh tepi.
4. **Pembersihan Morfologi**:
   - Morphological **Closing** dengan kernel elips `13×13` untuk menutup celah kecil.
   - Morphological **Opening** dengan kernel elips `9×9` untuk membuang noise/bintik kecil.
   - Mempertahankan **komponen terhubung terbesar** (*largest connected component*).
   - Mengisi lubang di dalam mask (`scipy.ndimage.binary_fill_holes`) agar bercak pucat/jamur/lemak di permukaan daging tetap masuk ke area analisis.
5. **Mekanisme Fallback**: jika proporsi area mask `< 10%` luas gambar (`MIN_COVER = 0.10`), segmentasi dianggap gagal dan **seluruh gambar** (`mask = 1`) digunakan.
   - Pada proses ekstraksi dataset, fallback terjadi pada **63** dari 5.445 sampel train dan **8** dari 2.255 sampel test.

---

## 5. Ekstraksi Dua Set Fitur (`fitur_svm_v3.npz`)

Notebook membandingkan dua set fitur yang diekstraksi secara paralel (`joblib.Parallel`) **hanya dari piksel di dalam mask daging** (`m = mask > 0`). Hasil ekstraksi disimpan ke file `fitur_svm_v3.npz` bersama array grup gambar asal (`gtr`) dan tag versi (`ttr`, `tte`).

### 5.1 Set A: `Dasar` (202 Fitur)
Menggunakan representasi warna standar dan tekstur LBP skala tunggal:
- **Histogram RGB (ternormalisasi L2)**: 3 channel × 32 bin = **96 fitur**
- **Histogram HSV (ternormalisasi L2)**: 3 channel (`H/360`, `S`, `V`) × 32 bin = **96 fitur**
- **LBP Skala Tunggal** (`radius=1`, `n_points=8`, `method="uniform"`): histogram proporsi 10 bin = **10 fitur**

### 5.2 Set B: `Lanjutan` (183 Fitur)
Dirancang agar lebih tahan terhadap perubahan intensitas cahaya dan mampu menangkap tekstur multi-skala:
- **Histogram Warna Lab & HSV (ternormalisasi L2)**:
  - `a*` (hijau–merah): 24 bin pada rentang `(-5, 45)` = **24 fitur**
  - `b*` (biru–kuning): 24 bin pada rentang `(-5, 45)` = **24 fitur**
  - `Hue` digeser (`shift_hue` +40° agar rentang merah menyatu): 20 bin pada `(0, 100)` = **20 fitur**
  - `Saturasi`: 24 bin pada `(0, 1)` = **24 fitur**
- **Momen Warna**: mean, std, dan skewness untuk `a*`, `b*`, `S`, serta kontras relatif (`L.std() / (L.mean() + 1e-6)`) dan skewness untuk `L*` = **11 fitur**
- **Luminans Relatif**: histogram L2 dari `L / (L.mean() + 1e-6)` (16 bin pada `(0, 2)`) agar independen terhadap terang/gelap foto = **16 fitur**
- **LBP Multi-Skala** (`method="uniform"`):
  - `R=1, P=8` → 10 bin = **10 fitur**
  - `R=2, P=16` → 18 bin = **18 fitur**
  - `R=3, P=24` → 26 bin = **26 fitur**
- **Kekuatan Tepi/Tekstur (Gradien Sobel)**: pada grayscale ternormalisasi `gray / (gray[m].mean() + 1e-6)`, histogram proporsi 8 bin pada `(0, 1.0)` = **8 fitur**
- **Rasio Piksel Kilap & Pucat**:
  - Rasio piksel mengkilap/lendir: `(v > 0.92) & (s < 0.25)` = **1 fitur**
  - Rasio piksel pucat/lemak/jamur: `(s < 0.18) & (v > 0.45) & (v <= 0.92)` = **1 fitur**

---

## 6. Tuning Hyperparameter & Pemilihan Fitur (Cross-Validation)

### 6.1 Arsitektur Pipeline SVM
Setiap kandidat model dibangun dalam `sklearn.pipeline.Pipeline`:
1. `StandardScaler()` — menstandarisasi seluruh fitur ke rata-rata 0 dan varians 1.
2. `SVC(kernel="rbf", C=C, gamma=gamma, class_weight="balanced", decision_function_shape="ovr", random_state=42)` — menggunakan `class_weight="balanced"` untuk mengimbangi jumlah sampel antar kelas yang tidak persis sama.

### 6.2 Skema Validasi Anti-Kebocoran Data
- Menggunakan **3-Fold `StratifiedGroupKFold`** dengan pengelompokan berdasarkan indeks gambar asal (`gtr`).
- **Tujuannya**: memastikan gambar asli dan seluruh salinan augmentasinya selalu berada di fold yang sama (tidak pernah terpisah antara fold train dan fold validasi).
- Pada setiap fold validasi, akurasi dihitung secara terpisah untuk:
  - `acc_asli`: akurasi pada gambar validasi asli
  - `acc_aug`: akurasi pada gambar validasi hasil augmentasi
- **Skor seleksi (`skor`)** = rata-rata `acc_asli` dan `acc_aug`. Pendekatan ini mencegah terpilihnya model yang hanya bagus di data bersih tetapi rapuh terhadap variasi cahaya dan posisi.

### 6.3 Hasil Tuning Terbaik

| Set Fitur | `C` Terbaik | `gamma_x` Terbaik | CV Gambar Asli | CV Gambar Augmentasi | Skor CV Akhir |
| :--- | :---: | :---: | :---: | :---: | :---: |
| `Dasar` | `100` | `0.3` | 94.33% | 76.14% | **85.23%** |
| `Lanjutan` | `100` | `1.0` | 97.41% | 83.28% | **90.34%** |

Berdasarkan skor CV tertinggi (**90.34%** vs **85.23%**), set fitur **`Lanjutan`** terpilih sebagai fitur utama tanpa melihat data test terlebih dahulu.

---

## 7. Training Model Akhir & Evaluasi

### 7.1 Training Model Akhir
Kedua model (`Dasar` dan `Lanjutan`) dilatih ulang pada **seluruh 5.445 sampel data train** (`Xtr`) dengan mengaktifkan estimasi probabilitas (`probability=True`) menggunakan parameter terbaik hasil CV masing-masing (`gamma = gamma_x / jumlah_fitur`).

### 7.2 Evaluasi pada Data Test Asli (451 gambar)

| Model | Akurasi Test | Precision (Macro) | Recall (Macro) | F1-Score (Macro) |
| :--- | :---: | :---: | :---: | :---: |
| SVM `Dasar` | 94.90% | 0.9521 | 0.9548 | 0.9525 |
| **SVM `Lanjutan` (Terpilih)** | **97.78%** | **0.9792** | **0.9785** | **0.9788** |

Rincian metrik per kelas untuk **SVM `Lanjutan`**:
- **`FRESH`** (178 sampel): Precision `0.9774` | Recall `0.9719` | F1 `0.9746`
- **`HALF-FRESH`** (159 sampel): Precision `0.9689` | Recall `0.9811` | F1 `0.9750`
- **`SPOILED`** (114 sampel): Precision `0.9912` | Recall `0.9825` | F1 `0.9868`

### 7.3 Uji Ketahanan Terhadap Perubahan Cahaya (Data Test)

| Kondisi Cahaya | SVM `Dasar` (%) | SVM `Lanjutan` (%) |
| :--- | :---: | :---: |
| `asli` | 94.90 | **97.78** |
| `terang` (×1.35) | 77.83 | **94.01** |
| `gelap` (×0.65) | 78.49 | **90.47** |
| `hangat` (lebih merah/kuning) | **73.17** | 60.98 |
| `dingin` (lebih biru) | 67.85 | **79.16** |
| **Rata-rata** | **78.45** | **84.48** |

### 7.4 Uji Foto Lapangan (`test_photos`)
Notebook menyediakan pipeline inferensi untuk foto eksternal (di luar dataset):
1. Perbaiki orientasi EXIF (`ImageOps.exif_transpose`) dan perkecil sisi terpanjang maksimal `416 px` (`load_photo_u8`).
2. Resize ke `224×224`, normalisasi `0–1`, tanpa augmentasi.
3. Jalankan `segment_meat()` untuk mendapatkan mask daging.
4. Ekstrak fitur kedua set dan tampilkan probabilitas prediksi kelas dari kedua model.

---

## 8. Penyimpanan Model & Konfigurasi

Di akhir notebook, seluruh artefak yang dibutuhkan untuk *deployment* atau inferensi ulang disimpan ke disk:
- **`svm_meat_fitur_lanjutan.pkl`** — Pipeline terlatih (`StandardScaler` + `SVC` RBF) untuk set fitur `Lanjutan` (model terpilih).
- **`svm_meat_fitur_dasar.pkl`** — Pipeline terlatih untuk set fitur `Dasar`.
- **`svm_config_v3.json`** — File konfigurasi JSON yang menyimpan parameter preprocessing (`img_size`, `normalize`), parameter augmentasi, parameter segmentasi, tata letak fitur (`B_LAYOUT`, `dims`), parameter SVM terbaik beserta skor CV-nya, `seed`, dan `class_order`.
