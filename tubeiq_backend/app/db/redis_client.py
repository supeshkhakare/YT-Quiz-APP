import hashlib
import json
import logging
from typing import Any

import redis.asyncio as redis

from app.core.config import get_settings

logger = logging.getLogger(__name__)

_redis_client: redis.Redis | None = None


async def connect_to_redis() -> None:
    """Initialize the async Redis client and verify connectivity."""
    global _redis_client
    settings = get_settings()

    if not settings.redis_url:
        logger.warning("REDIS_URL is not set. Running without L1 Redis cache.")
        return

    client = redis.from_url(
        settings.redis_url,
        encoding="utf-8",
        decode_responses=True,
        socket_connect_timeout=5,
        socket_timeout=5,
    )
    try:
        await client.ping()
        _redis_client = client
        logger.info("Connected to Redis L1 cache.")
    except Exception as exc:
        logger.warning("Could not connect to Redis (%s). Running without L1 cache.", exc)
        await client.aclose()
        _redis_client = None


async def close_redis_connection() -> None:
    """Close the Redis client cleanly on shutdown."""
    global _redis_client
    if _redis_client is not None:
        await _redis_client.aclose()
        _redis_client = None


def is_redis_connected() -> bool:
    return _redis_client is not None


def _video_key(video_id: str) -> str:
    return f"tubeiq:video:{video_id}"


def _doubt_key(video_id: str, question: str) -> str:
    normalized = " ".join(question.strip().lower().split())
    digest = hashlib.sha256(normalized.encode("utf-8")).hexdigest()[:16]
    return f"tubeiq:doubt:{video_id}:{digest}"


async def get_cached_json(key: str) -> dict[str, Any] | None:
    if _redis_client is None:
        return None
    try:
        raw = await _redis_client.get(key)
        return json.loads(raw) if raw else None
    except Exception as exc:
        logger.warning("Redis GET failed for %s: %s", key, exc)
        return None


async def set_cached_json(key: str, payload: dict[str, Any], ttl_seconds: int | None = None) -> None:
    if _redis_client is None:
        return
    settings = get_settings()
    ttl = ttl_seconds or settings.redis_ttl_seconds
    try:
        await _redis_client.set(key, json.dumps(payload), ex=ttl)
    except Exception as exc:
        logger.warning("Redis SET failed for %s: %s", key, exc)


async def get_cached_video(video_id: str) -> dict[str, Any] | None:
    return await get_cached_json(_video_key(video_id))


async def set_cached_video(video_id: str, payload: dict[str, Any]) -> None:
    await set_cached_json(_video_key(video_id), payload)


async def get_cached_doubt(video_id: str, question: str) -> dict[str, Any] | None:
    return await get_cached_json(_doubt_key(video_id, question))


async def set_cached_doubt(video_id: str, question: str, payload: dict[str, Any]) -> None:
    await set_cached_json(_doubt_key(video_id, question), payload)
