# Quick Cashflow Ledger Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans (inline execution authorized by user approval) to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the complete **Quick Cashflow Ledger** POS/cashflow app (`c:\Users\hmznq\Downloads\kasirSimple`) with a Python FastAPI + SQLite REST backend and a responsive Flutter MVVM frontend reproducing all 12 Stitch screens in Light & Dark themes with stacked anti-overflow layouts.

**Architecture:** Client–server REST architecture where Python FastAPI + SQLite (`INTEGER` IDR precision, WAL mode, atomic `BEGIN IMMEDIATE` writes, SHA-256 hash chaining) serves as the single source of truth. Flutter uses layered MVVM (`domain`, `data/services`, `data/models`, `data/repositories`, `ui/features/*`), injects repositories for testability, supports Light/Dark toggling in `LedgerAppBar`, and stacks balance/badge pairs vertically (`Stacked Below`) to guarantee zero overflows even at 12+ digit Rupiah figures.

**Tech Stack:** Python 3.14, FastAPI, Uvicorn, Pydantic v2, SQLite3, Pillow, unittest/httpx TestClient; Flutter 3.44.6 / Dart 3.12.2, `http`, `google_fonts`, `shared_preferences`, `file_selector`, `flutter_test`.

**Spec:** [2026-11-12-quick-cashflow-ledger-design.md](../../specs/2026-11-12-quick-cashflow-ledger-design.md)

## Global Constraints

- Store all IDR money values in SQLite and REST JSON as exact `INTEGER` Rupiah (no floats).
- Business calendar window uses `Asia/Jakarta` (UTC+7); 7-day trend always covers rolling `H-6..H-0` with dynamic Indonesian day labels (`SEN..MIN`) and `is_today = true` on `H-0`.
- Enforce atomic `BEGIN IMMEDIATE` balance validation on `OUT + CASH`, `Tarik Uang`, `OUT + QRIS`, and compensating `void` (`KOREKSI`), returning HTTP `422` when insufficient.
- Verify the SHA-256 chain (`prev_hash|tx_code|direction|method|category|amount_idr|occurred_at`); report tampering via `integrity.valid = false` and reject new writes with HTTP `409 Conflict`.
- Support Light (*Utilitarian Micro-Merchant*) & Dark (*Quick Cashflow Ledger*) parity (Shift bar, `PRESETS INPUT CEPAT`, `STRUK`, `INTEGRITAS HASH SHA-256`) plus a simple Light/Dark `IconButton` toggle in the `AppBar`.
- Apply **Stacked Below** anti-overflow layout on every side-by-side balance, delta chip, summary pair, breakdown row, or action button near file info; run widget overflow checks at `320px`, `390px`, and `1024px` with `Rp 999.999.999.999`.
- Support Windows Desktop (`http://127.0.0.1:8000`) and Android (`http://10.0.2.2:8000`, manifest internet/cleartext config, runtime URL edit fallback).
- Strictly follow `strict-casts`, `strict-inference`, `strict-raw-types` in `analysis_options.yaml`, TDD (`RED -> verify fail -> GREEN -> pass -> commit`), and no `RenderFlex overflow`.

## Review Focus

1. **Atomic Channel Overdraft Protection:** Concurrent or oversized `Tarik Uang`, `OUT + CASH`, `OUT + QRIS`, or `void` exceeds available channel cash/QRIS -> must reject atomically with HTTP `422` inside `BEGIN IMMEDIATE` without leaving partial rows or corrupting the SHA-256 chain.
2. **Database Tamper Detection & Write Lock:** Direct SQL edit modifying a persisted row's `amount_idr` or `title` -> read endpoints (`/health`, `/dashboard`, `/transactions`) must return `integrity.valid = false`, and all write endpoints (`/transactions`, `/withdrawals`, `/void`) must block with HTTP `409 Conflict`.
3. **Hostile / Corrupted Proof File Upload & Path Traversal:** Uploading oversized (> 5 MB) payload, `.svg`/`.exe` disguise with `.png` extension, or requesting `GET /api/v1/proofs/../../etc/passwd` -> upload rejects with HTTP `400`/`413`/`422`, read blocks traversal with `400`/`404`.
4. **Extreme 12-Digit Rupiah & Narrow Viewport Anti-Overflow:** Rendering all 6 flows at `320px` width in both Light and Dark themes with `Rp 999.999.999.999`, long transaction titles/notes, and long shift labels -> zero `FlutterError` / `RenderFlex overflow` exceptions.
5. **Offline Typography & Image Failure Resilience:** Running widget tests or offline runtime where Google Fonts network fetch is disabled or proof image URL fails -> `AppTypography` falls back cleanly to bundled/system font metrics with `tabularFigures`, and `QrisProofModal` renders an inline verified fallback card via `errorBuilder` without crashing.

