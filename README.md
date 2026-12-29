# Quick Cashflow Ledger

Aplikasi kasir & buku kas cepat (**Quick Cashflow Ledger POS**) dengan desain industrial bergaya Stitch dalam mode **Light & Dark**, didukung backend **Python + FastAPI + SQLite** dan frontend **Flutter** (Windows Desktop & Android).

## Fitur Utama

- **Dashboard**: Saldo kas fisik laci (`SISA KAS FISIK (LACI)`), target kas kecil editable (`PATCH /api/v1/settings`), kartu `SALDO QRIS (BANK)` & `TOTAL OMZET AWAL` bertumpuk vertikal (*Stacked Below* anti-overflow), *velocity bar* transaksi harian, dan grafik *Tren Omzet 7 Hari*.
- **Pencatatan**: Status shift & terminal POS, ringkasan kanal `KAS TUNAI` dan `QRIS STATIS`, **Presets Input Cepat** 1-tap dengan dukungan **`BATAL`** (*void* kompensasi `KOREKSI`), serta modal **Input Transaksi** (`[+] PEMASUKAN` / `[-] PENGELUARAN`) lengkap dengan chip nominal anti-potong (`Wrap`) dan unggah foto bukti QRIS.
- **Riwayat Kas**: Pencarian kode/judul/nominal, filter rentang waktu (`HARI INI`, `7 HARI`, `PILIH TANGGAL`, `SEMUA TANGGAL`), filter kategori (`SEMUA`, `CASH`, `QRIS`, `TARIK`), modal preview **`[BUKTI]`** QRIS, serta banner audit **Integritas Hash SHA-256** *append-only*.
- **Tarik Uang (Kas Keluar)**: Form penarikan kas fisik laci dengan validasi batas saldo, rincian dampak (*Impact Breakdown*) tersusun vertikal, dialog **Transaksi Kas Keluar Sukses**, dan modal **`STRUK`** siap salin.
- **Tema Light / Dark**: Tombol switcher sederhana di `AppBar` dengan persistensi lokal lewat `shared_preferences`.

## Struktur Proyek

```text
kasirSimple/
├── backend/                  # FastAPI + SQLite REST API + SHA-256 chain
│   ├── app/
│   │   ├── models/
│   │   ├── repositories/
│   │   ├── routers/
│   │   ├── services/
│   │   ├── config.py
│   │   ├── database.py
│   │   ├── factory.py
│   │   ├── main.py
│   │   └── seed.py
│   ├── tests/
│   ├── requirements.txt
│   └── run_server.py
└── frontend/                 # Flutter client (MVVM + Repository/Service)
    ├── lib/
    │   ├── core/
    │   ├── data/
    │   ├── domain/
    │   ├── ui/
    │   ├── app.dart
    │   └── main.dart
    └── test/
```

## Menjalankan Backend (Python + FastAPI + SQLite)

1. Pasang dependensi Python (jika belum tersedia):
   ```powershell
   python -m pip install -r backend/requirements.txt
   ```
2. Jalankan server API (default port `8000`):
   ```powershell
   python backend/run_server.py --host 0.0.0.0 --port 8000
   ```
   Variabel lingkungan opsional:
   - `KASIR_DB_PATH`: lokasi file SQLite (default: `backend/storage/ledger.db`)
   - `KASIR_PROOFS_DIR`: direktori penyimpanan foto bukti QRIS (default: `backend/storage/proofs`)
   - `KASIR_SEED_DEMO`: `true`/`false` untuk inisialisasi data demo pada database kosong (default: `true`)
3. Jalankan unit & integration test backend:
   ```powershell
   $env:PYTHONPATH = "backend"
   python -m unittest discover -s backend/tests -v
   ```

## Menjalankan & Menguji Frontend (Flutter)

1. Masuk ke direktori `frontend` dan ambil paket:
   ```powershell
   cd frontend
   flutter pub get
   ```
2. Verifikasi analisis statis dan seluruh test Flutter:
   ```powershell
   flutter analyze --fatal-infos
   flutter test
   ```
3. Jalankan aplikasi (pastikan backend Python sudah aktif):
   - **Windows Desktop** (default API `http://127.0.0.1:8000`):
     ```powershell
     flutter run -d windows
     ```
   - **Android Emulator** (default API `http://10.0.2.2:8000`):
     ```powershell
     flutter run -d android
     ```
   - Alamat server API juga dapat di-override saat build lewat `--dart-define=API_BASE_URL=http://<host>:<port>` atau diubah langsung lewat ikon server pada `AppBar`.
