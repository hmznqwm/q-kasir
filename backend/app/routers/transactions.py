from fastapi import APIRouter, Depends, Query, status

from app.models.schemas import (
    CreateTransactionRequest,
    HistoryCategoryFilter,
    HistoryRange,
    TransactionDTO,
    TransactionListResponseDTO,
)
from app.routers import get_ledger_service
from app.services.ledger_service import LedgerService

router = APIRouter(prefix="/api/v1", tags=["transactions"])


@router.get("/transactions", response_model=TransactionListResponseDTO)
def list_transactions(
    q: str = Query(default=""),
    range_filter: HistoryRange = Query(default="all", alias="range"),
    date_from: str | None = Query(default=None),
    date_to: str | None = Query(default=None),
    category: HistoryCategoryFilter = Query(default="ALL"),
    limit: int = Query(default=100, ge=1, le=500),
    offset: int = Query(default=0, ge=0),
    service: LedgerService = Depends(get_ledger_service),
) -> TransactionListResponseDTO:
    """Return filtered transactions grouped by business calendar day."""
    return service.list_transactions(
        q=q,
        range_filter=range_filter,
        date_from=date_from,
        date_to=date_to,
        category=category,
        limit=limit,
        offset=offset,
    )


@router.post("/transactions", response_model=TransactionDTO, status_code=status.HTTP_201_CREATED)
def create_transaction(
    payload: CreateTransactionRequest,
    service: LedgerService = Depends(get_ledger_service),
) -> TransactionDTO:
    """Record a new inflow or general outflow ledger entry."""
    return service.record_transaction(payload)


@router.post("/transactions/{tx_id}/void", response_model=TransactionDTO, status_code=status.HTTP_201_CREATED)
def void_transaction(
    tx_id: int,
    service: LedgerService = Depends(get_ledger_service),
) -> TransactionDTO:
    """Append a compensating KOREKSI entry for the specified transaction."""
    return service.void_transaction(tx_id)
