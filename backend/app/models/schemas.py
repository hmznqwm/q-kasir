from typing import Literal

from pydantic import BaseModel, Field

Direction = Literal["IN", "OUT"]
PaymentMethod = Literal["CASH", "QRIS"]
TransactionCategory = Literal[
    "PENJUALAN",
    "PRESET",
    "PENGELUARAN_UMUM",
    "BELI_BAHAN",
    "SETOR_BANK",
    "OPERASIONAL_LAIN",
    "KOREKSI",
]
WithdrawalCategory = Literal["BELI_BAHAN", "SETOR_BANK", "OPERASIONAL_LAIN"]
HistoryRange = Literal["today", "7d", "custom", "all"]
HistoryCategoryFilter = Literal["ALL", "CASH", "QRIS", "TARIK"]


class IntegrityDTO(BaseModel):
    valid: bool
    checked_count: int
    latest_hash: str
    broken_tx_code: str | None = None


class HealthDTO(BaseModel):
    status: str
    database: str
    integrity_valid: bool
    checked_count: int


class TrendPointDTO(BaseModel):
    date: str
    day_label: str
    total_in_idr: int
    is_today: bool


class DashboardDTO(BaseModel):
    merchant_name: str
    shift_label: str
    terminal_id: str
    current_date_label: str
    drawer_cash_idr: int
    target_kas_kecil_idr: int
    drawer_delta_idr: int
    qris_balance_idr: int
    weekly_gross_revenue_idr: int
    today_tx_count: int
    today_average_idr: int
    today_gross_in_idr: int
    trend_7_days: list[TrendPointDTO]
    integrity: IntegrityDTO


class QuickPresetDTO(BaseModel):
    id: int
    label: str
    amount_idr: int
    default_method: PaymentMethod


class TransactionDTO(BaseModel):
    id: int
    tx_code: str
    direction: Direction
    method: PaymentMethod
    category: TransactionCategory
    title: str
    amount_idr: int
    note: str
    related_tx_code: str | None = None
    is_voided: bool = False
    has_proof: bool = False
    proof_filename: str | None = None
    proof_original_name: str | None = None
    proof_size_bytes: int | None = None
    proof_url: str | None = None
    qris_ref: str | None = None
    qris_nspn: str | None = None
    status: str
    occurred_at: str


class PencatatanDTO(BaseModel):
    shift_label: str
    terminal_id: str
    today_tx_count: int
    cash_in_total_idr: int
    cash_in_count: int
    qris_in_total_idr: int
    qris_in_count: int
    drawer_cash_idr: int
    qris_balance_idr: int
    presets: list[QuickPresetDTO]
    recent_transactions: list[TransactionDTO]


class ProofUploadDTO(BaseModel):
    filename: str
    original_name: str
    size_bytes: int
    url: str


class CreateTransactionRequest(BaseModel):
    direction: Direction
    method: PaymentMethod
    category: Literal["PENJUALAN", "PRESET", "PENGELUARAN_UMUM"] = "PENJUALAN"
    title: str = Field(..., min_length=1, max_length=120)
    amount_idr: int = Field(..., gt=0, le=100_000_000_000)
    note: str = Field(default="", max_length=300)
    proof_filename: str | None = None
    proof_original_name: str | None = None
    proof_size_bytes: int | None = Field(default=None, ge=0)
    qris_ref: str | None = Field(default=None, max_length=64)


class DayGroupDTO(BaseModel):
    date: str
    label: str
    net_total_idr: int
    items: list[TransactionDTO]


class TransactionListResponseDTO(BaseModel):
    total_count: int
    groups: list[DayGroupDTO]
    integrity: IntegrityDTO


class CreateWithdrawalRequest(BaseModel):
    amount_idr: int = Field(..., gt=0, le=100_000_000_000)
    category: WithdrawalCategory
    note: str = Field(default="", max_length=300)


class WithdrawalReceiptDTO(BaseModel):
    transaction: TransactionDTO
    previous_drawer_cash_idr: int
    withdrawn_amount_idr: int
    remaining_drawer_cash_idr: int


class SettingsDTO(BaseModel):
    merchant_name: str
    shift_label: str
    terminal_id: str
    target_kas_kecil_idr: int
    updated_at: str


class UpdateSettingsRequest(BaseModel):
    merchant_name: str | None = Field(default=None, min_length=1, max_length=80)
    shift_label: str | None = Field(default=None, min_length=1, max_length=80)
    terminal_id: str | None = Field(default=None, min_length=1, max_length=40)
    target_kas_kecil_idr: int | None = Field(default=None, ge=0, le=100_000_000_000)
