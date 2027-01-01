from __future__ import annotations

import json
import re
from abc import ABC, abstractmethod
from typing import Any, Optional

import httpx

from .config import DEFAULT_OLLAMA_MODEL, OLLAMA_BASE_URL


class LLMProvider(ABC):
    """Abstract interface for pluggable LLM question generators."""

    @abstractmethod
    async def is_available(self) -> bool:
        raise NotImplementedError

    @abstractmethod
    async def generate_questions(
        self,
        subject_code: str,
        count: int,
        theme: str,
        material_text: Optional[str] = None,
    ) -> list[dict[str, Any]]:
        raise NotImplementedError


def _strip_thinking_blocks(raw_text: str) -> str:
    """Strip <think>...</think> reasoning blocks emitted by qwen3:* / gemma4:* thinking models."""
    text = (raw_text or "").strip()
    # Remove closed <think>...</think> blocks
    text = re.sub(r"<think>.*?</think>", "", text, flags=re.DOTALL | re.IGNORECASE).strip()
    # If an unclosed leading <think> block precedes a JSON payload, discard it up to the first { or [
    if re.search(r"<think>", text, flags=re.IGNORECASE):
        m = re.search(r"[\[{]", text)
        if m:
            text = text[m.start() :].strip()
    return text


def _extract_json_array(raw_text: str) -> list[dict[str, Any]]:
    text = _strip_thinking_blocks(raw_text)
    # Strip markdown code fences if present
    fence_match = re.search(r"```(?:json)?\s*(.*?)\s*```", text, re.DOTALL)
    if fence_match:
        text = fence_match.group(1).strip()

    try:
        parsed = json.loads(text)
    except json.JSONDecodeError:
        start = text.find("[")
        end = text.rfind("]")
        if start == -1 or end == -1 or end <= start:
            # Try parsing a wrapped JSON object if present
            obj_start = text.find("{")
            obj_end = text.rfind("}")
            if obj_start == -1 or obj_end == -1 or obj_end <= obj_start:
                return []
            try:
                parsed = json.loads(text[obj_start : obj_end + 1])
            except json.JSONDecodeError:
                return []
        else:
            try:
                parsed = json.loads(text[start : end + 1])
            except json.JSONDecodeError:
                return []

    if isinstance(parsed, list):
        return [item for item in parsed if isinstance(item, dict)]
    if isinstance(parsed, dict):
        for key in ("questions", "concepts", "items", "candidates"):
            val = parsed.get(key)
            if isinstance(val, list):
                return [item for item in val if isinstance(item, dict)]
        for val in parsed.values():
            if isinstance(val, list):
                return [item for item in val if isinstance(item, dict)]
    return []


