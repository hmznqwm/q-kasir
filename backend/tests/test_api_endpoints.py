from datetime import datetime, timedelta, timezone
from pathlib import Path
import tempfile
import unittest

from fastapi.testclient import TestClient

from app.database import get_connection
from app.factory import create_app

WIB = timezone(timedelta(hours=7))


class ApiEndpointsTests(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name)
        self.db_path = self.root / "ledger.db"
        self.proofs_dir = self.root / "proofs"
        self.fixed_now = datetime(2026, 11, 12, 14, 30, tzinfo=WIB)
        self.app = create_app(
            db_path=self.db_path,
            proofs_dir=self.proofs_dir,
            seed_demo=True,
            now_provider=lambda: self.fixed_now,
        )
        self.client = TestClient(self.app)

    def tearDown(self) -> None:
        self.client.close()
        self.tmp.cleanup()

    def test_health_and_dashboard_seeded_values(self) -> None:
        health = self.client.get("/api/v1/health")
        self.assertEqual(health.status_code, 200)
        h_json = health.json()
        self.assertEqual(h_json["status"], "ok")
        self.assertTrue(h_json["integrity_valid"])

        dash = self.client.get("/api/v1/dashboard")
        self.assertEqual(dash.status_code, 200)
        d = dash.json()
        self.assertEqual(d["drawer_cash_idr"], 450_000)
        self.assertEqual(d["target_kas_kecil_idr"], 500_000)
        self.assertEqual(d["drawer_delta_idr"], -50_000)
        self.assertEqual(d["qris_balance_idr"], 320_000)
        self.assertEqual(d["weekly_gross_revenue_idr"], 1_850_000)
        self.assertEqual(d["today_tx_count"], 4)
        self.assertEqual(d["today_gross_in_idr"], 395_000)
        self.assertEqual(d["today_average_idr"], 98_750)
        self.assertEqual(len(d["trend_7_days"]), 7)
        self.assertTrue(d["trend_7_days"][-1]["is_today"])
        self.assertEqual(
            sum(p["total_in_idr"] for p in d["trend_7_days"]),
            1_850_000,
        )
        self.assertTrue(d["integrity"]["valid"])

    def test_pencatatan_summary_and_presets(self) -> None:
        res = self.client.get("/api/v1/pencatatan")
        self.assertEqual(res.status_code, 200)
        p = res.json()
        self.assertEqual(p["cash_in_total_idr"], 215_000)
        self.assertEqual(p["cash_in_count"], 2)
        self.assertEqual(p["qris_in_total_idr"], 180_000)
        self.assertEqual(p["qris_in_count"], 2)
        self.assertEqual(p["today_tx_count"], 4)
        self.assertEqual(len(p["presets"]), 4)
        self.assertEqual(p["presets"][0]["amount_idr"], 10_000)
        self.assertGreaterEqual(len(p["recent_transactions"]), 5)

    def test_record_inflow_and_proof_upload(self) -> None:
        fake_png = b"\x89PNG\r\n\x1a\n" + b"\x00" * 64
        upload = self.client.post(
            "/api/v1/proofs",
            files={"file": ("transfer.png", fake_png, "image/png")},
        )
        self.assertEqual(upload.status_code, 201)
        proof = upload.json()
        self.assertEqual(proof["size_bytes"], len(fake_png))

        fetched = self.client.get(proof["url"])
        self.assertEqual(fetched.status_code, 200)
        self.assertEqual(fetched.content, fake_png)

        bad_upload = self.client.post(
            "/api/v1/proofs",
            files={"file": ("bad.png", b"<svg>xss</svg>", "image/png")},
        )
        self.assertEqual(bad_upload.status_code, 400)

        traversal = self.client.get("/api/v1/proofs/..%2F..%2Fsecret.txt")
        self.assertIn(traversal.status_code, (400, 404))

        create = self.client.post(
            "/api/v1/transactions",
            json={
                "direction": "IN",
                "method": "QRIS",
                "category": "PENJUALAN",
                "title": "Meja 09",
                "amount_idr": 50_000,
                "note": "Kopi susu 2 cup",
                "proof_filename": proof["filename"],
                "proof_original_name": proof["original_name"],
                "proof_size_bytes": proof["size_bytes"],
                "qris_ref": "NOBU-9982-99999",
            },
        )
        self.assertEqual(create.status_code, 201)
        created = create.json()
        self.assertEqual(created["amount_idr"], 50_000)
        self.assertTrue(created["has_proof"])

        dash = self.client.get("/api/v1/dashboard").json()
        self.assertEqual(dash["qris_balance_idr"], 370_000)
        self.assertEqual(dash["weekly_gross_revenue_idr"], 1_900_000)

    def test_outflow_and_withdrawal_validation(self) -> None:
        over_cash = self.client.post(
            "/api/v1/transactions",
            json={
                "direction": "OUT",
                "method": "CASH",
                "category": "PENGELUARAN_UMUM",
                "title": "Beli es batu jumbo",
                "amount_idr": 450_001,
            },
        )
        self.assertEqual(over_cash.status_code, 422)

        over_qris = self.client.post(
            "/api/v1/transactions",
            json={
                "direction": "OUT",
                "method": "QRIS",
                "category": "PENGELUARAN_UMUM",
                "title": "Bayar supplier via QRIS",
                "amount_idr": 320_001,
            },
        )
        self.assertEqual(over_qris.status_code, 422)

        over_withdraw = self.client.post(
            "/api/v1/withdrawals",
            json={
                "amount_idr": 450_001,
                "category": "BELI_BAHAN",
                "note": "Terlalu besar",
            },
        )
        self.assertEqual(over_withdraw.status_code, 422)

        ok_withdraw = self.client.post(
            "/api/v1/withdrawals",
            json={
                "amount_idr": 100_000,
                "category": "BELI_BAHAN",
                "note": "Beli susu 4 karton",
            },
        )
        self.assertEqual(ok_withdraw.status_code, 201)
        receipt = ok_withdraw.json()
        self.assertEqual(receipt["previous_drawer_cash_idr"], 450_000)
        self.assertEqual(receipt["withdrawn_amount_idr"], 100_000)
        self.assertEqual(receipt["remaining_drawer_cash_idr"], 350_000)
        self.assertEqual(receipt["transaction"]["category"], "BELI_BAHAN")

        dash = self.client.get("/api/v1/dashboard").json()
        self.assertEqual(dash["drawer_cash_idr"], 350_000)
        self.assertEqual(dash["drawer_delta_idr"], -150_000)
        # Withdrawal must not reduce weekly gross revenue!
        self.assertEqual(dash["weekly_gross_revenue_idr"], 1_850_000)

    def test_void_transaction_compensation_and_double_void_guard(self) -> None:
        create = self.client.post(
            "/api/v1/transactions",
            json={
                "direction": "IN",
                "method": "CASH",
                "category": "PRESET",
                "title": "Paket A (Kopi Susu)",
                "amount_idr": 10_000,
            },
        )
        self.assertEqual(create.status_code, 201)
        tx_id = create.json()["id"]

        void_res = self.client.post(f"/api/v1/transactions/{tx_id}/void")
        self.assertEqual(void_res.status_code, 201)
        self.assertEqual(void_res.json()["category"], "KOREKSI")

        double_void = self.client.post(f"/api/v1/transactions/{tx_id}/void")
        self.assertEqual(double_void.status_code, 422)

        dash = self.client.get("/api/v1/dashboard").json()
        self.assertEqual(dash["drawer_cash_idr"], 450_000)
        self.assertEqual(dash["weekly_gross_revenue_idr"], 1_850_000)

    def test_transactions_filters_and_search(self) -> None:
        # Record an OUT + QRIS transaction to verify both QRIS and TARIK include it
        out_qris = self.client.post(
            "/api/v1/transactions",
            json={
                "direction": "OUT",
                "method": "QRIS",
                "category": "PENGELUARAN_UMUM",
                "title": "Biaya Admin QRIS",
                "amount_idr": 20_000,
            },
        )
        self.assertEqual(out_qris.status_code, 201)

        qris_list = self.client.get("/api/v1/transactions?range=today&category=QRIS").json()
        qris_titles = [
            item["title"]
            for grp in qris_list["groups"]
            for item in grp["items"]
        ]
        self.assertIn("Biaya Admin QRIS", qris_titles)
        self.assertIn("Meja 04", qris_titles)

        tarik_list = self.client.get("/api/v1/transactions?range=today&category=TARIK").json()
        tarik_titles = [
            item["title"]
            for grp in tarik_list["groups"]
            for item in grp["items"]
        ]
        self.assertIn("Biaya Admin QRIS", tarik_titles)
        self.assertIn("Kulakan Susu & Biji Kopi", tarik_titles)

        search_res = self.client.get("/api/v1/transactions?range=all&q=Meja%2004").json()
        self.assertEqual(search_res["total_count"], 1)
        self.assertEqual(search_res["groups"][0]["items"][0]["qris_ref"], "NOBU-9982-10821")

        custom_day = self.fixed_now.date().isoformat()
        custom_res = self.client.get(
            f"/api/v1/transactions?range=custom&date_from={custom_day}&date_to={custom_day}"
        ).json()
        self.assertEqual(len(custom_res["groups"]), 1)

    def test_tamper_detection_locks_writes_with_409(self) -> None:
        with get_connection(self.db_path) as conn:
            conn.execute("UPDATE transactions SET amount_idr = amount_idr + 500 WHERE id = 1")

        health = self.client.get("/api/v1/health").json()
        self.assertFalse(health["integrity_valid"])

        tx_list = self.client.get("/api/v1/transactions?range=all").json()
        self.assertFalse(tx_list["integrity"]["valid"])

        blocked_tx = self.client.post(
            "/api/v1/transactions",
            json={
                "direction": "IN",
                "method": "CASH",
                "category": "PENJUALAN",
                "title": "Blocked",
                "amount_idr": 10_000,
            },
        )
        self.assertEqual(blocked_tx.status_code, 409)

        blocked_withdraw = self.client.post(
            "/api/v1/withdrawals",
            json={"amount_idr": 10_000, "category": "BELI_BAHAN", "note": "Blocked"},
        )
        self.assertEqual(blocked_withdraw.status_code, 409)

    def test_update_settings_recalculates_target_delta(self) -> None:
        patch_res = self.client.patch(
            "/api/v1/settings",
            json={"target_kas_kecil_idr": 400_000, "shift_label": "SHIFT SORE • KASIR 02"},
        )
        self.assertEqual(patch_res.status_code, 200)
        dash = self.client.get("/api/v1/dashboard").json()
        self.assertEqual(dash["target_kas_kecil_idr"], 400_000)
        self.assertEqual(dash["drawer_delta_idr"], 50_000)
        self.assertEqual(dash["shift_label"], "SHIFT SORE • KASIR 02")


if __name__ == "__main__":
    unittest.main()
