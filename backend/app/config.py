from dataclasses import dataclass
from datetime import datetime, timedelta, timezone
import os
from pathlib import Path
from zoneinfo import ZoneInfo

try:
    BUSINESS_TZ = ZoneInfo("Asia/Jakarta")
except Exception:  # pragma: no cover - fallback when tzdata is unavailable
    BUSINESS_TZ = timezone(timedelta(hours=7))


def now_wib() -> datetime:
    """Return the current timestamp in Asia/Jakarta (+07:00)."""
    return datetime.now(BUSINESS_TZ)


@dataclass(frozen=True)
class Settings:
    """Runtime configuration for the Quick Cashflow Ledger backend."""

    db_path: Path
    proofs_dir: Path
    max_proof_bytes: int = 5 * 1024 * 1024
    seed_demo: bool = True


def _parse_bool(value: str | None, default: bool) -> bool:
    if value is None:
        return default
    return value.strip().lower() in {"1", "true", "yes", "on"}


def get_settings(
    db_path_override: Path | None = None,
    proofs_dir_override: Path | None = None,
    seed_demo: bool | None = None,
) -> Settings:
    """Resolve configuration from environment variables and explicit overrides."""
    backend_root = Path(__file__).resolve().parent.parent
    storage_dir = backend_root / "storage"

    db_path = db_path_override or Path(
        os.environ.get("KASIR_DB_PATH", str(storage_dir / "ledger.db"))
    )
    proofs_dir = proofs_dir_override or Path(
        os.environ.get("KASIR_PROOFS_DIR", str(storage_dir / "proofs"))
    )
    resolved_seed = (
        seed_demo
        if seed_demo is not None
        else _parse_bool(os.environ.get("KASIR_SEED_DEMO"), default=True)
    )
    return Settings(
        db_path=db_path,
        proofs_dir=proofs_dir,
        seed_demo=resolved_seed,
    )