---

### Task 1: Repository Init & Backend Foundation (Config, DB Schema, SHA-256 Chain, Proof Storage, Seed)

**Files:**
- Create: `.gitignore`
- Create: `backend/pyproject.toml`
- Create: `backend/requirements.txt`
- Create: `backend/app/__init__.py`
- Create: `backend/app/config.py`
- Create: `backend/app/database.py`
- Create: `backend/app/services/__init__.py`
- Create: `backend/app/services/hash_service.py`
- Create: `backend/app/services/proof_storage.py`
- Create: `backend/app/seed.py`
- Test: `backend/tests/__init__.py`
- Test: `backend/tests/test_foundation_and_hash.py`

**Interfaces:**
- Produces:
  - `Settings` dataclass & `get_settings(db_path_override: Path | None = None, proofs_dir_override: Path | None = None, seed_demo: bool | None = None) -> Settings` in `app/config.py`
  - `init_database(db_path: Path) -> None` and `get_connection(db_path: Path) -> sqlite3.Connection` in `app/database.py`
  - `GENESIS_HASH: str`, `compute_record_hash(prev_hash: str, tx_code: str, direction: str, method: str, category: str, amount_idr: int, occurred_at: str) -> str`, `verify_chain(rows: Sequence[Mapping[str, Any]]) -> IntegrityResult` in `app/services/hash_service.py`
  - `ProofStorage(proofs_dir: Path, max_bytes: int)` with `save_upload(original_name: str, data: bytes) -> StoredProof` and `resolve_safe_path(filename: str) -> Path` and `ensure_demo_proof_image(filename: str) -> StoredProof` in `app/services/proof_storage.py`
  - `seed_initial_data(db_path: Path, proof_storage: ProofStorage, now_provider: Callable[[], datetime] | None = None) -> bool` in `app/seed.py`

- [ ] **Step 1: Initialize Git repo, `.gitignore`, and Python package skeleton**

Create `.gitignore`, `backend/pyproject.toml`, `backend/requirements.txt`, and `backend/tests/test_foundation_and_hash.py` with failing tests covering: schema creation + WAL mode, SHA-256 chain computation + tamper detection, proof validation (PNG/JPEG/WEBP valid, fake PNG rejected, oversize rejected, traversal rejected), and idempotent demo seed hitting `drawer_cash_idr == 450000`, `qris_balance_idr == 320000`, `weekly_gross_revenue_idr == 1850000` with a real PNG proof artifact.

- [ ] **Step 2: Run backend foundation test to verify RED**

Run: `python -m unittest discover -s backend/tests -p "test_foundation*.py" -v`
Expected: FAIL (`ModuleNotFoundError: No module named 'app'`)

- [ ] **Step 3: Implement `config.py`, `database.py`, `hash_service.py`, `proof_storage.py`, and `seed.py`**

Implement clean parameterized SQLite initialization (`PRAGMA journal_mode=WAL;`, `PRAGMA foreign_keys=ON;`, `PRAGMA busy_timeout=5000;`), exact SHA-256 formula (`f"{prev_hash}|{tx_code}|{direction}|{method}|{category}|{amount_idr}|{occurred_at}"`), magic-byte verification for PNG (`\x89PNG`), JPEG (`\xff\xd8\xff`), WEBP (`RIFF....WEBP`), Pillow-generated sample QRIS transfer receipt image, and mathematically balanced seed transactions across `H-6..H-0` WIB.

