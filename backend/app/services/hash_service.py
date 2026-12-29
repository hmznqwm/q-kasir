from dataclasses import dataclass
import hashlib
from typing import Any, Mapping, Sequence

GENESIS_HASH = "GENESIS"


@dataclass(frozen=True)
class IntegrityResult:
    """Verification outcome of the append-only SHA-256 transaction chain."""

    valid: bool
    checked_count: int
    latest_hash: str
    broken_tx_code: str | None = None


def compute_record_hash(
    prev_hash: str,
    tx_code: str,
    direction: str,
    method: str,
    category: str,
    amount_idr: int,
    occurred_at: str,
) -> str:
    """Compute SHA-256 hex digest chaining a ledger row to its predecessor."""
    payload = f"{prev_hash}|{tx_code}|{direction}|{method}|{category}|{amount_idr}|{occurred_at}"
    return hashlib.sha256(payload.encode("utf-8")).hexdigest()


def verify_chain(rows: Sequence[Mapping[str, Any]]) -> IntegrityResult:
    """Verify full sequential integrity from GENESIS through all persisted rows."""
    expected_prev = GENESIS_HASH
    checked = 0

    for row in rows:
        checked += 1
        tx_code = str(row["tx_code"])
        if str(row["prev_hash"]) != expected_prev:
            return IntegrityResult(
                valid=False,
                checked_count=checked,
                latest_hash=expected_prev,
                broken_tx_code=tx_code,
            )

        recomputed = compute_record_hash(
            prev_hash=expected_prev,
            tx_code=tx_code,
            direction=str(row["direction"]),
            method=str(row["method"]),
            category=str(row["category"]),
            amount_idr=int(row["amount_idr"]),
            occurred_at=str(row["occurred_at"]),
        )
        if str(row["record_hash"]) != recomputed:
            return IntegrityResult(
                valid=False,
                checked_count=checked,
                latest_hash=str(row["record_hash"]),
                broken_tx_code=tx_code,
            )

        expected_prev = recomputed

    return IntegrityResult(
        valid=True,
        checked_count=checked,
        latest_hash=expected_prev,
        broken_tx_code=None,
    )
