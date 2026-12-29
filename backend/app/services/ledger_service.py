from datetime import date, datetime, timedelta
from typing import Any, Callable

from app.config import now_wib
from app.models.schemas import (
    CreateTransactionRequest,
    CreateWithdrawalRequest,
    DashboardDTO,
    DayGroupDTO,
    HealthDTO,
    HistoryCategoryFilter,
    HistoryRange,
    IntegrityDTO,
    PencatatanDTO,
    QuickPresetDTO,
    SettingsDTO,
    TransactionDTO,
    TransactionListResponseDTO,
    TrendPointDTO,
    UpdateSettingsRequest,
    WithdrawalReceiptDTO,
)
from app.repositories.ledger_repository import (
    LedgerRepository,
    NewTransactionPayload,
)
from app.services.hash_service import verify_chain
from app.services.proof_storage import InvalidProofError, ProofStorage

WEEKDAY_FULL = [
    "SENIN",
    "SELASA",
    "RABU",
    "KAMIS",
    "JUMAT",
    "SABTU",
    "MINGGU",
]
WEEKDAY_SHORT = ["SEN", "SEL", "RAB", "KAM", "JUM", "SAB", "MIN"]
MONTH_FULL = [
    "",
    "JANUARI",
    "FEBRUARI",
    "MARET",
    "APRIL",
    "MEI",
    "JUNI",
    "JULI",
    "AGUSTUS",
    "SEPTEMBER",
    "OKTOBER",
    "NOVEMBER",
    "DESEMBER",
]
MONTH_SHORT = [
    "",
    "JAN",
    "FEB",
    "MAR",
    "APR",
    "MEI",
    "JUN",
    "JUL",
    "AGU",
    "SEP",
    "OKT",
    "NOV",
    "DES",
]

WITHDRAWAL_TITLES = {
    "BELI_BAHAN": "Beli Bahan / Kulakan",
    "SETOR_BANK": "Setor Bank / Owner",
    "OPERASIONAL_LAIN": "Operasional Lain",
}


def _format_full_header_date(day: date) -> str:
    return f"{WEEKDAY_FULL[day.weekday()]}, {day.day} {MONTH_FULL[day.month]} {day.year}"


def _format_day_group_label(day: date, today: date) -> str:
    date_part = f"{day.day:02d} {MONTH_SHORT[day.month]} {day.year}"
    if day == today:
        return f"{date_part} • REKAP HARI INI"
    if day == today - timedelta(days=1):
        return f"{date_part} • REKAP KEMARIN"
    return f"{date_part} • REKAP HARIAN"


def _row_local_date(row: dict[str, Any]) -> date:
    return datetime.fromisoformat(str(row["occurred_at"])).date()


def _format_dot_thousands(amount: int) -> str:
    return f"{amount:,}".replace(",", ".")


def _row_to_dto(row: dict[str, Any], voided_codes: set[str]) -> TransactionDTO:
    proof_filename = row.get("proof_filename")
    return TransactionDTO(
        id=int(row["id"]),
        tx_code=str(row["tx_code"]),
        direction=row["direction"],
        method=row["method"],
        category=row["category"],
        title=str(row["title"]),
        amount_idr=int(row["amount_idr"]),
        note=str(row["note"]),
        related_tx_code=row.get("related_tx_code"),
        is_voided=str(row["tx_code"]) in voided_codes,
        has_proof=bool(proof_filename),
        proof_filename=proof_filename,
        proof_original_name=row.get("proof_original_name"),
        proof_size_bytes=row.get("proof_size_bytes"),
        proof_url=f"/api/v1/proofs/{proof_filename}" if proof_filename else None,
        qris_ref=row.get("qris_ref"),
        qris_nspn=row.get("qris_nspn"),
        status=str(row["status"]),
        occurred_at=str(row["occurred_at"]),
    )


def _voided_code_set(rows: list[dict[str, Any]]) -> set[str]:
    return {
        str(r["related_tx_code"])
        for r in rows
        if str(r["category"]) == "KOREKSI" and r.get("related_tx_code")
    }


def _is_active_gross_sale(row: dict[str, Any], voided_codes: set[str]) -> bool:
    return (
        str(row["direction"]) == "IN"
        and str(row["category"]) != "KOREKSI"
        and str(row["tx_code"]) not in voided_codes
    )


