from datetime import datetime
from pathlib import Path
from typing import Callable

from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse

from app.config import get_settings
from app.database import init_database
from app.repositories.ledger_repository import (
    DomainValidationError,
    InsufficientBalanceError,
    IntegrityLockError,
    LedgerRepository,
    TransactionNotFoundError,
)
from app.routers import (
    dashboard,
    health,
    pencatatan,
    proofs,
    settings,
    transactions,
    withdrawals,
)
from app.seed import seed_initial_data
from app.services.ledger_service import LedgerService
from app.services.proof_storage import (
    InvalidProofError,
    ProofNotFoundError,
    ProofStorage,
    ProofTooLargeError,
)


def create_app(
    db_path: Path | None = None,
    proofs_dir: Path | None = None,
    seed_demo: bool | None = None,
    now_provider: Callable[[], datetime] | None = None,
) -> FastAPI:
    """Build and configure the FastAPI application with initialized SQLite storage."""
    cfg = get_settings(
        db_path_override=db_path,
        proofs_dir_override=proofs_dir,
        seed_demo=seed_demo,
    )
    init_database(cfg.db_path)
    proof_storage = ProofStorage(cfg.proofs_dir, max_bytes=cfg.max_proof_bytes)
    if cfg.seed_demo:
        seed_initial_data(cfg.db_path, proof_storage, now_provider=now_provider)

    repo = LedgerRepository(cfg.db_path)
    service = LedgerService(
        repository=repo,
        proof_storage=proof_storage,
        now_provider=now_provider,
    )

    app = FastAPI(
        title="Quick Cashflow Ledger API",
        version="0.1.0",
        description="SQLite-backed POS & cashflow ledger service",
    )
    app.state.settings = cfg
    app.state.proof_storage = proof_storage
    app.state.ledger_service = service

    app.add_middleware(
        CORSMiddleware,
        allow_origins=["*"],
        allow_credentials=False,
        allow_methods=["*"],
        allow_headers=["*"],
    )

    @app.exception_handler(IntegrityLockError)
    async def handle_integrity_lock(_: Request, exc: IntegrityLockError) -> JSONResponse:
        return JSONResponse(status_code=409, content={"detail": str(exc)})

    @app.exception_handler(InsufficientBalanceError)
    async def handle_insufficient_balance(
        _: Request, exc: InsufficientBalanceError
    ) -> JSONResponse:
        return JSONResponse(status_code=422, content={"detail": str(exc)})

    @app.exception_handler(DomainValidationError)
    async def handle_domain_validation(
        _: Request, exc: DomainValidationError
    ) -> JSONResponse:
        return JSONResponse(status_code=422, content={"detail": str(exc)})

    @app.exception_handler(ProofTooLargeError)
    async def handle_proof_too_large(_: Request, exc: ProofTooLargeError) -> JSONResponse:
        return JSONResponse(status_code=413, content={"detail": str(exc)})

    @app.exception_handler(InvalidProofError)
    async def handle_invalid_proof(_: Request, exc: InvalidProofError) -> JSONResponse:
        return JSONResponse(status_code=400, content={"detail": str(exc)})

    @app.exception_handler(ProofNotFoundError)
    async def handle_proof_not_found(_: Request, exc: ProofNotFoundError) -> JSONResponse:
        return JSONResponse(status_code=404, content={"detail": str(exc)})

    @app.exception_handler(TransactionNotFoundError)
    async def handle_tx_not_found(
        _: Request, exc: TransactionNotFoundError
    ) -> JSONResponse:
        return JSONResponse(status_code=404, content={"detail": str(exc)})

    @app.exception_handler(ValueError)
    async def handle_value_error(_: Request, exc: ValueError) -> JSONResponse:
        return JSONResponse(status_code=400, content={"detail": str(exc)})

    app.include_router(health.router)
    app.include_router(dashboard.router)
    app.include_router(pencatatan.router)
    app.include_router(transactions.router)
    app.include_router(withdrawals.router)
    app.include_router(proofs.router)
    app.include_router(settings.router)

    return app