- [ ] **Step 4: Run tests to verify GREEN**

Run: `PYTHONPATH=backend python -m unittest discover -s backend/tests -p "test_foundation*.py" -v`
Expected: PASS (all foundation, hash tamper, proof security, and seed accounting assertions green)

- [ ] **Step 5: Commit Task 1**

```bash
git init && git add .gitignore backend/pyproject.toml backend/requirements.txt backend/app backend/tests
git commit -m "feat(backend): add sqlite schema, sha256 integrity chain, proof storage, and seed"
```

---

### Task 2: Backend Ledger Repository, Business Service & FastAPI REST API (`/api/v1`)

**Files:**
- Create: `backend/app/models/__init__.py`
- Create: `backend/app/models/schemas.py`
- Create: `backend/app/repositories/__init__.py`
- Create: `backend/app/repositories/ledger_repository.py`
- Create: `backend/app/services/ledger_service.py`
- Create: `backend/app/routers/__init__.py`
- Create: `backend/app/routers/health.py`
- Create: `backend/app/routers/dashboard.py`
- Create: `backend/app/routers/pencatatan.py`
- Create: `backend/app/routers/transactions.py`
- Create: `backend/app/routers/withdrawals.py`
- Create: `backend/app/routers/proofs.py`
- Create: `backend/app/routers/settings.py`
- Create: `backend/app/main.py`
- Create: `backend/run_server.py`
- Test: `backend/tests/test_api_endpoints.py`

**Interfaces:**
- Consumes: `database.py`, `hash_service.py`, `proof_storage.py`, `seed.py`
- Produces:
  - `create_app(db_path: Path | None = None, proofs_dir: Path | None = None, seed_demo: bool = True, now_provider: Callable[[], datetime] | None = None) -> FastAPI`
  - Endpoints `/api/v1/{health,dashboard,pencatatan,transactions,transactions/{tx_id}/void,withdrawals,proofs,proofs/{filename},settings}` matching Section 4.4 of Spec.

- [ ] **Step 1: Write failing API integration tests in `backend/tests/test_api_endpoints.py`**

Using `fastapi.testclient.TestClient` against isolated `tempfile.TemporaryDirectory()`:
- `test_health_and_dashboard_seeded_values` (asserts `drawer_cash_idr == 450000`, `qris_balance_idr == 320000`, `drawer_delta_idr == -50000`, `weekly_gross_revenue_idr == 1850000`, 7 trend points, sum matches weekly revenue, last point `is_today=True`).
- `test_pencatatan_summary_and_presets` (asserts 4 presets and `today_tx_count == cash_in_count + qris_in_count`).
- `test_record_inflow_and_proof_upload` (multipart PNG upload via `/api/v1/proofs`, GET `/api/v1/proofs/{filename}`, POST `/api/v1/transactions` QRIS with proof, verifies balance increments & 7d trend updates).
- `test_outflow_and_withdrawal_validation` (`OUT + CASH` > drawer cash -> `422`; `OUT + QRIS` > QRIS balance -> `422`; `POST /api/v1/withdrawals` valid `BELI_BAHAN` -> `201` with `previous/withdrawn/remaining` math; withdrawal > remaining -> `422`).
- `test_void_transaction_compensation_and_double_void_guard` (creates `IN CASH`, voids via `/void` -> creates `OUT KOREKSI` restoring balance; second void returns `422`; void when cash already withdrawn returns `422`).
- `test_transactions_filters_and_search` (`range=today|7d|custom|all`, `category=ALL|CASH|QRIS|TARIK`, verifies `OUT+QRIS` matches both `QRIS` and `TARIK`, search `q` by title/tx_code/amount).
- `test_tamper_detection_locks_writes_with_409` (executes raw SQL `UPDATE transactions SET amount_idr = amount_idr + 1 WHERE id = 1`, verifies `/health` & `/transactions` return `integrity.valid == False`, and `POST /transactions`, `POST /withdrawals`, `POST /void` return `409`).
- `test_update_settings_recalculates_target_delta` (`PATCH /api/v1/settings` updates `target_kas_kecil_idr`, verifies `/dashboard` `drawer_delta_idr` changes immediately).

