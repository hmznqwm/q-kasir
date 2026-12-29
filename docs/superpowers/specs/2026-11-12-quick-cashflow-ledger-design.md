# Desain Sistem: Quick Cashflow Ledger

**Tanggal:** 2026-11-12  
**Workspace:** `c:\Users\hmznq\Downloads\kasirSimple`  
**Referensi Desain:** Proyek Google Stitch `Quick Cashflow Ledger UI` (ID `13811728904114671944`, 12 screen × 2 Design System: Light & Dark)

---

## 1. Tujuan & Ringkasan Arsitektur

Membangun aplikasi POS/buku kas mikro-merchant **Quick Cashflow Ledger** berbasis **Flutter** (frontend MVVM + Repository/Service) yang terhubung melalui **REST API** ke backend **Python (FastAPI)** dengan database **SQLite** sebagai *single source of truth*.

Keputusan inti yang telah disepakati bersama pengguna:
1. **Arsitektur Client–Server REST API**: Seluruh pencatatan pemasukan/pengeluaran, penarikan kas keluar (*cash out*), upload foto bukti transfer QRIS, perhitungan saldo & tren omzet 7 hari, serta rantai integritas SHA-256 diproses oleh backend Python + SQLite.
2. **Dukungan Platform Windows & Android**: Antarmuka Flutter responsif mengikuti proporsi mobile Stitch (di desktop/Windows dibatasi `ConstrainedBox(maxWidth: 520)` agar proporsional seperti layout kasir mobile, dan mengisi penuh layar di Android) dengan konfigurasi URL server otomatis per platform (`http://127.0.0.1:8000` untuk Windows/Desktop, `http://10.0.2.2:8000` untuk Android Emulator, serta `--dart-define=API_BASE_URL=...` atau dialog ubah URL runtime).
3. **Penyeragaman Fitur Light & Dark + Simple Theme Switcher**: Fitur yang sebelumnya hanya muncul di salah satu mockup Stitch (`Shift` metadata bar, `PRESETS INPUT CEPAT`, tombol `STRUK` di konfirmasi tarik uang, dan status `INTEGRITAS HASH SHA-256` di riwayat) diseragamkan tampil pada **tema Light maupun Dark**, dilengkapi tombol toggle sederhana Light/Dark di kanan atas `AppBar`.
4. **Anti-Overflow Layout (`Stacked Below`)**: Setiap pasangan komponen berisi saldo, target, delta badge, atau rincian nominal yang pada mockup asli bersejajaran menyamping (*side-by-side*) dan berisiko overflow saat nominal panjang diubah agar **bersejajar vertikal ke bawah** (*stacked below*), tanpa clipping atau wrapping teks yang cacat.

---

## 2. Sistem Desain & Token Tema (Light & Dark)

Tema didefinisikan terpusat lewat `ThemeExtension<LedgerPalette>` dan `ThemeData` pada Flutter agar seluruh warna, tipografi tabular angka, radius tajam/industrial, dan ketebalan border identik dengan dua Design System Stitch:

| Token | Light Theme (*Utilitarian Micro-Merchant*) | Dark Theme (*Quick Cashflow Ledger*) |
| :--- | :--- | :--- |
| Canvas / Background | `#F8F9FA` | `#131313` |
| Surface Card (Low / Default) | `#FFFFFF` / `#F3F4F5` | `#1C1B1B` / `#201F1F` |
| Surface High / Chip | `#E7E8E9` | `#2A2A2A` / `#353534` |
| Accent / Primary Action | `#000000` / `#141B2B` (text `#FFFFFF`) | `#FFFFFF` (text `#121212`) |
| On-Surface Primary / Muted | `#111827` / `#4B5563` | `#E5E2E1` / `#C4C7C8` |
| Outline / Border | `#E5E7EB` / `#C6C6CD` (1px crisp) | `#2C2C2C` / `#444748` (1px flat) |
| Semantic Inflow (Pemasukan) | `#007230` (badge bg `#DCFCE7` / `#7CF994`) | `#4AE176` (container `#00B954`, text `#004119`) |
| Semantic Outflow (Kas Keluar) | `#DC2626` / `#BA1A1A` (bg `#FFDAD6`) | `#FFB4AB` / `#EF4444` (container `#93000A`) |
| Typography Headings / Body | `Space Grotesk` / `Hanken Grotesk` | `Inter` |
| Typography Angka & Kode | `JetBrains Mono` (`tabularFigures`) | `JetBrains Mono` (`tabularFigures`) |
| Border Radius | `4px` (`2px`–`8px`, FAB `12px`) | `4px` (`2px`–`8px`, flat planar) |

