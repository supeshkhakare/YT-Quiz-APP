from datetime import datetime, timezone
import logging
import math
from typing import Any

from motor.motor_asyncio import AsyncIOMotorClient, AsyncIOMotorDatabase
from pymongo.errors import OperationFailure

from app.core.config import get_settings

logger = logging.getLogger(__name__)

_client: AsyncIOMotorClient | None = None
_db: AsyncIOMotorDatabase | None = None


async def connect_to_mongo() -> None:
    """Initialize the async MongoDB client and ensure indexes exist."""
    global _client, _db
    settings = get_settings()

    if not settings.mongodb_uri:
        logger.warning("MONGODB_URI is not set. Running without MongoDB persistence.")
        return

    client = AsyncIOMotorClient(settings.mongodb_uri, serverSelectionTimeoutMS=5000)
    db = client[settings.mongodb_db_name]

    try:
        # Verify connection and ensure indexes
        await client.admin.command("ping")
        await db["videos"].create_index("video_id", unique=True)
        await db["video_chunks"].create_index("video_id")
        _client = client
        _db = db
        logger.info("Connected to MongoDB database '%s'.", settings.mongodb_db_name)
    except Exception as exc:
        logger.warning(
            "Could not connect to MongoDB (%s). Check Atlas Network Access IP whitelist. Running without MongoDB.",
            exc,
        )
        client.close()
        _client = None
        _db = None


async def close_mongo_connection() -> None:
    """Close the MongoDB client cleanly on shutdown."""
    global _client, _db
    if _client is not None:
        _client.close()
        _client = None
        _db = None


def is_mongo_connected() -> bool:
    return _db is not None


async def get_video_by_id(video_id: str) -> dict[str, Any] | None:
    """Fetch a cached video document (summary + quiz) from MongoDB."""
    if _db is None:
        return None
    return await _db["videos"].find_one({"video_id": video_id}, {"_id": 0})


async def save_video_document(
    *,
    video_id: str,
    video_url: str,
    transcript: str,
    summary: dict[str, Any],
    quiz: list[dict[str, Any]],
) -> None:
    """Upsert processed video data into the 'videos' collection."""
    if _db is None:
        return

    now = datetime.now(timezone.utc)
    await _db["videos"].update_one(
        {"video_id": video_id},
        {
            "$set": {
                "video_id": video_id,
                "video_url": video_url,
                "transcript": transcript,
                "summary": summary,
                "quiz": quiz,
                "updated_at": now,
            },
            "$setOnInsert": {"created_at": now},
        },
        upsert=True,
    )


async def save_video_chunks(video_id: str, chunks: list[dict[str, Any]]) -> None:
    """Replace vector chunks for a video in 'video_chunks'."""
    if _db is None or not chunks:
        return

    await _db["video_chunks"].delete_many({"video_id": video_id})
    await _db["video_chunks"].insert_many(chunks)


async def vector_search_chunks(
    *,
    video_id: str,
    query_embedding: list[float],
    limit: int = 5,
) -> list[dict[str, Any]]:
    """Query MongoDB Atlas Vector Search, with a local cosine-similarity fallback."""
    if _db is None:
        return []

    settings = get_settings()
    pipeline = [
        {
            "$vectorSearch": {
                "index": settings.mongodb_vector_index,
                "path": "embedding",
                "queryVector": query_embedding,
                "numCandidates": max(limit * 10, 50),
                "limit": limit,
                "filter": {"video_id": video_id},
            }
        },
        {
            "$project": {
                "_id": 0,
                "chunk_index": 1,
                "text": 1,
                "score": {"$meta": "vectorSearchScore"},
            }
        },
    ]
    try:
        results = await _db["video_chunks"].aggregate(pipeline).to_list(length=limit)
        if results:
            return results
    except OperationFailure as exc:
        logger.warning(
            "Atlas $vectorSearch failed (%s). Falling back to in-app cosine search.",
            exc.details.get("errmsg") if exc.details else str(exc),
        )

    # Fallback: compute cosine similarity over chunks for this video_id
    docs = await _db["video_chunks"].find(
        {"video_id": video_id},
        {"_id": 0, "chunk_index": 1, "text": 1, "embedding": 1},
    ).to_list(length=500)

    def _cosine(a: list[float], b: list[float]) -> float:
        dot = sum(x * y for x, y in zip(a, b))
        norm_a = math.sqrt(sum(x * x for x in a))
        norm_b = math.sqrt(sum(y * y for y in b))
        return dot / (norm_a * norm_b) if norm_a and norm_b else 0.0

    scored = [
        {
            "chunk_index": d["chunk_index"],
            "text": d["text"],
            "score": _cosine(query_embedding, d.get("embedding", [])),
        }
        for d in docs
    ]
    scored.sort(key=lambda item: item["score"], reverse=True)
    return scored[:limit]
