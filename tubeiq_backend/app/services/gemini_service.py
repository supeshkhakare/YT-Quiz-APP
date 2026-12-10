import asyncio
from google import genai
from google.genai import types

from app.core.config import get_settings
from app.models.schemas import GeminiStudyPackage


def _generate_study_package_sync(transcript: str) -> GeminiStudyPackage:
    settings = get_settings()
    if not settings.gemini_api_key:
        raise RuntimeError("GEMINI_API_KEY is not configured.")

    client = genai.Client(api_key=settings.gemini_api_key)

    prompt = (
        "You are an expert educational assistant. Analyze the following YouTube video "
        "transcript and produce:\n"
        "1. A well-structured study summary (title, concise overview, 3-7 key takeaways, "
        "and organized topic sections with bullet points).\n"
        "2. Exactly 10 challenging, accurate multiple-choice questions grounded strictly "
        "in the transcript, each with 4 options, the 0-based correctIndex, and a short explanation.\n\n"
        f"Transcript:\n{transcript}"
    )

    response = client.models.generate_content(
        model=settings.gemini_model,
        contents=prompt,
        config=types.GenerateContentConfig(
            response_mime_type="application/json",
            response_json_schema=GeminiStudyPackage.model_json_schema(),
            temperature=0.3,
        ),
    )

    if not response.text:
        raise RuntimeError("Gemini returned an empty response.")

    return GeminiStudyPackage.model_validate_json(response.text)


async def generate_study_package(transcript: str) -> GeminiStudyPackage:
    """Generate 10 MCQs and a structured summary in a single Gemini Flash-Lite call."""
    return await asyncio.to_thread(_generate_study_package_sync, transcript)


def _answer_doubt_sync(question: str, context_chunks: list[str]) -> str:
    settings = get_settings()
    if not settings.gemini_api_key:
        raise RuntimeError("GEMINI_API_KEY is not configured.")

    client = genai.Client(api_key=settings.gemini_api_key)
    context_block = "\n\n---\n\n".join(context_chunks)

    prompt = (
        "You are TubeIQ's AI Doubt-Solving Assistant. Answer the student's question "
        "using ONLY the provided video transcript excerpts. If the transcript excerpts do not "
        "contain enough information to answer, clearly state what is missing instead of guessing.\n\n"
        f"Transcript Excerpts:\n{context_block}\n\n"
        f"Student Question: {question}"
    )

    response = client.models.generate_content(
        model=settings.gemini_model,
        contents=prompt,
        config=types.GenerateContentConfig(temperature=0.2),
    )

    if not response.text:
        raise RuntimeError("Gemini returned an empty answer.")
    return response.text.strip()


async def answer_doubt(question: str, context_chunks: list[str]) -> str:
    """Generate a RAG-grounded answer using Gemini Flash-Lite."""
    return await asyncio.to_thread(_answer_doubt_sync, question, context_chunks)
