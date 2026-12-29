from fastapi import APIRouter, Depends

from app.models.schemas import HealthDTO
from app.routers import get_ledger_service
from app.services.ledger_service import LedgerService

router = APIRouter(prefix="/api/v1", tags=["health"])


@router.get("/health", response_model=HealthDTO)
def health_check(service: LedgerService = Depends(get_ledger_service)) -> HealthDTO:
    """Return service readiness and ledger hash chain health."""
    return service.get_health()