- **Theme Toggle**: `IconButton` sederhana di sebelah kanan `AppBar` (`Icons.dark_mode_outlined` saat mode Light, `Icons.light_mode_outlined` saat mode Dark). Pilihan tema disimpan di `shared_preferences` (`ThemeStorageService`) dan dikelola lewat `ThemeController` (`ChangeNotifier`).

---

## 3. Perbaikan Tata Letak Anti-Overflow (Standar "Bersejajar di Bawahnya")

Sesuai arahan pengguna untuk menghilangkan risiko `RenderFlex overflow` saat saldo mencapai ratusan juta/miliar (`Rp 125.450.000`, `Rp 999.999.999.999`) serta membenahi bug wrap/clip dari Stitch:

1. **Dashboard**:
   - **Hero Card (`SISA KAS FISIK (LACI)`)**: Nominal utama menggunakan `FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft)` untuk angka ekstrem; strip footer memisahkan `TARGET KAS KECIL: Rp ...` di baris atas dan badge selisih (`-Rp ...` / `+Rp ...`) **tepat di bawahnya** (ketuk target membuka dialog ubah nominal target kas kecil via `PATCH /api/v1/settings`).
   - **Ringkasan Saldo (`SALDO QRIS (BANK)` & `TOTAL OMZET AWAL`)**: Tidak memakai 2 kolom bersejajaran menyamping; kedua kartu **disusun vertikal ke bawah** (`SALDO QRIS (BANK)` di atas, `TOTAL OMZET AWAL` di bawah) dengan lebar penuh agar nominal besar selalu terbaca utuh.
   - **Velocity Bar**: Label jumlah transaksi hari ini (`N TRANSAKSI HARI INI`) di atas dan `RATA-RATA Rp ...` **di bawahnya**.
   - **Header Grafik 7 Hari**: Judul `TREN OMZET 7 HARI` di atas dan total omzet mingguan **di bawahnya**.
2. **Pencatatan**:
   - **Shift Status Bar**: Metadata `SHIFT` dan `TERMINAL ID` ditata dalam `Wrap` agar tidak terpotong di layar sempit.
   - **Header Ringkasan**: Judul `RINGKASAN INPUT HARI INI` di atas dan pill jumlah transaksi **di bawahnya**.
   - **Kartu `KAS TUNAI` & `QRIS STATIS`**: Disusun **vertikal ke bawah** (tidak berdampingan 2 kolom) dengan label, nominal besar, dan sub-hitungan tersusun vertikal per kartu.
   - **Presets Input Cepat**: Tapping kartu preset langsung men-submit `POST /api/v1/transactions` (*1-tap commit* dengan kunci anti-double-tap selama request berlangsung) lalu menampilkan `SnackBar` konfirmasi berisi tombol **`BATAL`** (mengirim `POST /api/v1/transactions/{id}/void` jika tertekan salah). Tiap kartu preset menempatkan nominal `+ Rp ...` di atas dan label paket di bawahnya; pada lebar sempit (`< 360px`) grid beralih ke 1 kolom penuh.
   - **Baris Transaksi (`CATATAN TERAKHIR SESI INI`)**: Identitas item (`METODE`, `Judul / Meja`, `waktu & status bukti`) di blok atas, lalu nominal (`+ Rp ...` atau `- Rp ...`) beserta badge `LUNAS`/`KELUAR` **bersejajar di bawahnya**.
3. **Input Transaksi (Modal Bottom Sheet)**:
   - Chip tambah cepat (`+10.000`, `+20.000`, `+50.000`, `+100.000`) menggunakan `Wrap(spacing: 8, runSpacing: 8)` sehingga angka nol terakhir tidak pernah turun baris atau terpotong.
   - Saat mode `[-] PENGELUARAN` dipilih, nominal tersedia maksimum (`MAKS SALDO LACI: Rp ...` atau `MAKS SALDO QRIS: Rp ...`) tampil di bawah judul `NOMINAL TRANSAKSI`.
   - Blok lampiran `FOTO BUKTI PEMBAYARAN`: Informasi nama file & ukuran (KB) berada di atas, tombol aksi `PILIH FOTO` / `UBAH` & `HAPUS` berada **di bawah** info file agar label tombol tidak pernah terpecah.
