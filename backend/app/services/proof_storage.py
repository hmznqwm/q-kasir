from dataclasses import dataclass
from pathlib import Path
import re
from uuid import uuid4

from PIL import Image, ImageDraw

SAFE_FILENAME_RE = re.compile(r"^[A-Za-z0-9][A-Za-z0-9._-]{0,120}$")
ALLOWED_EXTENSIONS = {".png", ".jpg", ".jpeg", ".webp"}


class InvalidProofError(ValueError):
    """Raised when an uploaded proof image fails size, format, or magic check."""


class ProofTooLargeError(InvalidProofError):
    """Raised when proof file bytes exceed the configured maximum size."""


class ProofNotFoundError(FileNotFoundError):
    """Raised when the requested proof filename is invalid or does not exist."""


@dataclass(frozen=True)
class StoredProof:
    """Metadata for a validated proof image stored on disk."""

    filename: str
    original_name: str
    size_bytes: int
    url: str


def _detect_magic_format(data: bytes) -> str | None:
    if data.startswith(b"\x89PNG\r\n\x1a\n"):
        return ".png"
    if data.startswith(b"\xff\xd8\xff"):
        return ".jpg"
    if len(data) >= 12 and data[:4] == b"RIFF" and data[8:12] == b"WEBP":
        return ".webp"
    return None


class ProofStorage:
    """Safe storage manager for uploaded QRIS transfer proof images."""

    def __init__(self, proofs_dir: Path, max_bytes: int = 5 * 1024 * 1024) -> None:
        self.proofs_dir = proofs_dir
        self.max_bytes = max_bytes
        self.proofs_dir.mkdir(parents=True, exist_ok=True)

    def save_upload(self, original_name: str, data: bytes) -> StoredProof:
        """Validate image signature and persist uploaded proof using UUID filename."""
        clean_name = Path(original_name or "bukti.png").name or "bukti.png"
        ext = Path(clean_name).suffix.lower()
        if ext and ext not in ALLOWED_EXTENSIONS:
            raise InvalidProofError(
                "Format bukti tidak didukung. Gunakan PNG, JPG, atau WEBP."
            )
        if not data:
            raise InvalidProofError("File bukti kosong.")
        if len(data) > self.max_bytes:
            raise ProofTooLargeError("Ukuran file bukti maksimal 5 MB.")

        detected_ext = _detect_magic_format(data)
        if detected_ext is None:
            raise InvalidProofError(
                "Isi file bukan gambar PNG/JPG/WEBP yang valid."
            )

        stored_filename = f"qris_{uuid4().hex}{detected_ext}"
        target_path = self.proofs_dir / stored_filename
        target_path.write_bytes(data)

        return StoredProof(
            filename=stored_filename,
            original_name=clean_name,
            size_bytes=len(data),
            url=f"/api/v1/proofs/{stored_filename}",
        )

    def resolve_safe_path(self, filename: str) -> Path:
        """Resolve a stored proof path securely without allowing directory traversal."""
        if not filename or not SAFE_FILENAME_RE.match(filename) or ".." in filename:
            raise ProofNotFoundError("Nama file bukti tidak valid.")

        base_dir = self.proofs_dir.resolve()
        candidate = (base_dir / filename).resolve()
        if candidate.parent != base_dir or not candidate.is_file():
            raise ProofNotFoundError("Bukti pembayaran tidak ditemukan.")
        return candidate

    def ensure_demo_proof_image(
        self, filename: str = "demo_qris_nobu.png"
    ) -> StoredProof:
        """Generate a sample crisp QRIS transfer receipt PNG if not already present."""
        if not SAFE_FILENAME_RE.match(filename) or ".." in filename:
            raise InvalidProofError("Nama file demo tidak valid.")
        target = self.proofs_dir / filename
        if not target.is_file():
            img = Image.new("RGB", (440, 300), color=(248, 249, 250))
            draw = ImageDraw.Draw(img)
            draw.rectangle([(12, 12), (427, 287)], outline=(20, 27, 43), width=2)
            draw.rectangle([(24, 24), (415, 74)], fill=(20, 27, 43))
            draw.text((40, 42), "BUKTI TRANSFER QRIS BERHASIL", fill=(255, 255, 255))
            draw.rectangle([(40, 96), (170, 120)], fill=(220, 252, 231))
            draw.text((48, 102), "STATUS: TERVERIFIKASI", fill=(0, 114, 48))
            draw.text((40, 144), "NOMINAL   : Rp 85.000", fill=(17, 24, 39))
            draw.text((40, 174), "MERCHANT  : QUICK CASHFLOW POS", fill=(55, 65, 81))
            draw.text((40, 204), "REF NO    : NOBU-9982-10821", fill=(55, 65, 81))
            draw.text((40, 234), "NSPN      : 93600523001", fill=(55, 65, 81))
            img.save(target, format="PNG")

        size = target.stat().st_size
        return StoredProof(
            filename=filename,
            original_name="qris_meja_04_nobu.png",
            size_bytes=size,
            url=f"/api/v1/proofs/{filename}",
        )