- [ ] **Step 2: Run API test suite to verify RED**

Run: `PYTHONPATH=backend python -m unittest backend/tests/test_api_endpoints.py -v`
Expected: FAIL (`ModuleNotFoundError: No module named 'app.main'`)

- [ ] **Step 3: Implement Pydantic schemas, repository (`BEGIN IMMEDIATE`), `LedgerService`, routers, `main.py`, and `run_server.py`**

Implement strict error mapping (`IntegrityLockError -> 409`, `InsufficientBalanceError / DomainValidationError -> 422`, `InvalidProofError -> 400/413`, `NotFoundError -> 404`) and exact `Asia/Jakarta` UTC+7 day boundary grouping.

- [ ] **Step 4: Run full backend test suite to verify GREEN**

Run: `PYTHONPATH=backend python -m unittest discover -s backend/tests -v`
Expected: PASS (all tests green with zero warnings)

- [ ] **Step 5: Commit Task 2**

```bash
git add backend/app backend/run_server.py backend/tests
git commit -m "feat(backend): implement REST API endpoints, atomic ledger rules, and integrity lock"
```

---

### Task 3: Flutter Scaffold, Design Tokens (Light/Dark), Formatters & Shared Anti-Overflow Widgets

**Files:**
- Create: `frontend/` (via `flutter create --platforms=windows,android,web --org com.kasirsimple frontend`)
- Modify: `frontend/pubspec.yaml`
- Modify: `frontend/analysis_options.yaml`
- Modify: `frontend/android/app/src/main/AndroidManifest.xml`
- Create: `frontend/lib/core/config/app_config.dart`
- Create: `frontend/lib/core/theme/app_colors.dart`
- Create: `frontend/lib/core/theme/app_typography.dart`
- Create: `frontend/lib/core/theme/app_theme.dart`
- Create: `frontend/lib/core/utils/currency_formatter.dart`
- Create: `frontend/lib/core/utils/date_formatter.dart`
- Create: `frontend/lib/data/services/theme_storage_service.dart`
- Create: `frontend/lib/ui/core/theme_controller.dart`
- Create: `frontend/lib/core/widgets/ledger_app_bar.dart`
- Create: `frontend/lib/core/widgets/ledger_bottom_nav.dart`
- Create: `frontend/lib/core/widgets/status_badge.dart`
- Create: `frontend/lib/core/widgets/adaptive_kv_block.dart`
- Test: `frontend/test/unit/formatters_and_theme_test.dart`
- Test: `frontend/test/widget/theme_toggle_and_shell_test.dart`

**Interfaces:**
- Produces:
  - `LedgerPalette` (`ThemeExtension<LedgerPalette>`) with exact Light & Dark Stitch tokens
  - `AppTheme.light()` & `AppTheme.dark()` (with `google_fonts` + safe offline fallback)
  - `CurrencyFormatter.formatIdr(int amount)`, `formatSignedIdr(int amount)`, `formatCompactIdr(int amount)`, `parseDigits(String input)`
  - `DateFormatter.formatHeaderDate(DateTime dt)`, `formatTimeWib(String iso)`, `formatShortDay(DateTime dt)`
  - `ThemeController` (`load()`, `toggleTheme()`, `setThemeMode(ThemeMode)`, `isDark`)
  - `LedgerAppBar(title, onToggleTheme, isDark, extraActions)`
  - `LedgerBottomNav(currentIndex, onTap)`
  - `AdaptiveKvBlock(label, valueWidget, subtitle)` — vertical stacked layout replacing side-by-side overflow-prone pairs.

- [ ] **Step 1: Scaffold Flutter project and configure `pubspec.yaml`, `analysis_options.yaml`, and Android permissions**