4. **Riwayat & Modal Bukti Bayar QRIS**:
   - Header `RIWAYAT TRANSAKSI` diikuti badge `<N> CATATAN TERSIMPAN` **di bawahnya**.
   - Filter tanggal (`HARI INI`, `7 HARI`, `PILIH TANGGAL` via `showDateRangePicker`) dan filter kategori (`SEMUA`, `CASH`, `QRIS`, `TARIK`) memakai `Wrap` agar tidak terpotong di layar 320px–390px.
   - Header grup tanggal (`REKAP HARI INI` / `REKAP HARIAN`) menampilkan tanggal di atas dan net rekap harian (`+RP ...` atau `-RP ...`) **di bawahnya**.
   - Setiap baris riwayat menempatkan badge (`IN • QRIS`, `IN • CASH`, `OUT • KAS`, `OUT • QRIS`, `[BUKTI]`), judul, dan jam/kode di atas lalu nominal (`+ Rp ...` / `- Rp ...`) **di bawahnya**.
   - Footer `INTEGRITAS HASH SHA-256` menempatkan label judul di atas dan status `VALID` / `TIDAK VALID` + potongan hash **di bawahnya**.
5. **Tarik Uang (Kas Keluar) & Sukses Tarik Uang**:
   - Header modal: judul `TARIK UANG (KAS KELUAR)` berdampingan hanya dengan tombol `✕ BATAL`, sedangkan keterangan sumber `SUMBER: KAS FISIK (LACI)` dan `MAKS Rp ...` **di bawahnya**.
   - Chip cepat (`20.000`, `50.000`, `100.000`, `SEMUA KAS`) dan pilihan keperluan (`BELI BAHAN / KULAKAN`, `SETOR BANK / OWNER`, `OPERASIONAL LAIN`) memakai `Wrap` / kolom full-width tanpa memotong kata.
   - **Impact Breakdown** (`Kas Laci Saat Ini`, `Nominal Ditarik`, `Sisa Estimasi Kas Laci`) & **Detail Sukses** (`ID TRANSAKSI`, `WAKTU CATAT`, `POS BIAYA`, `KETERANGAN / ITEM`, `ESTIMASI KAS FISIK SEKARANG`): setiap label diletakkan di atas dan nilainya **di bawahnya**.
   - Tombol aksi dialog sukses (`KEMBALI KE DASHBOARD`, `STRUK`, `RIWAYAT TRANSAKSI`): `STRUK` membuka modal pratinjau struk teks ringkas dengan tombol salin ke clipboard.

---

## 4. Arsitektur Backend (Python + FastAPI + SQLite)

