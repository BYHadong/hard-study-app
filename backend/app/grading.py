from __future__ import annotations

import re
import unicodedata
from datetime import datetime, timedelta, timezone
from difflib import SequenceMatcher
from typing import Optional

from .config import SPEAKING_SIMILARITY_THRESHOLD


def katakana_to_hiragana(text: str) -> str:
    """Convert full-width Katakana characters (U+30A1..U+30F6) to Hiragana."""
    result: list[str] = []
    for ch in text:
        code = ord(ch)
        if 0x30A1 <= code <= 0x30F6:
            result.append(chr(code - 0x60))
        else:
            result.append(ch)
    return "".join(result)


def normalize_text(text: str) -> str:
    """Normalize punctuation, whitespace, case, width, and Katakana->Hiragana."""
    if not text:
        return ""
    # NFKC normalizes full-width ASCII/spaces/symbols to standard forms
    normalized = unicodedata.normalize("NFKC", text)
    normalized = normalized.lower()
    normalized = katakana_to_hiragana(normalized)
    # Remove punctuation, symbols, and whitespace (keep letters, numbers, CJK, kana, hangul)
    cleaned_chars: list[str] = []
    for ch in normalized:
        cat = unicodedata.category(ch)
        # Keep Letter (L*), Number (N*)
        if cat[0] in ("L", "N"):
            cleaned_chars.append(ch)
    return "".join(cleaned_chars)


def compute_similarity(user_text: str, target_text: str) -> float:
    """Return similarity ratio in [0.0, 1.0] between two normalized strings."""
    a = normalize_text(user_text)
    b = normalize_text(target_text)
    if not a and not b:
        return 1.0
    if not a or not b:
        return 0.0
    if a == b:
        return 1.0
    return SequenceMatcher(None, a, b).ratio()


def grade_answer(
    question_type: str,
    answer: str,
    furigana_prompt: Optional[str],
    user_answer: Optional[str],
    self_grade: Optional[str],
    spoken_transcript: Optional[str],
) -> tuple[bool, float]:
    """Return (is_correct, similarity_score)."""
    if question_type == "self_grade":
        grade = (self_grade or "").strip().lower()
        if grade == "good":
            return True, 1.0
        if grade == "hard":
            return True, 0.75
        return False, 0.0

    raw_input = (
        spoken_transcript
        if question_type == "speaking" and spoken_transcript is not None
        else (user_answer or "")
    )
    if question_type == "speaking" and not raw_input and user_answer:
        raw_input = user_answer

    # MCQ: exact normalized match against answer
    if question_type == "mcq":
        score = compute_similarity(raw_input, answer)
        return normalize_text(raw_input) == normalize_text(answer) and bool(normalize_text(raw_input)), round(score, 4)

    # Speaking / word_blocks / short_answer / listening:
    # Compare against both answer and furigana_prompt (when present)
    candidates = [answer]
    if furigana_prompt:
        candidates.append(furigana_prompt)
    # Also support slash-separated acceptable synonyms in short_answer if present
    if question_type in ("short_answer", "listening") and "/" in answer:
        for part in answer.split("/"):
            part = part.strip()
            if part:
                candidates.append(part)

    best_score = max(compute_similarity(raw_input, c) for c in candidates)
    best_score = round(best_score, 4)

    if question_type == "speaking":
        return best_score >= SPEAKING_SIMILARITY_THRESHOLD, best_score

    if question_type == "word_blocks":
        return best_score >= 0.92 or normalize_text(raw_input) in {normalize_text(c) for c in candidates if normalize_text(c)}, best_score

    # short_answer / listening: allow minor kana/punctuation/typo tolerance
    return best_score >= 0.85, best_score


