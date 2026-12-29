from datetime import datetime, timedelta, timezone
from pathlib import Path
import tempfile
import unittest

from app.config import get_settings
from app.database import get_connection, init_database
from app.seed import seed_initial_data
from app.services.hash_service import GENESIS_HASH, compute_record_hash, verify_chain
from app.services.proof_storage import InvalidProofError, ProofNotFoundError, ProofStorage

WIB = timezone(timedelta(hours=7))


class FoundationAndHashTests(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name)
        self.db_path = self.root / "ledger.db"
        self.proofs_dir = self.root / "proofs"

    def tearDown(self) -> None:
        self.tmp.cleanup()

    def test_schema_creation_wal_and_defaults(self) -> None:
        settings = get_settings(
            db_path_override=self.db_path,
            proofs_dir_override=self.proofs_dir,
            seed_demo=False,
        )
        init_database(settings.db_path)

        with get_connection(settings.db_path) as conn:
            mode = conn.execute("PRAGMA journal_mode;").fetchone()[0]
            self.assertEqual(str(mode).lower(), "wal")
            tables = {
                row[0]
                for row in conn.execute(
                    "SELECT name FROM sqlite_master WHERE type='table'"
                ).fetchall()
            }
            self.assertTrue(
                {"ledger_meta", "ledger_settings", "transactions", "quick_presets"}
                <= tables
            )

    def test_sha256_chain_verify_and_tamper_detection(self) -> None:
        h1 = compute_record_hash(
            GENESIS_HASH, "TX-IN-1", "IN", "CASH", "PENJUALAN", 50000, "2026-11-12T10:00:00+07:00"
        )
        h2 = compute_record_hash(
            h1, "TX-OUT-2", "OUT", "CASH", "BELI_BAHAN", 10000, "2026-11-12T10:05:00+07:00"
        )
        rows = [
            {
                "id": 1,
                "tx_code": "TX-IN-1",
                "direction": "IN",
                "method": "CASH",
                "category": "PENJUALAN",
                "amount_idr": 50000,
                "occurred_at": "2026-11-12T10:00:00+07:00",
                "prev_hash": GENESIS_HASH,
                "record_hash": h1,
            },
            {
                "id": 2,
                "tx_code": "TX-OUT-2",
                "direction": "OUT",
                "method": "CASH",
                "category": "BELI_BAHAN",
                "amount_idr": 10000,
                "occurred_at": "2026-11-12T10:05:00+07:00",
                "prev_hash": h1,
                "record_hash": h2,
            },
        ]
        res_ok = verify_chain(rows)
        self.assertTrue(res_ok.valid)
        self.assertEqual(res_ok.checked_count, 2)
        self.assertEqual(res_ok.latest_hash, h2)

        tampered = [dict(rows[0]), dict(rows[1])]
        tampered[0]["amount_idr"] = 55000
        res_bad = verify_chain(tampered)
        self.assertFalse(res_bad.valid)
        self.assertEqual(res_bad.broken_tx_code, "TX-IN-1")

    def test_proof_storage_validation_and_traversal_block(self) -> None:
        storage = ProofStorage(self.proofs_dir, max_bytes=1024 * 64)
        demo = storage.ensure_demo_proof_image("demo_qris_nobu.png")
        self.assertTrue((self.proofs_dir / demo.filename).exists())
        self.assertGreater(demo.size_bytes, 100)

        png_bytes = b"\x89PNG\r\n\x1a\n" + b"\x00" * 32
        saved = storage.save_upload("bukti.png", png_bytes)
        self.assertTrue(saved.filename.endswith(".png"))
        self.assertEqual(storage.resolve_safe_path(saved.filename).read_bytes(), png_bytes)

        with self.assertRaises(InvalidProofError):
            storage.save_upload("fake.png", b"<svg>malicious</svg>")

        with self.assertRaises(InvalidProofError):
            storage.save_upload("huge.png", b"\x89PNG\r\n\x1a\n" + b"a" * (1024 * 65))

        with self.assertRaises(ProofNotFoundError):
            storage.resolve_safe_path("../../secret.txt")

        with self.assertRaises(ProofNotFoundError):
            storage.resolve_safe_path("missing.png")

    def test_seed_initial_data_balances_and_idempotency(self) -> None:
        init_database(self.db_path)
        storage = ProofStorage(self.proofs_dir)
        fixed_now = datetime(2026, 11, 12, 14, 30, tzinfo=WIB)

        first = seed_initial_data(self.db_path, storage, now_provider=lambda: fixed_now)
        second = seed_initial_data(self.db_path, storage, now_provider=lambda: fixed_now)
        self.assertTrue(first)
        self.assertFalse(second)

        with get_connection(self.db_path) as conn:
            rows = conn.execute("SELECT * FROM transactions ORDER BY id ASC").fetchall()
            chain = verify_chain([dict(r) for r in rows])
            self.assertTrue(chain.valid)

            drawer = conn.execute(
                """
                SELECT COALESCE(SUM(CASE
                    WHEN method='CASH' AND direction='IN' THEN amount_idr
                    WHEN method='CASH' AND direction='OUT' THEN -amount_idr
                    ELSE 0 END), 0)
                FROM transactions
                """
            ).fetchone()[0]
            qris = conn.execute(
                """
                SELECT COALESCE(SUM(CASE
                    WHEN method='QRIS' AND direction='IN' THEN amount_idr
                    WHEN method='QRIS' AND direction='OUT' THEN -amount_idr
                    ELSE 0 END), 0)
                FROM transactions
                """
            ).fetchone()[0]
            weekly_in = conn.execute(
                "SELECT COALESCE(SUM(amount_idr), 0) FROM transactions WHERE direction='IN'"
            ).fetchone()[0]
            presets = conn.execute("SELECT COUNT(*) FROM quick_presets").fetchone()[0]

            self.assertEqual(drawer, 450_000)
            self.assertEqual(qris, 320_000)
            self.assertEqual(weekly_in, 1_850_000)
            self.assertEqual(presets, 4)


if __name__ == "__main__":
    unittest.main()