class LedgerService:
    """Business logic orchestrating accounting rules, aggregations, and audit hashes."""

    def __init__(
        self,
        repository: LedgerRepository,
        proof_storage: ProofStorage,
        now_provider: Callable[[], datetime] | None = None,
    ) -> None:
        self.repo = repository
        self.proof_storage = proof_storage
        self._now = now_provider or now_wib

    def get_health(self) -> HealthDTO:
        rows = self.repo.fetch_all_transactions()
        integrity = verify_chain(rows)
        return HealthDTO(
            status="ok",
            database="connected",
            integrity_valid=integrity.valid,
            checked_count=integrity.checked_count,
        )

    def get_dashboard(self) -> DashboardDTO:
        now = self._now()
        today = now.date()
        start_7d = today - timedelta(days=6)

        settings = self.repo.fetch_settings()
        rows = self.repo.fetch_all_transactions()
        integrity = verify_chain(rows)
        voided_codes = _voided_code_set(rows)

        drawer_cash = 0
        qris_balance = 0
        today_gross_in = 0
        today_tx_count = 0
        daily_in_totals: dict[date, int] = {
            start_7d + timedelta(days=offset): 0 for offset in range(7)
        }

        for row in rows:
            amount = int(row["amount_idr"])
            signed = amount if row["direction"] == "IN" else -amount
            if row["method"] == "CASH":
                drawer_cash += signed
            else:
                qris_balance += signed

            if _is_active_gross_sale(row, voided_codes):
                row_day = _row_local_date(row)
                if row_day in daily_in_totals:
                    daily_in_totals[row_day] += amount
                if row_day == today:
                    today_gross_in += amount
                    today_tx_count += 1

        trend_points = [
            TrendPointDTO(
                date=day.isoformat(),
                day_label=WEEKDAY_SHORT[day.weekday()],
                total_in_idr=daily_in_totals[day],
                is_today=(day == today),
            )
            for day in sorted(daily_in_totals.keys())
        ]
        weekly_revenue = sum(p.total_in_idr for p in trend_points)
        target = int(settings["target_kas_kecil_idr"])
        today_avg = today_gross_in // today_tx_count if today_tx_count > 0 else 0

        return DashboardDTO(
            merchant_name=str(settings["merchant_name"]),
            shift_label=str(settings["shift_label"]),
            terminal_id=str(settings["terminal_id"]),
            current_date_label=_format_full_header_date(today),
            drawer_cash_idr=drawer_cash,
            target_kas_kecil_idr=target,
            drawer_delta_idr=drawer_cash - target,
            qris_balance_idr=qris_balance,
            weekly_gross_revenue_idr=weekly_revenue,
            today_tx_count=today_tx_count,
            today_average_idr=today_avg,
            today_gross_in_idr=today_gross_in,
            trend_7_days=trend_points,
            integrity=IntegrityDTO(
                valid=integrity.valid,
                checked_count=integrity.checked_count,
                latest_hash=integrity.latest_hash,
                broken_tx_code=integrity.broken_tx_code,
            ),
        )

    def get_pencatatan(self) -> PencatatanDTO:
        today = self._now().date()
        settings = self.repo.fetch_settings()
        presets = self.repo.fetch_quick_presets()
        rows = self.repo.fetch_all_transactions()
        voided_codes = _voided_code_set(rows)

        drawer_cash = 0
        qris_balance = 0
        cash_in_total = 0
        cash_in_count = 0
        qris_in_total = 0
        qris_in_count = 0
        today_rows: list[dict[str, Any]] = []

        for row in rows:
            amount = int(row["amount_idr"])
            signed = amount if row["direction"] == "IN" else -amount
            if row["method"] == "CASH":
                drawer_cash += signed
            else:
                qris_balance += signed

            if _row_local_date(row) == today:
                today_rows.append(row)
                if _is_active_gross_sale(row, voided_codes):
                    if row["method"] == "CASH":
                        cash_in_total += amount
                        cash_in_count += 1
                    else:
                        qris_in_total += amount
                        qris_in_count += 1

        today_rows_desc = list(reversed(today_rows))[:25]
        return PencatatanDTO(
            shift_label=str(settings["shift_label"]),
            terminal_id=str(settings["terminal_id"]),
            today_tx_count=cash_in_count + qris_in_count,
            cash_in_total_idr=cash_in_total,
            cash_in_count=cash_in_count,
            qris_in_total_idr=qris_in_total,
            qris_in_count=qris_in_count,
            drawer_cash_idr=drawer_cash,
            qris_balance_idr=qris_balance,
            presets=[
                QuickPresetDTO(
                    id=int(p["id"]),
                    label=str(p["label"]),
                    amount_idr=int(p["amount_idr"]),
                    default_method=p["default_method"],
                )
                for p in presets
            ],
            recent_transactions=[_row_to_dto(r, voided_codes) for r in today_rows_desc],
        )

    def record_transaction(self, req: CreateTransactionRequest) -> TransactionDTO:
        occurred_at = self._now().isoformat()
        proof_filename = req.proof_filename
        proof_original_name = req.proof_original_name
        proof_size_bytes = req.proof_size_bytes

        if proof_filename:
            try:
                resolved = self.proof_storage.resolve_safe_path(proof_filename)
                proof_size_bytes = proof_size_bytes or resolved.stat().st_size
            except Exception as exc:
                raise InvalidProofError("Referensi file bukti QRIS tidak valid.") from exc

        qris_ref = req.qris_ref
        qris_nspn = None
        if req.method == "QRIS":
            qris_nspn = "93600523001"
            if not qris_ref:
                qris_ref = f"QRIS-{self._now().strftime('%H%M%S')}"

        status = "LUNAS" if req.direction == "IN" else "KELUAR"
        payload = NewTransactionPayload(
            direction=req.direction,
            method=req.method,
            category=req.category,
            title=req.title.strip(),
            amount_idr=req.amount_idr,
            note=req.note.strip(),
            related_tx_code=None,
            proof_filename=proof_filename,
            proof_original_name=proof_original_name,
            proof_size_bytes=proof_size_bytes,
            qris_ref=qris_ref,
            qris_nspn=qris_nspn,
            status=status,
            occurred_at=occurred_at,
        )
        inserted, _, _ = self.repo.insert_transaction_atomic(payload)
        return _row_to_dto(inserted, set())

    def void_transaction(self, tx_id: int) -> TransactionDTO:
        inserted = self.repo.insert_void_atomic(tx_id, self._now().isoformat())
        return _row_to_dto(inserted, set())

    def record_withdrawal(self, req: CreateWithdrawalRequest) -> WithdrawalReceiptDTO:
        title = WITHDRAWAL_TITLES[req.category]
        payload = NewTransactionPayload(
            direction="OUT",
            method="CASH",
            category=req.category,
            title=title,
            amount_idr=req.amount_idr,
            note=req.note.strip(),
            related_tx_code=None,
            proof_filename=None,
            proof_original_name=None,
            proof_size_bytes=None,
            qris_ref=None,
            qris_nspn=None,
            status="KELUAR",
            occurred_at=self._now().isoformat(),
        )
        inserted, prev_cash, _ = self.repo.insert_transaction_atomic(payload)
        return WithdrawalReceiptDTO(
            transaction=_row_to_dto(inserted, set()),
            previous_drawer_cash_idr=prev_cash,
            withdrawn_amount_idr=req.amount_idr,
            remaining_drawer_cash_idr=prev_cash - req.amount_idr,
        )

    def list_transactions(
        self,
        *,
        q: str = "",
        range_filter: HistoryRange = "all",
        date_from: str | None = None,
        date_to: str | None = None,
        category: HistoryCategoryFilter = "ALL",
        limit: int = 100,
        offset: int = 0,
    ) -> TransactionListResponseDTO:
        today = self._now().date()
        rows = self.repo.fetch_all_transactions()
        integrity = verify_chain(rows)
        voided_codes = _voided_code_set(rows)

        start_date: date | None = None
        end_date: date | None = None
        if range_filter == "today":
            start_date = today
            end_date = today
        elif range_filter == "7d":
            start_date = today - timedelta(days=6)
            end_date = today
        elif range_filter == "custom":
            if date_from:
                start_date = date.fromisoformat(date_from)
                end_date = date.fromisoformat(date_to) if date_to else start_date

        query = q.strip().lower()
        filtered: list[dict[str, Any]] = []
        for row in reversed(rows):
            row_day = _row_local_date(row)
            if start_date and row_day < start_date:
                continue
            if end_date and row_day > end_date:
                continue

            if category == "CASH" and row["method"] != "CASH":
                continue
            if category == "QRIS" and row["method"] != "QRIS":
                continue
            if category == "TARIK" and row["direction"] != "OUT":
                continue

            if query:
                amount = int(row["amount_idr"])
                haystack = " ".join(
                    [
                        str(row["tx_code"]),
                        str(row["title"]),
                        str(row["note"]),
                        str(row.get("qris_ref") or ""),
                        str(amount),
                        _format_dot_thousands(amount),
                    ]
                ).lower()
                if query not in haystack:
                    continue

            filtered.append(row)

        total_count = len(filtered)
        paged = filtered[offset : offset + limit]

        grouped_map: dict[date, list[dict[str, Any]]] = {}
        for row in paged:
            day = _row_local_date(row)
            grouped_map.setdefault(day, []).append(row)

        groups: list[DayGroupDTO] = []
        for day in sorted(grouped_map.keys(), reverse=True):
            day_items = grouped_map[day]
            net_total = sum(
                int(r["amount_idr"]) if r["direction"] == "IN" else -int(r["amount_idr"])
                for r in day_items
            )
            groups.append(
                DayGroupDTO(
                    date=day.isoformat(),
                    label=_format_day_group_label(day, today),
                    net_total_idr=net_total,
                    items=[_row_to_dto(r, voided_codes) for r in day_items],
                )
            )

        return TransactionListResponseDTO(
            total_count=total_count,
            groups=groups,
            integrity=IntegrityDTO(
                valid=integrity.valid,
                checked_count=integrity.checked_count,
                latest_hash=integrity.latest_hash,
                broken_tx_code=integrity.broken_tx_code,
            ),
        )

    def update_settings(self, req: UpdateSettingsRequest) -> SettingsDTO:
        updated = self.repo.update_settings(
            merchant_name=req.merchant_name,
            shift_label=req.shift_label,
            terminal_id=req.terminal_id,
            target_kas_kecil_idr=req.target_kas_kecil_idr,
            updated_at=self._now().isoformat(),
        )
        return SettingsDTO(
            merchant_name=str(updated["merchant_name"]),
            shift_label=str(updated["shift_label"]),
            terminal_id=str(updated["terminal_id"]),
            target_kas_kecil_idr=int(updated["target_kas_kecil_idr"]),
            updated_at=str(updated["updated_at"]),
        )
