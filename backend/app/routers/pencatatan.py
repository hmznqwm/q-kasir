from fastapi import APIRouter, Depends

from app.models.schemas import PencatatanDTO
from app.routers import get_ledger_service
from app.services.ledger_service import LedgerService

router = APIRouter(prefix="/api/v1", tags=["pencatatan"])


@router.get("/pencatatan", response_model=PencatatanDTO)
def read_pencatatan(service: LedgerService = Depends(get_ledger_service)) -> PencatatanDTO:
    """Return today's session summary, quick presets, and recent transactions."""
    return service.get_pencatatan()