Run `flutter create --platforms=windows,android,web --project-name quick_cashflow_ledger frontend`, remove default counter template test, add `http`, `google_fonts`, `shared_preferences`, `file_selector` to `pubspec.yaml`, enable `strict-casts/inference/raw-types` in `analysis_options.yaml`, configure `uses-permission INTERNET` and `usesCleartextTraffic="true"` in `AndroidManifest.xml`, and fetch packages (`flutter pub get`).

- [ ] **Step 2: Write failing tests for formatters, theme persistence, and `LedgerAppBar` toggle widget**

Create `frontend/test/unit/formatters_and_theme_test.dart` and `frontend/test/widget/theme_toggle_and_shell_test.dart`.

- [ ] **Step 3: Run Flutter tests to verify RED**

Run: `flutter test` in `frontend/`
Expected: FAIL (`Target of URI doesn't exist`)

- [ ] **Step 4: Implement core config, Stitch Dark/Light palette & theme, formatters, `ThemeController`, and shared stacked widgets**

Note: Configure `GoogleFonts.config.allowRuntimeFetching = false` during test harness / safe try-catch font family resolution so missing internet in tests or offline POS devices never fails `loadFont`.

- [ ] **Step 5: Run Flutter tests and `dart analyze` to verify GREEN**

Run: `flutter analyze && flutter test`
Expected: `No issues found!` and all unit/widget tests pass.

- [ ] **Step 6: Commit Task 3**

```bash
git add frontend
git commit -m "feat(flutter): scaffold app with Stitch Light/Dark tokens, formatters, and shared stacked widgets"
```

---

### Task 4: Flutter Domain Models, DTOs, ApiClient & Repositories

**Files:**
- Create: `frontend/lib/domain/models/transaction.dart`
- Create: `frontend/lib/domain/models/dashboard_summary.dart`
- Create: `frontend/lib/domain/models/pencatatan_summary.dart`
- Create: `frontend/lib/domain/models/withdrawal_receipt.dart`
- Create: `frontend/lib/data/models/dashboard_dto.dart`
- Create: `frontend/lib/data/models/transaction_dto.dart`
- Create: `frontend/lib/data/models/pencatatan_dto.dart`
- Create: `frontend/lib/data/models/withdrawal_dto.dart`
- Create: `frontend/lib/data/services/api_client.dart`
- Create: `frontend/lib/data/repositories/ledger_repository.dart`
- Create: `frontend/lib/data/repositories/settings_repository.dart`
- Test: `frontend/test/unit/ledger_repository_test.dart`

**Interfaces:**
- Produces:
  - `ApiClient(baseUrlResolver, httpClient)` with `getJson`, `postJson`, `patchJson`, `uploadMultipartFile`, and typed `ApiException(statusCode, message)`
  - `abstract interface class LedgerRepository` + `HttpLedgerRepository` (`fetchDashboard`, `fetchPencatatan`, `createTransaction`, `voidTransaction`, `uploadProof`, `fetchTransactions`, `createWithdrawal`)
  - `SettingsRepository` (`updateTargetKasKecil`, `resolveApiUrl`, `saveApiUrl`)

- [ ] **Step 1: Write failing repository tests using `package:http/testing.dart` `MockClient`**

Cover: JSON deserialization for dashboard, pencatatan, grouped transactions, multipart file upload (`uploadProof`), `ApiException` propagation on HTTP `422` & `409`, and settings update.

- [ ] **Step 2: Run repository tests to verify RED**

Run: `flutter test test/unit/ledger_repository_test.dart`
Expected: FAIL

- [ ] **Step 3: Implement domain models, DTOs, `ApiClient`, `HttpLedgerRepository`, and `SettingsRepository`**

- [ ] **Step 4: Run `flutter analyze && flutter test` to verify GREEN**

Expected: PASS and clean analyzer.

- [ ] **Step 5: Commit Task 4**

```bash
git add frontend/lib frontend/test
git commit -m "feat(flutter): add domain models, DTOs, ApiClient, and LedgerRepository"
```

---

