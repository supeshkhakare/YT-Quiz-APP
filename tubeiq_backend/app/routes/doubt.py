from fastapi import APIRouter, HTTPException

from app.db.mongo_client import get_video_by_id
from app.db.redis_client import get_cached_doubt, set_cached_doubt
from app.models.schemas import DoubtRequest, DoubtResponse
from app.services.gemini_service import answer_doubt
from app.services.rag_service import ingest_video_chunks, retrieve_relevant_chunks
from app.services.transcript_service import extract_video_id

router = APIRouter(prefix="/api", tags=["Doubt Solving (RAG)"])


@router.post("/doubt", response_model=DoubtResponse)
async def ask_doubt(payload: DoubtRequest) -> DoubtResponse:
    """Answer a user's question grounded in the video's MongoDB vector chunks."""
    try:
        video_id = extract_video_id(payload.video_id)
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc

    # L1 Cache check in Redis
    cached_doubt = await get_cached_doubt(video_id, payload.question)
    if cached_doubt:
        return DoubtResponse(**cached_doubt)

    chunks = await retrieve_relevant_chunks(video_id=video_id, question=payload.question, limit=5)

    # Backfill embeddings if the video was cached before RAG ingestion existed
    if not chunks:
        video_doc = await get_video_by_id(video_id)
        if not video_doc or not video_doc.get("transcript"):
            raise HTTPException(
                status_code=404,
                detail="Video not processed yet. Call /api/process-video first.",
            )
        await ingest_video_chunks(video_id, video_doc["transcript"])
        chunks = await retrieve_relevant_chunks(video_id=video_id, question=payload.question, limit=5)

    if not chunks:
        raise HTTPException(status_code=404, detail="No transcript chunks available for this video.")

    excerpts = [c["text"] for c in chunks]
    try:
        answer = await answer_doubt(payload.question, excerpts)
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc
    except Exception as exc:
        raise HTTPException(status_code=502, detail=f"Doubt answering failed: {exc}") from exc

    response = DoubtResponse(
        video_id=video_id,
        question=payload.question,
        answer=answer,
        sources=excerpts,
    )
    await set_cached_doubt(video_id, payload.question, response.model_dump())
    return response
