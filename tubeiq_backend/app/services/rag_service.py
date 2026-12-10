import asyncio
from google import genai
from google.genai import types

from app.core.config import get_settings
from app.db.mongo_client import save_video_chunks, vector_search_chunks


def chunk_transcript(
    transcript: str,
    chunk_size: int = 800,
    overlap: int = 150,
) -> list[str]:
    """Split transcript into overlapping word-aligned chunks for RAG."""
    words = transcript.split()
    if not words:
        return []

    chunks: list[str] = []
    current_words: list[str] = []
    current_len = 0

    for word in words:
        added_len = len(word) + (1 if current_words else 0)
        if current_len + added_len > chunk_size and current_words:
            chunks.append(" ".join(current_words))

            # Keep trailing words up to `overlap` characters for context continuity
            overlap_words: list[str] = []
            overlap_len = 0
            for prev_word in reversed(current_words):
                step = len(prev_word) + (1 if overlap_words else 0)
                if overlap_len + step > overlap:
                    break
                overlap_words.insert(0, prev_word)
                overlap_len += step

            current_words = overlap_words
            current_len = overlap_len

        current_words.append(word)
        current_len += len(word) + (1 if len(current_words) > 1 else 0)

    if current_words:
        chunks.append(" ".join(current_words))

    return chunks


def _embed_texts_sync(texts: list[str], batch_size: int = 50) -> list[list[float]]:
    settings = get_settings()
    if not settings.gemini_api_key:
        raise RuntimeError("GEMINI_API_KEY is not configured.")

    client = genai.Client(api_key=settings.gemini_api_key)
    all_embeddings: list[list[float]] = []

    for start in range(0, len(texts), batch_size):
        batch = texts[start : start + batch_size]
        response = client.models.embed_content(
            model=settings.gemini_embedding_model,
            contents=batch,
            config=types.EmbedContentConfig(
                output_dimensionality=settings.gemini_embedding_dimensions,
            ),
        )
        if not response.embeddings:
            raise RuntimeError("Gemini returned empty embeddings.")
        all_embeddings.extend(list(emb.values) for emb in response.embeddings)

    return all_embeddings


async def embed_texts(texts: list[str]) -> list[list[float]]:
    """Generate 768-d embeddings using Gemini without blocking the event loop."""
    return await asyncio.to_thread(_embed_texts_sync, texts)


async def ingest_video_chunks(video_id: str, transcript: str) -> int:
    """Chunk, embed, and store transcript chunks in MongoDB Vector Store."""
    chunks = chunk_transcript(transcript)
    if not chunks:
        return 0

    embeddings = await embed_texts(chunks)
    docs = [
        {
            "video_id": video_id,
            "chunk_index": idx,
            "text": text,
            "embedding": vector,
        }
        for idx, (text, vector) in enumerate(zip(chunks, embeddings))
    ]
    await save_video_chunks(video_id, docs)
    return len(docs)


async def retrieve_relevant_chunks(
    video_id: str,
    question: str,
    limit: int = 5,
) -> list[dict]:
    """Embed the user's question and retrieve top-k transcript chunks."""
    [query_vector] = await embed_texts([question])
    return await vector_search_chunks(
        video_id=video_id,
        query_embedding=query_vector,
        limit=limit,
    )
