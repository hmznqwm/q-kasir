from fastapi import Request

from app.services.ledger_service import LedgerService


def get_ledger_service(request: Request) -> LedgerService:
    """Resolve the application-scoped LedgerService instance."""
    return request.app.state.ledger_service
