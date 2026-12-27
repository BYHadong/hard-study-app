from __future__ import annotations

from typing import Any, Literal, Optional
from pydantic import BaseModel, Field


class QuizSubmitRequest(BaseModel):
    question_id: int
    user_answer: Optional[str] = None
    self_grade: Optional[Literal["good", "hard", "again"]] = None
    spoken_transcript: Optional[str] = None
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


class SyncAttemptItem(BaseModel):
    question_id: int
    is_correct: bool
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
    max_seconds: int = Field(default=12, ge=1, le=30)


class SttTranscribeRequest(BaseModel):
    audio_base64: str
    filename: str = "mic.wav"
    lang: str = "en-US"