Lokasi proyek: `c:\Users\hmznq\Downloads\kasirSimple\backend\`

### 4.1 Struktur Paket Backend
- `app/main.py`: Inisialisasi FastAPI, CORS middleware (`allow_origins=["*"]` untuk desktop/emulator lokal), lifespan setup SQLite + seed awal, dan mount router `/api/v1`.
- `app/config.py`: Pengaturan path SQLite (`KASIR_DB_PATH`, default `backend/storage/ledger.db`), direktori upload bukti (`KASIR_PROOFS_DIR`, default `backend/storage/proofs/`), batas ukuran upload (5 MB), zona waktu bisnis (`Asia/Jakarta` UTC+7), dan flag `KASIR_SEED_DEMO` (default `true` hanya saat inisialisasi pertama).
- `app/database.py`: Manajemen koneksi SQLite (`WAL` journal mode, `foreign_keys = ON`, `busy_timeout = 5000`), pembuatan skema idempoten.
- `app/models/schemas.py`: Kontrak Pydantic v2 untuk seluruh request & response.
- `app/repositories/ledger_repository.py`: Query SQL terparameterisasi murni + transaksi atomik `BEGIN IMMEDIATE`.
- `app/services/hash_service.py`: Perhitungan & verifikasi rantai SHA-256.
- `app/services/proof_storage.py`: Validasi ekstensi & magic bytes (`image/jpeg`, `image/png`, `image/webp`), penamaan UUID aman, pembuatan PNG bukti demo via Pillow saat seed awal, dan pembacaan aman tanpa path traversal.
- `app/services/ledger_service.py`: Logika bisnis akuntansi laci/QRIS, agregasi dashboard, tren 7 hari kalender, pencatatan transaksi, pembatalan koreksi (`void`), dan penarikan kas keluar atomik.
- `app/routers/`: `health.py`, `dashboard.py`, `pencatatan.py`, `transactions.py`, `withdrawals.py`, `proofs.py`, `settings.py`.

### 4.2 Skema SQLite (`INTEGER` untuk Presisi Rupiah)
Seluruh nominal uang disimpan sebagai `INTEGER` (satuan Rupiah bulat, tanpa floating point):
1. `ledger_meta (key TEXT PRIMARY KEY, value TEXT NOT NULL)` — menyimpan `initialized_seed = '1'` agar data demo tidak terulang setelah transaksi berjalan.
2. `ledger_settings`:
   - `id INTEGER PRIMARY KEY CHECK (id = 1)`
   - `merchant_name TEXT NOT NULL DEFAULT 'Quick Cashflow POS'`
   - `shift_label TEXT NOT NULL DEFAULT 'SHIFT PAGI • KASIR 01'`
   - `terminal_id TEXT NOT NULL DEFAULT '#ID-JKT-098'`
   - `target_kas_kecil_idr INTEGER NOT NULL DEFAULT 500000`
   - `updated_at TEXT NOT NULL`
3. `transactions`:
   - `id INTEGER PRIMARY KEY AUTOINCREMENT`
   - `tx_code TEXT NOT NULL UNIQUE` (format `TX-IN-YYYYMMDD-XXXX` atau `TX-OUT-YYYYMMDD-XXXX`)
   - `direction TEXT NOT NULL CHECK (direction IN ('IN', 'OUT'))`
   - `method TEXT NOT NULL CHECK (method IN ('CASH', 'QRIS'))`
   - `category TEXT NOT NULL` (`PENJUALAN`, `PRESET`, `PENGELUARAN_UMUM`, `BELI_BAHAN`, `SETOR_BANK`, `OPERASIONAL_LAIN`, `KOREKSI`)
   - `title TEXT NOT NULL`
   - `amount_idr INTEGER NOT NULL CHECK (amount_idr > 0)`
   - `note TEXT NOT NULL DEFAULT ''`
   - `related_tx_code TEXT` (nullable; terisi `tx_code` asal bila transaksi merupakan entri koreksi/`void`)
   - `proof_filename TEXT`
   - `proof_original_name TEXT`
   - `proof_size_bytes INTEGER`
   - `qris_ref TEXT`
   - `qris_nspn TEXT`
   - `status TEXT NOT NULL DEFAULT 'LUNAS'` (`LUNAS`, `KELUAR`, `DIBATALKAN`)
   - `occurred_at TEXT NOT NULL` (ISO-8601 `+07:00`, terindeks)
   - `prev_hash TEXT NOT NULL`
   - `record_hash TEXT NOT NULL` (SHA-256 hex digest atas `prev_hash|tx_code|direction|method|category|amount_idr|occurred_at`)
4. `quick_presets`:
   - `id INTEGER PRIMARY KEY AUTOINCREMENT`
   - `label TEXT NOT NULL`
   - `amount_idr INTEGER NOT NULL`
   - `default_method TEXT NOT NULL DEFAULT 'CASH'`
   - `sort_order INTEGER NOT NULL`

### 4.3 Aturan Akuntansi, Filter & Integritas
Definisi eksplisit seluruh metrik agar tidak ada ambiguitas:
- **Sisa Kas Fisik (Laci)** (`drawer_cash_idr`): `SUM(CASH IN) - SUM(CASH OUT)`.
- **Saldo QRIS (Bank)** (`qris_balance_idr`): `SUM(QRIS IN) - SUM(QRIS OUT)`.
- **Target Kas Kecil & Selisih**: `drawer_delta_idr = drawer_cash_idr - target_kas_kecil_idr`.
- **Total Omzet Awal / Mingguan** (`weekly_gross_revenue_idr`) & **`TREN OMZET 7 HARI`**:
  - Mengukur **omzet kotor (`direction == 'IN'`, dikurangi entri koreksi `KOREKSI` jika membatalkan `IN`)** dari seluruh kanal (`CASH` + `QRIS`) selama **rolling 7 hari kalender terakhir berakhir hari ini** (`H-6` .. `H-0`, zona `Asia/Jakarta` UTC+7).
  - Penarikan kas (`Tarik Uang` / `BELI_BAHAN` / `SETOR_BANK`) **tidak** mengurangi omzet kotor agar sesuai akuntansi retail.
  - Grafik 7 hari selalu mengembalikan tepat 7 titik (`H-6`..`H-0`) dengan label hari dinamis (`SEN`..`MIN`) dan `is_today = true` pada titik terakhir (`H-0`), sehingga `SUM(trend_7_days.total_in_idr) == weekly_gross_revenue_idr`.
- **Metrik Harian (`Dashboard` Velocity & `Pencatatan`)**:
  - `Dashboard` (`VelocityBarCard`): `today_tx_count` dan `today_average_idr` dihitung dari **transaksi pemasukan (`direction == 'IN'`)** hari ini (`today_gross_in_idr // today_tx_count`, bernilai `0` bila `0` transaksi).
  - `Pencatatan` (`RINGKASAN INPUT HARI INI`): `cash_in_total_idr` (`CASH` + `IN`), `qris_in_total_idr` (`QRIS` + `IN`), serta `today_tx_count = cash_in_count + qris_in_count`. Daftar `recent_transactions` menampilkan **seluruh** transaksi hari ini (`IN` dan `OUT`) berurutan dari yang terbaru.
