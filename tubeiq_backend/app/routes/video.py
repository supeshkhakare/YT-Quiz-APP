import asyncio
from fastapi import APIRouter, HTTPException

from app.db.mongo_client import get_video_by_id, save_video_document
from app.db.redis_client import get_cached_video, set_cached_video
from app.models.schemas import ProcessVideoRequest, ProcessVideoResponse
from app.services.gemini_service import generate_study_package
from app.services.rag_service import ingest_video_chunks
from app.services.transcript_service import extract_video_id, get_video_transcript

router = APIRouter(prefix="/api", tags=["Video Processing"])


@router.post("/process-video", response_model=ProcessVideoResponse)
async def process_video(payload: ProcessVideoRequest) -> ProcessVideoResponse:
    """Check MongoDB cache; otherwise fetch transcript, generate 10 MCQs + summary, and persist."""
    try:
        video_id = extract_video_id(payload.video_url)
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc

    # L1 Cache check in Redis
    redis_doc = await get_cached_video(video_id)
    if redis_doc:
        return ProcessVideoResponse(
            video_id=video_id,
            cached=True,
            summary=redis_doc["summary"],
            quiz=redis_doc["quiz"],
        )

    # L2 Cache check in MongoDB
    cached_doc = await get_video_by_id(video_id)
    if cached_doc:
        await set_cached_video(
            video_id,
            {"summary": cached_doc["summary"], "quiz": cached_doc["quiz"]},
        )
        return ProcessVideoResponse(
            video_id=video_id,
            cached=True,
            summary=cached_doc["summary"],
            quiz=cached_doc["quiz"],
        )

    try:
        _, transcript = await get_video_transcript(payload.video_url)
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc
    except Exception as exc:
        raise HTTPException(status_code=502, detail=f"Failed to fetch transcript: {exc}") from exc

    try:
        study_package, _ = await asyncio.gather(
            generate_study_package(transcript),
            ingest_video_chunks(video_id, transcript),
        )
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc
    except Exception as exc:
        raise HTTPException(status_code=502, detail=f"AI generation failed: {exc}") from exc

    summary_dict = study_package.summary.model_dump()
    quiz_list = [q.model_dump() for q in study_package.quiz]

    await asyncio.gather(
        save_video_document(
            video_id=video_id,
            video_url=payload.video_url,
            transcript=transcript,
            summary=summary_dict,
            quiz=quiz_list,
        ),
        set_cached_video(video_id, {"summary": summary_dict, "quiz": quiz_list}),
    )

    return ProcessVideoResponse(
        video_id=video_id,
        cached=False,
        summary=study_package.summary,
        quiz=study_package.quiz,
    )
