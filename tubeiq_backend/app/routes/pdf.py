from fastapi import APIRouter, HTTPException
from fastapi.responses import Response

from app.db.mongo_client import get_video_by_id
from app.db.redis_client import get_cached_video
from app.services.pdf_service import generate_summary_pdf
from app.services.transcript_service import extract_video_id

router = APIRouter(prefix="/api", tags=["PDF Summary"])


@router.get("/video/{video_id}/pdf")
async def download_summary_pdf(video_id: str) -> Response:
    """Generate and return a downloadable PDF study summary for a processed video."""
    try:
        clean_id = extract_video_id(video_id)
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc

    doc = await get_cached_video(clean_id)
    if not doc:
        doc = await get_video_by_id(clean_id)

    if not doc or not doc.get("summary"):
        raise HTTPException(
            status_code=404,
            detail="Video summary not found. Process the video first via /api/process-video.",
        )

    pdf_bytes = generate_summary_pdf(clean_id, doc["summary"])
    return Response(
        content=pdf_bytes,
        media_type="application/pdf",
        headers={
            "Content-Disposition": f'attachment; filename="tubeiq_{clean_id}_summary.pdf"'
        },
    )