- **Rekap Harian (`Riwayat`)**:
  - `net_total_idr` pada setiap grup hari = `SUM(IN) - SUM(OUT)` pada hari tersebut (positif berawalan `+`, negatif berawalan `-`).
  - Filter kategori pada `GET /api/v1/transactions?category=...`:
    - `ALL`: seluruh transaksi (`IN` dan `OUT`).
    - `CASH`: seluruh transaksi dengan `method == 'CASH'` (masuk maupun keluar kas).
    - `QRIS`: seluruh transaksi dengan `method == 'QRIS'` (masuk maupun keluar QRIS).
    - `TARIK`: seluruh transaksi kas keluar (`direction == 'OUT'`), mencakup penarikan laci (`BELI_BAHAN`, `SETOR_BANK`, `OPERASIONAL_LAIN`) maupun pengeluaran umum (`PENGELUARAN_UMUM` via CASH/QRIS).
- **Validasi Saldo Saat Pengeluaran & Void (`BEGIN IMMEDIATE`)**:
  - `OUT + CASH` dan `POST /api/v1/withdrawals`: ditolak HTTP `422` jika `amount_idr <= 0` atau `amount_idr > drawer_cash_idr`.
  - `OUT + QRIS`: ditolak HTTP `422` jika `amount_idr <= 0` atau `amount_idr > qris_balance_idr`.
  - `POST /api/v1/transactions/{id}/void`: membuat transaksi kompensasi (`KOREKSI`) arah berlawanan (`OUT` untuk membatalkan `IN`) hanya jika saldo kanal terkait mencukupi dan belum pernah dibatalkan sebelumnya; tidak pernah menghapus baris lama agar rantai hash tetap utuh.
- **Integritas Hash SHA-256**:
  - Setiap transaksi baru berantai dari `record_hash` transaksi sebelumnya (`GENESIS` untuk baris 1).
  - Jika verifikasi ulang menemukan ketidaksesuaian (`integrity_valid == false`): endpoint baca (`/health`, `/dashboard`, `/transactions`) melaporkan status `valid: false` sehingga UI menampilkan peringatan audit yang jelas, dan seluruh endpoint penulisan (`POST /transactions`, `POST /withdrawals`, `POST /void`) **mengunci penulisan** dengan HTTP `409 Conflict` agar tidak menulis di atas rantai yang rusak.
