from pydantic import BaseModel, Field


class ProcessVideoRequest(BaseModel):
    """Request payload for processing a YouTube video."""

    video_url: str = Field(..., min_length=5, description="Full YouTube URL or 11-char video ID.")


class QuizQuestion(BaseModel):
    """Single multiple-choice question."""

    question: str = Field(..., description="Clear question grounded in the video transcript.")
    options: list[str] = Field(..., min_length=4, max_length=4, description="Exactly 4 answer choices.")
    correctIndex: int = Field(..., ge=0, le=3, description="Zero-based index (0-3) of the correct option.")
    explanation: str = Field(..., description="Brief explanation of why the answer is correct.")


class SummarySection(BaseModel):
    """Structured section for PDF and in-app reading."""

    heading: str = Field(..., description="Section heading.")
    points: list[str] = Field(..., min_length=1, description="Key points in this section.")


class VideoSummary(BaseModel):
    """Structured summary used for UI display and PDF generation."""

    title: str = Field(..., description="Concise topic title for the video.")
    overview: str = Field(..., description="2-3 sentence executive summary of the video.")
    key_takeaways: list[str] = Field(..., min_length=3, max_length=7, description="Top takeaways.")
    sections: list[SummarySection] = Field(..., min_length=1, description="Detailed topic breakdown.")


class GeminiStudyPackage(BaseModel):
    """Structured output returned by the single Gemini Flash-Lite call."""

    summary: VideoSummary
    quiz: list[QuizQuestion] = Field(..., min_length=10, max_length=10, description="Exactly 10 MCQs.")


class ProcessVideoResponse(BaseModel):
    """API response returned to the Flutter client."""

    video_id: str
    cached: bool = False
    summary: VideoSummary
    quiz: list[QuizQuestion]


class DoubtRequest(BaseModel):
    """Request payload for RAG-grounded doubt solving."""

    video_id: str = Field(..., min_length=5, description="YouTube video ID or URL.")
    question: str = Field(..., min_length=2, description="User's doubt or question about the video.")


class DoubtResponse(BaseModel):
    """RAG-grounded answer returned to the Flutter client."""

    video_id: str
    question: str
    answer: str
    sources: list[str] = Field(default_factory=list, description="Relevant transcript excerpts used.")
