from fastapi import APIRouter, Depends, status

from app.models.schemas import CreateWithdrawalRequest, WithdrawalReceiptDTO
from app.routers import get_ledger_service
from app.services.ledger_service import LedgerService

router = APIRouter(prefix="/api/v1", tags=["withdrawals"])


@router.post("/withdrawals", response_model=WithdrawalReceiptDTO, status_code=status.HTTP_201_CREATED)
def create_withdrawal(
    payload: CreateWithdrawalRequest,
    service: LedgerService = Depends(get_ledger_service),
) -> WithdrawalReceiptDTO:
    """Record a drawer cash-out withdrawal and return full impact receipt."""
    return service.record_withdrawal(payload)