- **Seed Awal Realistis**: Saat database pertama kali kosong dan `KASIR_SEED_DEMO=true`, `seed.py` mengisi 4 `quick_presets` dan transaksi 7 hari relatif terhadap tanggal runtime `Asia/Jakarta` (`H-6`..`H-0`), lengkap dengan 1 file PNG bukti QRIS contoh yang di-generate via `Pillow`, sehingga saat dibuka perdana `drawer_cash_idr = 450000`, `qris_balance_idr = 320000`, `weekly_gross_revenue_idr = 1850000`, dan seluruh modal bukti QRIS serta grafik langsung berfungsi nyata.

### 4.4 Kontrak REST API (`/api/v1`)
1. `GET /api/v1/health` -> `{"status": "ok", "database": "connected", "integrity_valid": bool, "checked_count": int}`
2. `GET /api/v1/dashboard` -> `{merchant_name, shift_label, terminal_id, current_date_label, drawer_cash_idr, target_kas_kecil_idr, drawer_delta_idr, qris_balance_idr, weekly_gross_revenue_idr, today_tx_count, today_average_idr, today_gross_in_idr, trend_7_days: [{date, day_label, total_in_idr, is_today}], integrity: {valid, checked_count, latest_hash}}`
3. `GET /api/v1/pencatatan` -> `{shift_label, terminal_id, today_tx_count, cash_in_total_idr, cash_in_count, qris_in_total_idr, qris_in_count, drawer_cash_idr, qris_balance_idr, presets: [{id, label, amount_idr, default_method}], recent_transactions: [TransactionDTO]}`
4. `POST /api/v1/proofs` -> Multipart `file` -> `201 {filename, original_name, size_bytes, url}`
5. `GET /api/v1/proofs/{filename}` -> Image binary (`200`) / `404`
6. `POST /api/v1/transactions` -> Body `{direction, method, category, title, amount_idr, note?, proof_filename?, proof_original_name?, proof_size_bytes?, qris_ref?}` -> `201 TransactionDTO`
7. `POST /api/v1/transactions/{tx_id}/void` -> `201 TransactionDTO` (entri kompensasi `KOREKSI`)
8. `GET /api/v1/transactions?q=&range=today|7d|custom|all&date_from=&date_to=&category=ALL|CASH|QRIS|TARIK&limit=100&offset=0` -> `{total_count, groups: [{date, label, net_total_idr, items: [TransactionDTO]}], integrity: {valid, checked_count, latest_hash}}`
9. `POST /api/v1/withdrawals` -> Body `{amount_idr, category: "BELI_BAHAN"|"SETOR_BANK"|"OPERASIONAL_LAIN", note?}` -> `201 {transaction: TransactionDTO, previous_drawer_cash_idr, withdrawn_amount_idr, remaining_drawer_cash_idr}`
10. `PATCH /api/v1/settings` -> Body `{target_kas_kecil_idr?, shift_label?, terminal_id?}` -> `200 SettingsDTO`

---

## 5. Arsitektur Frontend Flutter (MVVM + Repository/Service)

