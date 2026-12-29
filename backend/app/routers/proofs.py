from fastapi import APIRouter, File, Request, UploadFile, status
from fastapi.responses import FileResponse

from app.models.schemas import ProofUploadDTO
from app.services.proof_storage import ProofStorage

router = APIRouter(prefix="/api/v1", tags=["proofs"])


def _get_storage(request: Request) -> ProofStorage:
    return request.app.state.proof_storage


@router.post("/proofs", response_model=ProofUploadDTO, status_code=status.HTTP_201_CREATED)
async def upload_proof(
    request: Request,
    file: UploadFile = File(...),
) -> ProofUploadDTO:
    """Validate and store a QRIS transfer receipt image."""
    storage = _get_storage(request)
    data = await file.read()
    stored = storage.save_upload(file.filename or "bukti.png", data)
    return ProofUploadDTO(
        filename=stored.filename,
        original_name=stored.original_name,
        size_bytes=stored.size_bytes,
        url=stored.url,
    )


@router.get("/proofs/{filename}")
def get_proof(filename: str, request: Request) -> FileResponse:
    """Serve a previously stored proof image safely."""
    storage = _get_storage(request)
    resolved = storage.resolve_safe_path(filename)
    return FileResponse(resolved)
