import asyncio
import re
from youtube_transcript_api import YouTubeTranscriptApi

_VIDEO_ID_PATTERNS = [
    r"(?:v=)([0-9A-Za-z_-]{11})",
    r"(?:youtu\.be/)([0-9A-Za-z_-]{11})",
    r"(?:shorts/)([0-9A-Za-z_-]{11})",
    r"(?:embed/)([0-9A-Za-z_-]{11})",
]


def extract_video_id(video_url: str) -> str:
    """Extract an 11-character YouTube video ID from a URL or bare ID."""
    cleaned = video_url.strip()
    if re.fullmatch(r"[0-9A-Za-z_-]{11}", cleaned):
        return cleaned

    for pattern in _VIDEO_ID_PATTERNS:
        match = re.search(pattern, cleaned)
        if match:
            return match.group(1)

    raise ValueError("Invalid YouTube URL or video ID.")


def clean_transcript(text: str) -> str:
    """Remove timestamps, speaker labels, and extra whitespace."""
    text = re.sub(r"\[\d{1,2}:\d{2}(?::\d{2})?\]", "", text)
    text = re.sub(r"Speaker\s+\d+:", "", text, flags=re.IGNORECASE)
    text = re.sub(r"\s+", " ", text)
    return text.strip()


def _fetch_transcript_sync(video_id: str) -> str:
    ytt_api = YouTubeTranscriptApi()
    transcript_list = ytt_api.list(video_id)

    try:
        transcript = transcript_list.find_transcript(["en", "en-US", "en-GB"])
    except Exception:
        # Fall back to the first available transcript and translate if possible
        available = list(transcript_list)
        if not available:
            raise ValueError("No transcript found for this video.")
        first = available[0]
        transcript = first.translate("en") if first.is_translatable else first

    entries = transcript.fetch()
    raw_text = " ".join(entry.text for entry in entries)
    cleaned = clean_transcript(raw_text)
    if not cleaned:
        raise ValueError("Transcript is empty.")
    return cleaned


async def get_video_transcript(video_url: str) -> tuple[str, str]:
    """Return (video_id, cleaned_transcript) without blocking the event loop."""
    video_id = extract_video_id(video_url)
    transcript = await asyncio.to_thread(_fetch_transcript_sync, video_id)
    return video_id, transcript
