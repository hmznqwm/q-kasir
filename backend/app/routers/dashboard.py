from fastapi import APIRouter, Depends

from app.models.schemas import DashboardDTO
from app.routers import get_ledger_service
from app.services.ledger_service import LedgerService

router = APIRouter(prefix="/api/v1", tags=["dashboard"])


@router.get("/dashboard", response_model=DashboardDTO)
def read_dashboard(service: LedgerService = Depends(get_ledger_service)) -> DashboardDTO:
    """Return cash drawer, QRIS balance, 7-day trend, and integrity summary."""
    return service.get_dashboard()
