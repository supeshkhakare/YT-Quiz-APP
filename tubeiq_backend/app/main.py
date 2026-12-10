from contextlib import asynccontextmanager
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.db.mongo_client import (
    close_mongo_connection,
    connect_to_mongo,
    is_mongo_connected,
)
from app.db.redis_client import (
    close_redis_connection,
    connect_to_redis,
    is_redis_connected,
)
from app.routes.doubt import router as doubt_router
from app.routes.pdf import router as pdf_router
from app.routes.video import router as video_router


@asynccontextmanager
async def lifespan(_: FastAPI):
    await connect_to_mongo()
    await connect_to_redis()
    yield
    await close_redis_connection()
    await close_mongo_connection()


app = FastAPI(
    title="TubeIQ FastAPI Backend",
    version="2.0.0",
    description="YouTube transcript ingestion, structured quiz/summary generation, and RAG API.",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(video_router)
app.include_router(doubt_router)
app.include_router(pdf_router)


@app.get("/health", tags=["Health"])
async def health_check() -> dict[str, str | bool]:
    return {
        "status": "ok",
        "service": "tubeiq-fastapi",
        "mongodb_connected": is_mongo_connected(),
        "redis_connected": is_redis_connected(),
    }
