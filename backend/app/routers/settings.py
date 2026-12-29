from fastapi import APIRouter, Depends

from app.models.schemas import SettingsDTO, UpdateSettingsRequest
from app.routers import get_ledger_service
from app.services.ledger_service import LedgerService

router = APIRouter(prefix="/api/v1", tags=["settings"])


@router.patch("/settings", response_model=SettingsDTO)
def patch_settings(
    payload: UpdateSettingsRequest,
    service: LedgerService = Depends(get_ledger_service),
) -> SettingsDTO:
    """Update petty cash target, shift label, terminal ID, or merchant name."""
    return service.update_settings(payload)
