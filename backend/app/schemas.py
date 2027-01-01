from __future__ import annotations

from typing import Any, Literal, Optional
from pydantic import BaseModel, Field, model_validator


class QuizSubmitRequest(BaseModel):
    question_id: int
    user_answer: Optional[str] = None
    self_grade: Optional[Literal["good", "hard", "again"]] = None
    spoken_transcript: Optional[str] = None
    dont_know: bool = False
    elapsed_ms: int = Field(default=0, ge=0)


class GateUnlockRequest(BaseModel):
    target: str
    target_type: Literal["web", "app", "game"] = "web"
    solved_question_ids: list[int] = Field(default_factory=list)
    duration_minutes: int = Field(default=15, ge=1, le=240)


class GateSkipRequest(BaseModel):
    target: str
    target_type: Literal["web", "app", "game"] = "web"
    reason: str = ""


class GameEventRequest(BaseModel):
    exe_name: str
    action: Literal["proceeded", "cancelled"]

    @model_validator(mode="before")
    @classmethod
    def _accept_exe_alias(cls, data: Any) -> Any:
        if isinstance(data, dict) and not data.get("exe_name") and data.get("exe"):
            copied = dict(data)
            copied["exe_name"] = copied["exe"]
            return copied
        return data


class MaterialCreateRequest(BaseModel):
    subject_code: str
    title: str
    source_type: str = "note"
    content: str


class GenerateBatchRequest(BaseModel):
    subject_code: str
    material_id: Optional[int] = None
    count: int = Field(default=5, ge=1, le=20)
    theme: Literal["vtuber_daily", "subculture_goods", "major_core", "self_grade"] = "vtuber_daily"
    language_part: Optional[Literal["vocab", "idiom", "proverb", "grammar", "particle", "conversation"]] = None


class SyncAttemptItem(BaseModel):
    question_id: int
    is_correct: bool
    is_dont_know: bool = False
    user_answer: Optional[str] = None
    self_grade: Optional[str] = None
    elapsed_ms: int = 0
    attempted_at: Optional[str] = None


class SyncSkipItem(BaseModel):
    target: str = "android_app"
    target_type: str = "app"
    reason: str = ""
    escalation_level: int = 1
    skipped_at: Optional[str] = None


class SyncUploadRequest(BaseModel):
    attempts: list[SyncAttemptItem] = Field(default_factory=list)
    skips: list[SyncSkipItem] = Field(default_factory=list)


class SettingsUpdateRequest(BaseModel):
    home_wifi_ssid: Optional[str] = None
    blocked_domains: Optional[list[str]] = None
    blocked_android_packages: Optional[list[str]] = None
    watched_game_exes: Optional[list[str]] = None
    unlock_minutes: Optional[int] = Field(default=None, ge=1, le=240)
    ollama_model: Optional[str] = None
    interest_tags: Optional[list[str]] = None
    # Allow arbitrary extra keys if passed in raw dict form later
    extra: Optional[dict[str, Any]] = None


class SttRecordStartRequest(BaseModel):
    lang: str = "en-US"
    max_seconds: int = Field(default=15, ge=1, le=30)
    silence_timeout_sec: float = Field(default=2.0, ge=0.8, le=10.0)


class SttTranscribeRequest(BaseModel):
    audio_base64: str
    filename: str = "mic.wav"
    lang: str = "en-US"


class TtsPrefetchItem(BaseModel):
    text: str = Field(..., min_length=1, max_length=300)
    lang: Literal["ja-JP", "en-US"] = "en-US"
    rate: float = Field(default=1.0, ge=0.6, le=1.5)
    format: Literal["mp3", "wav"] = "wav"


class TtsPrefetchRequest(BaseModel):
    items: list[TtsPrefetchItem] = Field(default_factory=list, max_length=40)