### Task 5: Dashboard Feature & 7-Day Revenue Trend Chart (Stacked Anti-Overflow)

**Files:**
- Create: `frontend/lib/ui/features/dashboard/view_models/dashboard_view_model.dart`
- Create: `frontend/lib/ui/features/dashboard/widgets/hero_drawer_cash_card.dart`
- Create: `frontend/lib/ui/features/dashboard/widgets/metric_summary_stack.dart`
- Create: `frontend/lib/ui/features/dashboard/widgets/velocity_bar_card.dart`
- Create: `frontend/lib/ui/features/dashboard/widgets/seven_day_trend_chart.dart`
- Create: `frontend/lib/ui/features/dashboard/views/dashboard_screen.dart`
- Test: `frontend/test/unit/dashboard_view_model_test.dart`
- Test: `frontend/test/widget/dashboard_overflow_test.dart`

**Interfaces:**
- Consumes: `LedgerRepository`, `SettingsRepository`, `DashboardSummary`, `AdaptiveKvBlock`, `LedgerPalette`
- Produces: `DashboardViewModel`, `DashboardScreen(viewModel, onTapTarikUang, onEditTarget)`

- [ ] **Step 1: Write failing ViewModel unit tests & multi-viewport overflow widget tests**

Test ViewModel load/error/update target flow AND pump `DashboardScreen` at `320x640`, `390x844`, and `1024x768` in BOTH Light and Dark themes with `Rp 999.999.999.999` drawer/QRIS/omzet balances asserting zero `FlutterError` / overflow exceptions and verifying stacked layout (`SALDO QRIS` above `TOTAL OMZET AWAL`, delta badge below `TARGET KAS KECIL`, average below `N TRANSAKSI HARI INI`).

- [ ] **Step 2: Run Dashboard tests to verify RED**

Run: `flutter test test/unit/dashboard_view_model_test.dart test/widget/dashboard_overflow_test.dart`
Expected: FAIL

- [ ] **Step 3: Implement `DashboardViewModel`, custom 7-day trend `CustomPainter` (Light smooth area/dots + Dark dashed grid/squares), stacked metric cards, and `DashboardScreen`**

- [ ] **Step 4: Run `flutter analyze && flutter test` to verify GREEN**

Expected: PASS.

- [ ] **Step 5: Commit Task 5**

```bash
git add frontend/lib/ui/features/dashboard frontend/test
git commit -m "feat(flutter): implement Dashboard screen, 7-day chart, and stacked anti-overflow layout"
```

---

### Task 6: Pencatatan Feature & Input Transaksi Modal Sheet (Fixed Chips & QRIS Proof)

**Files:**
- Create: `frontend/lib/ui/features/pencatatan/view_models/pencatatan_view_model.dart`
- Create: `frontend/lib/ui/features/pencatatan/widgets/shift_status_bar.dart`
- Create: `frontend/lib/ui/features/pencatatan/widgets/today_channel_summary_cards.dart`
- Create: `frontend/lib/ui/features/pencatatan/widgets/quick_presets_grid.dart`
- Create: `frontend/lib/ui/features/pencatatan/widgets/session_transaction_tile.dart`
- Create: `frontend/lib/ui/features/pencatatan/widgets/input_transaksi_sheet.dart`
- Create: `frontend/lib/ui/features/pencatatan/views/pencatatan_screen.dart`
- Test: `frontend/test/unit/pencatatan_view_model_test.dart`
- Test: `frontend/test/widget/pencatatan_and_input_modal_test.dart`

**Interfaces:**
- Consumes: `LedgerRepository`, `PencatatanSummary`, `ProofFilePicker` abstraction (injectable wrapper over `file_selector` for widget testing)
- Produces: `PencatatanViewModel`, `PencatatanScreen`, `InputTransaksiSheet`

- [ ] **Step 1: Write failing unit & widget tests for Pencatatan, 1-tap preset + BATAL void, and Input Transaksi modal**

