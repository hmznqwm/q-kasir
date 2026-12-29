from datetime import datetime, timedelta
from pathlib import Path
from typing import Callable

from app.config import now_wib
from app.database import get_connection
from app.services.hash_service import GENESIS_HASH, compute_record_hash
from app.services.proof_storage import ProofStorage

DEFAULT_PRESETS: list[tuple[str, int, str, int]] = [
    ("Paket A (Kopi Susu)", 10_000, "CASH", 1),
    ("Paket B (Kopi + Toast)", 15_000, "CASH", 2),
    ("Paket Hemat Siang", 25_000, "CASH", 3),
    ("Custom / Multi Order", 50_000, "CASH", 4),
]


def _day_timestamp(now: datetime, days_ago: int, slot_index: int) -> str:
    target_day = now - timedelta(days=days_ago)
    if days_ago == 0:
        day_start = now.replace(hour=0, minute=0, second=0, microsecond=0)
        offset_minutes = max(1, (5 - slot_index) * 10)
        ts = now - timedelta(minutes=offset_minutes)
        if ts < day_start:
            ts = day_start + timedelta(minutes=slot_index + 1)
        return ts.isoformat()

    base = target_day.replace(hour=10, minute=0, second=0, microsecond=0)
    return (base + timedelta(minutes=slot_index * 45)).isoformat()


def seed_initial_data(
    db_path: Path,
    proof_storage: ProofStorage,
    now_provider: Callable[[], datetime] | None = None,
) -> bool:
    """Seed realistic 7-day ledger history and presets once on an empty database."""
    current_now = (now_provider or now_wib)()
    demo_proof = proof_storage.ensure_demo_proof_image("demo_qris_nobu.png")

    with get_connection(db_path) as conn:
        conn.execute("BEGIN IMMEDIATE")
        try:
            already = conn.execute(
                "SELECT value FROM ledger_meta WHERE key = 'initialized_seed'"
            ).fetchone()
            if already is not None:
                conn.execute("ROLLBACK")
                return False

            tx_count = conn.execute("SELECT COUNT(*) FROM transactions").fetchone()[0]
            if tx_count > 0:
                conn.execute(
                    "INSERT OR REPLACE INTO ledger_meta (key, value) VALUES ('initialized_seed', '1')"
                )
                conn.execute("COMMIT")
                return False

            existing_presets = conn.execute("SELECT COUNT(*) FROM quick_presets").fetchone()[0]
            if existing_presets == 0:
                conn.executemany(
                    """
                    INSERT INTO quick_presets (label, amount_idr, default_method, sort_order)
                    VALUES (?, ?, ?, ?)
                    """,
                    DEFAULT_PRESETS,
                )

            # Balanced 7-day transactions:
            # - Total IN across H-6..H-0 = 1.850.000 IDR
            # - Total QRIS IN = 320.000 IDR, QRIS OUT = 0 -> Saldo QRIS = 320.000 IDR
            # - Total CASH IN = 1.530.000 IDR, CASH OUT = 1.080.000 IDR -> Laci = 450.000 IDR
            seeded_rows = [
                (6, 0, "IN", "CASH", "PENJUALAN", "Penjualan Sesi Pagi", 160_000, "Rekap shift pagi", None, None, None, "LUNAS"),
                (5, 0, "IN", "CASH", "PENJUALAN", "Penjualan Kasir Harian", 210_000, "Rekap penjualan kasir", None, None, None, "LUNAS"),
                (4, 0, "IN", "CASH", "PENJUALAN", "Order Takeaway", 200_000, "Bundling menu siang", None, None, None, "LUNAS"),
                (4, 1, "IN", "QRIS", "PENJUALAN", "Meja 03 QRIS", 60_000, "Transfer QRIS lunas", None, "NOBU-9982-10411", "93600523001", "LUNAS"),
                (4, 2, "OUT", "CASH", "SETOR_BANK", "Setor Omzet Owner", 480_000, "Setoran rutin ke owner", None, None, None, "KELUAR"),
                (3, 0, "IN", "CASH", "PENJUALAN", "Penjualan Menu Utama", 240_000, "Shift pagi & siang", None, None, None, "LUNAS"),
                (2, 0, "IN", "CASH", "PENJUALAN", "Order Kasir Utama", 270_000, "Menu minuman & snack", None, None, None, "LUNAS"),
                (2, 1, "IN", "QRIS", "PENJUALAN", "Meja 07 QRIS", 80_000, "QRIS Statis kasir", None, "NOBU-9982-10602", "93600523001", "LUNAS"),
                (1, 0, "IN", "CASH", "PENJUALAN", "Penjualan Kemarin", 235_000, "Penjualan langsung kasir", None, None, None, "LUNAS"),
                (1, 1, "OUT", "CASH", "SETOR_BANK", "Setor Kas Harian ke Bank", 450_000, "Tutup kas harian", None, None, None, "KELUAR"),
                (0, 0, "IN", "CASH", "PRESET", "Paket Kopi Susu x4", 95_000, "Order meja depan", None, None, None, "LUNAS"),
                (0, 1, "IN", "QRIS", "PENJUALAN", "Order Meja 02", 95_000, "Pembayaran QRIS", None, "NOBU-9982-10790", "93600523001", "LUNAS"),
                (0, 2, "IN", "CASH", "PENJUALAN", "Takeaway #12", 120_000, "Laci kasir utama", None, None, None, "LUNAS"),
                (0, 3, "IN", "QRIS", "PENJUALAN", "Meja 04", 85_000, "QRIS Statis terverifikasi", demo_proof, "NOBU-9982-10821", "93600523001", "LUNAS"),
                (0, 4, "OUT", "CASH", "BELI_BAHAN", "Kulakan Susu & Biji Kopi", 150_000, "Belanja bahan operasional pagi", None, None, None, "KELUAR"),
            ]

            prev_hash = GENESIS_HASH
            for idx, (
                days_ago,
                slot_idx,
                direction,
                method,
                category,
                title,
                amount,
                note,
                proof,
                qris_ref,
                qris_nspn,
                status,
            ) in enumerate(seeded_rows, start=1):
                occurred_at = _day_timestamp(current_now, days_ago, slot_idx)
                day_compact = occurred_at[:10].replace("-", "")
                tx_code = f"TX-{direction}-{day_compact}-{idx:04d}"
                record_hash = compute_record_hash(
                    prev_hash=prev_hash,
                    tx_code=tx_code,
                    direction=direction,
                    method=method,
                    category=category,
                    amount_idr=amount,
                    occurred_at=occurred_at,
                )
                conn.execute(
                    """
                    INSERT INTO transactions (
                        tx_code, direction, method, category, title, amount_idr, note,
                        related_tx_code, proof_filename, proof_original_name, proof_size_bytes,
                        qris_ref, qris_nspn, status, occurred_at, prev_hash, record_hash
                    ) VALUES (?, ?, ?, ?, ?, ?, ?, NULL, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    """,
                    (
                        tx_code,
                        direction,
                        method,
                        category,
                        title,
                        amount,
                        note,
                        proof.filename if proof else None,
                        proof.original_name if proof else None,
                        proof.size_bytes if proof else None,
                        qris_ref,
                        qris_nspn,
                        status,
                        occurred_at,
                        prev_hash,
                        record_hash,
                    ),
                )
                prev_hash = record_hash

            conn.execute(
                "INSERT OR REPLACE INTO ledger_meta (key, value) VALUES ('initialized_seed', '1')"
            )
            conn.execute("COMMIT")
            return True
        except Exception:
            conn.execute("ROLLBACK")
            raise