class OllamaProvider(LLMProvider):
    """Local PC-only Ollama provider. Always sets keep_alive=0 to free GPU VRAM immediately."""

    def __init__(self, base_url: str = OLLAMA_BASE_URL, model: str = DEFAULT_OLLAMA_MODEL) -> None:
        self.base_url = base_url.rstrip("/")
        self.model = model

    async def is_available(self) -> bool:
        try:
            async with httpx.AsyncClient(timeout=2.0) as client:
                resp = await client.get(f"{self.base_url}/api/tags")
                return resp.status_code == 200
        except Exception:
            return False

    async def list_models(self) -> tuple[bool, list[str]]:
        try:
            async with httpx.AsyncClient(timeout=2.0) as client:
                resp = await client.get(f"{self.base_url}/api/tags")
                if resp.status_code != 200:
                    return False, []
                data = resp.json()
                models = [
                    str(m.get("name"))
                    for m in data.get("models", [])
                    if isinstance(m, dict) and m.get("name")
                ]
                return True, models
        except Exception:
            return False, []

    async def generate_questions(
        self,
        subject_code: str,
        count: int,
        theme: str,
        material_text: Optional[str] = None,
    ) -> list[dict[str, Any]]:
        theme_desc = {
            "vtuber_daily": "Hololive/VTuber livestream, kirinuki clips, fan chat, and natural daily conversation",
            "subculture_goods": "merchandise, mail-order (通販), made-to-order (受注生産), shipping, and subculture events",
            "major_core": "core undergraduate concepts in Computer Science or Physics",
            "self_grade": "conceptual or derivation flashcards for self-grading (include self_grade_solution)",
        }.get(theme, theme)

        material_block = f"\nReference study material:\n{material_text[:3000]}\n" if material_text else ""

        system_prompt = (
            "You are a quiz generator for a Korean learner studying Japanese, English, CS, and Physics. "
            "Respond ONLY with a valid JSON array of question objects. No markdown prose outside JSON."
        )
        user_prompt = f"""Generate {count} high-quality quiz questions.
Subject: {subject_code}
Theme: {theme_desc}
{material_block}
Each JSON object must have:
- question_type: one of "mcq", "word_blocks", "short_answer", "listening", "speaking", "self_grade"
- prompt: Korean question instruction
- furigana_prompt: hiragana reading string ONLY for Japanese speaking/listening grading (NEVER set it on word_blocks or reading-MCQ questions to avoid spoiling the answer), else null
- hint: concise, helpful NON-SPOILER Korean hint clue (never reveal the exact answer)
- tts_text: clean Japanese or English sentence for TTS if language item, else null
- tts_lang: "ja-JP" or "en-US" or null
- choices: list of 4 strings for "mcq", else null
- word_blocks: list of 7-9 shuffled string tokens including 2-3 plausible distractor tokens for "word_blocks", else null
- word_block_readings: object mapping kanji word_blocks tokens to hiragana readings for Japanese word_blocks (e.g. {{"切り抜き、": "きりぬき、"}}), else null
- answer: exact correct answer string
- explanation: concise Korean explanation
- difficulty: integer 1..3
- tags: list of short strings
- is_self_graded: boolean (true only for "self_grade")
- self_grade_solution: derivation/solution string if self_grade else null
"""
        payload = {
            "model": self.model,
            "stream": False,
            "keep_alive": 0,  # CRITICAL: immediately release GPU VRAM after batch generation
            "messages": [
                {"role": "system", "content": system_prompt},
                {"role": "user", "content": user_prompt},
            ],
            "options": {"temperature": 0.4},
        }
        async with httpx.AsyncClient(timeout=120.0) as client:
            resp = await client.post(f"{self.base_url}/api/chat", json=payload)
            resp.raise_for_status()
            data = resp.json()

        content = data.get("message", {}).get("content", "")
        return _extract_json_array(content)

    async def _post_chat(self, payload: dict[str, Any], timeout: float = 90.0) -> dict[str, Any]:
        """POST /api/chat with think=False for low latency; retry once without think on HTTP 400."""
        async with httpx.AsyncClient(timeout=timeout) as client:
            resp = await client.post(f"{self.base_url}/api/chat", json=payload)
            if resp.status_code == 400 and "think" in payload and "think" in resp.text.lower():
                fallback_payload = dict(payload)
                fallback_payload.pop("think", None)
                resp = await client.post(f"{self.base_url}/api/chat", json=fallback_payload)
            resp.raise_for_status()
            return resp.json()

    async def unload_model(self) -> None:
        """Explicitly unload model weights to free GPU VRAM immediately after a batch."""
        try:
            async with httpx.AsyncClient(timeout=5.0) as client:
                await client.post(
                    f"{self.base_url}/api/chat",
                    json={"model": self.model, "messages": [], "keep_alive": 0},
                )
        except Exception:
            pass

    async def extract_candidate_concepts(
        self,
        subject_code: str,
        count: int,
        theme: str,
        material_text: Optional[str] = None,
        keep_alive: Any = "2m",
        language_part: Optional[str] = None,
    ) -> list[dict[str, str]]:
        """Stage A: Propose concrete target concepts/terms for programmatic multi-source lookup."""
        target = count + 2
        material_block = f"\nReference study material:\n{material_text[:3000]}\n" if material_text else ""
        part_line = f"\nLanguage theory part: {language_part}" if language_part else ""
        system_prompt = (
            "You extract concrete, verifiable textbook or dictionary concepts for quiz generation. "
            "Respond ONLY with a valid JSON array."
        )
        user_prompt = f"""Propose {target} concrete, well-established concepts/terms to verify against public reference APIs.
Subject: {subject_code}
Theme: {theme}{part_line}
{material_block}
Rules:
- query_en: concise 1-2 word canonical encyclopedic/dictionary headword (e.g. "Deadlock", "TLB", "Qubit", "Faraday's law", "Pre-order") — NEVER a 4-6 word sentence.
- query_local: for Japanese, a single pure Japanese word/kanji term with NO Korean Hangul; for English/CS/Physics, same concise term or Korean equivalent.
- concept_focus: short Korean label describing what the quiz should test.

Each JSON object must have:
- query_en
- query_local
- concept_focus
"""
        payload = {
            "model": self.model,
            "stream": False,
            "think": False,
            "keep_alive": keep_alive,
            "messages": [
                {"role": "system", "content": system_prompt},
                {"role": "user", "content": user_prompt},
            ],
            "options": {"temperature": 0.25, "num_predict": 900},
        }
        data = await self._post_chat(payload, timeout=90.0)

        items = _extract_json_array(data.get("message", {}).get("content", ""))
        result: list[dict[str, str]] = []
        for item in items:
            q_en = str(item.get("query_en") or "").strip()
            if not q_en:
                continue
            result.append(
                {
                    "query_en": q_en,
                    "query_local": str(item.get("query_local") or q_en).strip(),
                    "concept_focus": str(item.get("concept_focus") or q_en).strip(),
                }
            )
        return result

    async def generate_grounded_question(
        self,
        subject_code: str,
        theme: str,
        concept_focus: str,
        sources: list[dict[str, str]],
        keep_alive: Any = "2m",
        language_part: Optional[str] = None,
    ) -> Optional[dict[str, Any]]:
        """Stage B: Generate ONE strictly grounded question citing >= 3 provided source indices."""
        source_lines = []
        for idx, src in enumerate(sources):
            source_lines.append(
                f"[{idx}] provider={src['provider']} | title={src['title']} | snippet={src['snippet']}"
            )
        sources_block = "\n".join(source_lines)
        part_line = f"\nLanguage Part: {language_part}" if language_part else ""

        system_prompt = (
            "You are a strict fact-grounded quiz author. You MUST ONLY use facts where at least 3 of the "
            "provided sources agree. NEVER invent URLs or outside facts. NEVER write meta-questions "
            "referencing the provided sources. Respond ONLY with a single JSON object."
        )
        user_prompt = f"""Create 1 verified standalone quiz question for:
Subject: {subject_code}
Theme: {theme}{part_line}
Concept: {concept_focus}

Retrieved Authoritative Sources:
{sources_block}

Strict Rules:
- prompt: MUST be a standalone exam/study question. FORBIDDEN to mention "제공된 자료", "[0]", "위 출처", or "본문".
- agreed_source_indices: MUST list at least 3 (>= 3) distinct integer source indices from the sources above.
- is_self_graded: MUST be true ONLY when question_type == "self_grade" (MUST be false for "mcq", "word_blocks", "short_answer", "listening", "speaking").
- For Japanese and English: NEVER emit "short_answer" or open-text "listening" without choices/word_blocks! ONLY emit "mcq", "word_blocks", "listening" with Korean "choices" OR Korean "word_blocks", or "speaking".

Return a JSON object with:
- question_type: "mcq" | "word_blocks" | "short_answer" | "listening" | "speaking" | "self_grade"
- prompt: Korean question instruction
- furigana_prompt: hiragana reading ONLY for Japanese listening/speaking, else null
- hint: concise NON-SPOILER Korean hint
- tts_text: sentence for TTS if language item, else null
- tts_lang: "ja-JP" or "en-US" or null
- choices: list of 4 strings for "mcq" (must contain exact answer), else null
- word_blocks: list of 7-9 shuffled string tokens including 2-3 plausible distractor tokens for "word_blocks", else null
- word_block_readings: object mapping kanji blocks to hiragana if Japanese word_blocks, else null
- answer: exact correct answer string
- explanation: concise Korean explanation grounded ONLY in the sources above
- consensus_note: 1-2 Korean sentences summarizing how the cited sources agree
- agreed_source_indices: array of at least 3 distinct integer indices from the sources above that support the answer
- difficulty: integer 1..3
- tags: list of short strings
- is_self_graded: boolean (true ONLY for "self_grade")
- self_grade_solution: derivation/solution if self_grade else null
"""
        payload = {
            "model": self.model,
            "stream": False,
            "think": False,
            "keep_alive": keep_alive,
            "messages": [
                {"role": "system", "content": system_prompt},
                {"role": "user", "content": user_prompt},
            ],
            "options": {"temperature": 0.25, "num_predict": 900},
        }
        data = await self._post_chat(payload, timeout=90.0)

        raw = _strip_thinking_blocks(data.get("message", {}).get("content", ""))
        fence_match = re.search(r"```(?:json)?\s*(.*?)\s*```", raw, re.DOTALL)
        if fence_match:
            raw = fence_match.group(1).strip()
        try:
            parsed = json.loads(raw)
        except json.JSONDecodeError:
            arr = _extract_json_array(raw)
            parsed = arr[0] if arr else None
        if isinstance(parsed, dict):
            return parsed
        return None