def update_sm2(
    ease_factor: float,
    interval_days: float,
    repetitions: int,
    wrong_count: int,
    is_correct: bool,
    self_grade: Optional[str] = None,
    now: Optional[datetime] = None,
    dont_know_count: int = 0,
    is_dont_know: bool = False,
) -> tuple[float, float, int, int, int, str]:
    """Compute next SM-2 scheduling state and ISO UTC next_review_at."""
    if now is None:
        now = datetime.now(timezone.utc)

    if is_dont_know:
        quality = 1
        new_reps = 0
        new_interval = 1.0
        new_wrong = wrong_count  # NEVER penalize wrong_count for dont_know
        new_dont_know = dont_know_count + 1
    else:
        new_dont_know = dont_know_count
        # Map outcome to SM-2 quality (0..5)
        if self_grade == "again":
            quality = 1
        elif self_grade == "hard":
            quality = 3
        elif self_grade == "good":
            quality = 5
        else:
            quality = 4 if is_correct else 1

        if quality < 3:
            new_reps = 0
            new_interval = 1.0
            new_wrong = wrong_count + 1
        else:
            new_wrong = wrong_count
            if repetitions == 0:
                new_interval = 1.0
            elif repetitions == 1:
                new_interval = 6.0
            else:
                factor = ease_factor if self_grade != "hard" else max(1.2, ease_factor * 0.8)
                new_interval = max(1.0, round(interval_days * factor, 2))
            new_reps = repetitions + 1

    new_ef = ease_factor + (0.1 - (5 - quality) * (0.08 + (5 - quality) * 0.02))
    new_ef = round(max(1.3, new_ef), 4)

    next_review = now + timedelta(days=new_interval if quality >= 3 else 0.5)
    return new_ef, new_interval, new_reps, new_wrong, new_dont_know, next_review.isoformat()


def format_history_reminder(
    previous_attempts: int,
    previous_wrong_count: int,
    last_attempted_at: Optional[str],
    now: Optional[datetime] = None,
    previous_dont_know_count: int = 0,
) -> dict[str, object]:
    if now is None:
        now = datetime.now(timezone.utc)

    if previous_attempts == 0 or not last_attempted_at:
        return {
            "previous_attempts": 0,
            "previous_wrong_count": 0,
            "previous_dont_know_count": 0,
            "last_attempted_at": None,
            "days_since_last": None,
            "message": "처음 풀어본 문제입니다.",
        }

    try:
        last_dt = datetime.fromisoformat(last_attempted_at.replace("Z", "+00:00"))
        if last_dt.tzinfo is None:
            last_dt = last_dt.replace(tzinfo=timezone.utc)
    except ValueError:
        last_dt = now

    days_since = max(0, (now.date() - last_dt.date()).days)
    date_label = last_dt.strftime("%Y-%m-%d")

    when_str = "오늘" if days_since == 0 else f"{days_since}일 전({date_label})"
    if previous_wrong_count > 0 and previous_dont_know_count > 0:
        msg = f"{when_str}에도 봤고, 이전 {previous_wrong_count}번 오답 · {previous_dont_know_count}번 '모르겠음'으로 넘겼던 문제입니다!"
    elif previous_dont_know_count > 0:
        msg = f"{when_str}에 '모르겠음'({previous_dont_know_count}회)으로 복습장에 등록했던 문제입니다!"
    elif previous_wrong_count > 0:
        msg = f"{when_str}에도 풀었고, 이전에 총 {previous_wrong_count}번 틀렸던 문제입니다!"
    else:
        msg = f"{when_str}에도 풀었고, 이전 {previous_attempts}번 모두 맞혔던 문제입니다."

    return {
        "previous_attempts": previous_attempts,
        "previous_wrong_count": previous_wrong_count,
        "previous_dont_know_count": previous_dont_know_count,
        "last_attempted_at": last_attempted_at,
        "days_since_last": days_since,
        "message": msg,
    }


def parse_iso(dt_str: Optional[str]) -> Optional[datetime]:
    if not dt_str:
        return None
    try:
        dt = datetime.fromisoformat(dt_str.replace("Z", "+00:00"))
        if dt.tzinfo is None:
            dt = dt.replace(tzinfo=timezone.utc)
        return dt
    except ValueError:
        return None


def strip_ruby_tags(text: str) -> str:
    return re.sub(r"<[^>]+>", "", text).strip()
