import asyncio
import re
import httpx
from youtube_transcript_api import YouTubeTranscriptApi
from youtube_transcript_api.proxies import GenericProxyConfig

from app.core.config import get_settings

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


async def _fetch_via_supadata(video_id: str, api_key: str) -> str:
    """Fetch YouTube transcript via Supadata Transcript API (cloud-IP safe)."""
    url = "https://api.supadata.ai/v1/youtube/transcript"
    params = {"url": f"https://www.youtube.com/watch?v={video_id}", "text": "true"}
    headers = {"x-api-key": api_key}

    async with httpx.AsyncClient(timeout=30.0) as client:
        resp = await client.get(url, params=params, headers=headers)
        if resp.status_code != 200:
            raise RuntimeError(
                f"Transcript API error ({resp.status_code}): {resp.text[:200]}"
            )
        data = resp.json()

    content = data.get("content", "")
    if isinstance(content, list):
        raw_text = " ".join(
            item.get("text", "") for item in content if isinstance(item, dict)
        )
    else:
        raw_text = str(content)

    cleaned = clean_transcript(raw_text)
    if not cleaned:
        raise ValueError("No transcript found for this video.")
    return cleaned


def _fetch_transcript_sync(video_id: str, proxy_url: str = "") -> str:
    if proxy_url:
        ytt_api = YouTubeTranscriptApi(
            proxy_config=GenericProxyConfig(
                http_url=proxy_url,
                https_url=proxy_url,
            )
        )
    else:
        ytt_api = YouTubeTranscriptApi()

    transcript_list = ytt_api.list(video_id)

    try:
        transcript = transcript_list.find_transcript(["en", "en-US", "en-GB"])
    except Exception:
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
    """Return (video_id, cleaned_transcript) using Transcript API, proxy, or direct fetch."""
    settings = get_settings()
    video_id = extract_video_id(video_url)

    if settings.supadata_api_key:
        transcript = await _fetch_via_supadata(video_id, settings.supadata_api_key)
        return video_id, transcript

    transcript = await asyncio.to_thread(
        _fetch_transcript_sync,
        video_id,
        settings.youtube_proxy_url,
    )
    return video_id, transcript