Verify:
- `PencatatanViewModel.commitPreset()` submits immediately with duplicate-tap lock and exposes `voidLastTransaction()`.
- `TodayChannelSummaryCards` stacks `KAS TUNAI` vertically above `QRIS STATIS`.
- `SessionTransactionTile` puts title/method/time above nominal + `LUNAS`/`KELUAR` badge.
- `InputTransaksiSheet` uses `Wrap` for `+10.000`–`+100.000` chips (no wrapped trailing `0` or clipping), shows available max balance in `[-] PENGELUARAN` mode, validates missing QRIS proof image when checkbox is checked, stacks `PILIH FOTO`/`UBAH` below file metadata, and renders cleanly at `320px` in Light & Dark with 12-digit numbers.

- [ ] **Step 2: Run Pencatatan tests to verify RED**

Run: `flutter test test/unit/pencatatan_view_model_test.dart test/widget/pencatatan_and_input_modal_test.dart`
Expected: FAIL

- [ ] **Step 3: Implement `PencatatanViewModel`, Pencatatan widgets, `InputTransaksiSheet`, and `PencatatanScreen`**

- [ ] **Step 4: Run `flutter analyze && flutter test` to verify GREEN**

Expected: PASS.

- [ ] **Step 5: Commit Task 6**

```bash
git add frontend/lib/ui/features/pencatatan frontend/test
git commit -m "feat(flutter): implement Pencatatan screen, 1-tap presets with void, and InputTransaksi modal"
```

---

### Task 7: Riwayat Feature, Bukti Bayar QRIS Modal & Integritas Hash SHA-256

**Files:**
- Create: `frontend/lib/ui/features/riwayat/view_models/riwayat_view_model.dart`
- Create: `frontend/lib/ui/features/riwayat/widgets/riwayat_filter_panel.dart`
- Create: `frontend/lib/ui/features/riwayat/widgets/riwayat_day_section.dart`
- Create: `frontend/lib/ui/features/riwayat/widgets/riwayat_transaction_tile.dart`
- Create: `frontend/lib/ui/features/riwayat/widgets/qris_proof_modal.dart`
- Create: `frontend/lib/ui/features/riwayat/widgets/integrity_hash_footer.dart`
- Create: `frontend/lib/ui/features/riwayat/views/riwayat_screen.dart`
- Test: `frontend/test/unit/riwayat_view_model_test.dart`
- Test: `frontend/test/widget/riwayat_filter_and_proof_modal_test.dart`

**Interfaces:**
- Consumes: `LedgerRepository`, `TransactionPage`, `ApiClient` (base URL resolution for proof images)
- Produces: `RiwayatViewModel`, `RiwayatScreen`, `QrisProofModal`

- [ ] **Step 1: Write failing tests for Riwayat filters, stacked day/row items, QRIS proof modal, and tamper banner**

Verify: search filter (`q`), `Wrap` date chips (`HARI INI`, `7 HARI`, `PILIH TANGGAL`), 4 category tabs (`SEMUA`, `CASH`, `QRIS`, `TARIK`), opening `[BUKTI]` opens `QrisProofModal` displaying `REF` & `NSPN` + safe image fallback without uncaught network errors, `IntegrityHashFooter` shows both valid & tampered alert states, and zero overflows at `320px`/`390px` Light & Dark with extreme numbers.

- [ ] **Step 2: Run Riwayat tests to verify RED**

Run: `flutter test test/unit/riwayat_view_model_test.dart test/widget/riwayat_filter_and_proof_modal_test.dart`
Expected: FAIL

- [ ] **Step 3: Implement `RiwayatViewModel`, filter panel, day section, tiles, `QrisProofModal`, `IntegrityHashFooter`, and `RiwayatScreen`**

- [ ] **Step 4: Run `flutter analyze && flutter test` to verify GREEN**

Expected: PASS.

- [ ] **Step 5: Commit Task 7**

```bash
git add frontend/lib/ui/features/riwayat frontend/test
git commit -m "feat(flutter): implement Riwayat screen, QRIS proof modal, and SHA-256 audit footer"
```

---

### Task 8: Tarik Uang (Kas Keluar) Flow, Sukses Dialog, Struk Modal & Shell Integration