Lokasi proyek: `c:\Users\hmznq\Downloads\kasirSimple\frontend\`

### 5.1 Struktur Lapisan Kode (`lib/`)
Mengikuti pola MVVM + Repository/Service resmi Flutter:
- `core/`: konfigurasi API (`AppConfig`), `LedgerPalette` + `AppTheme` (Light & Dark), utilitas format Rupiah (`Rp 450.000`, `+ Rp ...`, `- Rp ...`) & tanggal Indonesia, serta komponen bersama (`LedgerAppBar`, `LedgerBottomNav`, `StatusBadge`, `AdaptiveKvBlock`).
- `data/`:
  - `models/`: DTO dengan `fromJson`/`toJson`.
  - `services/`: `ApiClient` berbasis `package:http` (timeout terkelola, parser error terstruktur `ApiException`, multipart upload), `ThemeStorageService` (`shared_preferences`).
  - `repositories/`: Interface `LedgerRepository` + implementasi `HttpLedgerRepository` (memudahkan injection *fake repository* saat unit & widget test) dan `SettingsRepository`.
- `domain/models/`: Model domain bersih (`DashboardSummary`, `DailyRevenuePoint`, `CashflowTransaction`, `QuickPreset`, `WithdrawalReceipt`, `IntegrityStatus`, `TransactionPage`).
- `ui/`:
  - `core/`: `ThemeController`, `ShellScaffold` (mengatur tab `0..2`, sinkronisasi data otomatis setelah setiap mutasi transaksi/penarikan/pengaturan, dan dialog ubah URL server jika diperlukan di perangkat fisik).
  - `features/dashboard/`: `DashboardViewModel`, `DashboardScreen`, `HeroDrawerCashCard`, `MetricSummaryStack`, `VelocityBarCard`, `SevenDayTrendChart` (`CustomPainter` menyesuaikan gaya Light area-smooth vs Dark dashed-grid-square).
  - `features/pencatatan/`: `PencatatanViewModel`, `PencatatanScreen`, `ShiftStatusBar`, `TodayChannelSummaryCards`, `QuickPresetsGrid`, `SessionTransactionTile`, `InputTransaksiSheet`.
  - `features/riwayat/`: `RiwayatViewModel`, `RiwayatScreen`, `RiwayatFilterPanel`, `RiwayatDaySection`, `RiwayatTransactionTile`, `QrisProofModal`, `IntegrityHashFooter`.
  - `features/tarik_uang/`: `TarikUangViewModel`, `TarikUangSheet`, `SuksesTarikUangDialog` (beserta dialog pratinjau `STRUK` yang dapat disalin teksnya).

### 5.2 Dependensi Flutter
- `http` — komunikasi REST API & multipart upload.
- `google_fonts` — memuat `Inter`, `Space Grotesk`, `Hanken Grotesk`, dan `JetBrains Mono` dengan fallback font sistem aman saat offline (`GoogleFonts.config.allowRuntimeFetching = true`, dibungkus fallback `ThemeData` standar agar test & mode offline tetap mulus).
- `shared_preferences` — persistensi tema Light/Dark dan konfigurasi base URL API.
- `file_selector` — pemilih file resmi lintas Windows Desktop & Android untuk melampirkan foto bukti pembayaran QRIS.
- `flutter_test` (SDK) — unit test ViewModel/formatter & widget test anti-overflow.

---

## 6. Strategi Pengujian & Verifikasi End-to-End

1. **Backend Python (`unittest` / `pytest`)**:
   - Uji skema & seed awal pada SQLite terisolasi (`tmp_path`): memverifikasi saldo awal laci `450000`, QRIS `320000`, dan total tren 7 hari `1850000`.
   - Uji `POST /api/v1/transactions` (`IN CASH`, `IN QRIS` + upload bukti PNG valid, penolakan upload non-gambar, `OUT CASH` ditolak `422` bila melebihi saldo laci, `OUT QRIS` ditolak `422` bila melebihi saldo QRIS, serta pembatalan `void` kompensasi).
   - Uji `POST /api/v1/withdrawals` (kalkulasi sebelum/sesudah laci, penolakan saldo tidak cukup, kategori keperluan).
   - Uji `GET /api/v1/dashboard` (akurasi delta kas kecil, saldo QRIS, rolling 7-day trend).
   - Uji `GET /api/v1/transactions` (filter search `q`, rentang tanggal `today`/`7d`/`custom`, kategori `ALL`/`CASH`/`QRIS`/`TARIK`, serta deteksi tamper SHA-256 + penguncian write `409`).
2. **Frontend Flutter (`flutter test` & `dart analyze`)**:
   - **Unit Tests**: Format Rupiah & tanggal Indonesia; seluruh `ViewModel` memakai `FakeLedgerRepository` untuk state loading/success/error, quick-preset 1-tap + undo void, validasi input nominal/bukti QRIS, filter riwayat, dan alur penarikan kas.
   - **Widget & Anti-Overflow Tests**: Render ke-6 alur layar di **Light Mode dan Dark Mode** pada lebar sempit (`320px`), standar (`390px`), dan desktop (`1024px`) dengan saldo ekstrem (`Rp 999.999.999.999`) — memastikan nol `RenderFlex overflow` exception, verifikasi aksi toggle Light/Dark, interaksi modal `Input Transaksi`, `Bukti Bayar QRIS`, dan alur penuh `Tarik Uang` -> `Sukses Tarik Uang` + `STRUK`.
   - **Build & Runtime Check**: Menjalankan `dart analyze`, `flutter test`, build target Windows (`flutter build windows` / runtime check terhadap server FastAPI lokal yang berjalan) agar integrasi REST API <-> SQLite <-> Flutter terbukti bekerja nyata end-to-end.