**Files:**
- Create: `frontend/lib/ui/features/tarik_uang/view_models/tarik_uang_view_model.dart`
- Create: `frontend/lib/ui/features/tarik_uang/widgets/tarik_uang_sheet.dart`
- Create: `frontend/lib/ui/features/tarik_uang/widgets/sukses_tarik_uang_dialog.dart`
- Create: `frontend/lib/ui/core/shell_scaffold.dart`
- Create: `frontend/lib/app.dart`
- Modify: `frontend/lib/main.dart`
- Test: `frontend/test/unit/tarik_uang_view_model_test.dart`
- Test: `frontend/test/widget/tarik_uang_flow_test.dart`

**Interfaces:**
- Consumes: all feature ViewModels/Screens, `ThemeController`, `LedgerAppBar`, `LedgerBottomNav`, `SettingsRepository`
- Produces: `TarikUangViewModel`, `TarikUangSheet`, `SuksesTarikUangDialog` (with `STRUK` copyable dialog, `RIWAYAT`, `KEMBALI KE DASHBOARD`), `ShellScaffold`, `QuickCashflowApp`

- [ ] **Step 1: Write failing tests for Tarik Uang ViewModel, stacked Impact Breakdown, Sukses + Struk dialog, and Shell navigation**

Verify: backspace amount manipulation, `SEMUA KAS` chip, max balance validation, stacked Impact Breakdown labels above values, full modal submission -> `SuksesTarikUangDialog` -> `STRUK` preview dialog, `RIWAYAT` tab navigation, and `AppBar` Light/Dark theme switching + multi-tab synchronization in `ShellScaffold` at `320px`/`390px`/`1024px`.

- [ ] **Step 2: Run Tarik Uang & Shell tests to verify RED**

Run: `flutter test test/unit/tarik_uang_view_model_test.dart test/widget/tarik_uang_flow_test.dart`
Expected: FAIL

- [ ] **Step 3: Implement `TarikUangViewModel`, `TarikUangSheet`, `SuksesTarikUangDialog`, `ShellScaffold`, `app.dart`, and `main.dart`**

- [ ] **Step 4: Run full analyzer & complete Flutter test suite to verify GREEN**

Run: `flutter analyze --fatal-infos && flutter test`
Expected: `No issues found!` and 100% tests pass.

- [ ] **Step 5: Commit Task 8**

```bash
git add frontend/lib frontend/test
git commit -m "feat(flutter): implement Tarik Uang flow, Sukses/Struk dialogs, and full App shell"
```

---

### Task 9: Full End-to-End Verification (Python + SQLite + Windows Flutter Build & Live API Check)

**Files:**
- Create: `README.md` (concise run & test instructions for Python backend + Flutter frontend)

- [ ] **Step 1: Run complete Python backend tests cleanly**

Run: `PYTHONPATH=backend python -m unittest discover -s backend/tests -v`
Expected: All tests PASS.

- [ ] **Step 2: Run complete Flutter analyzer and test suite cleanly**

Run: `flutter analyze --fatal-infos && flutter test` in `frontend/`
Expected: `No issues found!` and all tests PASS.

- [ ] **Step 3: Build Flutter Windows executable & verify live Python backend <-> SQLite integration**

Run:
1. `flutter build windows --debug` (or `--release`) to confirm native Windows compilation passes exit 0.
2. Start `backend/run_server.py` briefly against a fresh temporary SQLite DB, query live HTTP endpoints (`/api/v1/health`, `/api/v1/dashboard`, `/api/v1/pencatatan`, `/api/v1/transactions`, `/api/v1/withdrawals`, `/api/v1/proofs/...`) AND optionally run a live Dart HTTP smoke check against the running FastAPI server via `HttpLedgerRepository` to verify real wire serialization end-to-end, then shut down the background server cleanly.

- [ ] **Step 4: Commit documentation & inspect `git status`**

```bash
git add README.md
git commit -m "docs: add run and test instructions for Quick Cashflow Ledger"
```
