from __future__ import annotations

import asyncio
import hashlib
import io
import re
import wave
from pathlib import Path
from typing import Literal

import av
import numpy as np

from .config import DATA_DIR

TTS_CACHE_DIR = DATA_DIR / "tts_cache"

VOICES_BY_LANG: dict[str, list[str]] = {
    "ja-JP": ["ja-JP-NanamiNeural", "ja-JP-KeitaNeural"],
    "en-US": ["en-US-AriaNeural", "en-US-ChristopherNeural", "en-US-JennyNeural"],
}

PER_VOICE_TIMEOUT_SEC = 4.5

_KEY_LOCKS: dict[str, asyncio.Lock] = {}
_KEY_LOCKS_GUARD = asyncio.Lock()


async def _get_key_lock(key: str) -> asyncio.Lock:
    async with _KEY_LOCKS_GUARD:
        lock = _KEY_LOCKS.get(key)
        if lock is None:
            lock = asyncio.Lock()
            _KEY_LOCKS[key] = lock
        return lock


def _atomic_write_bytes(target: Path, data: bytes) -> None:
    target.parent.mkdir(parents=True, exist_ok=True)
    tmp = target.with_suffix(target.suffix + f".tmp.{id(data)}")
    tmp.write_bytes(data)
    tmp.replace(target)


def sanitize_tts_text_for_lang(text: str, lang: str) -> str:
    """
    Clean TTS input while keeping pure Japanese/English (e.g. '切り抜き') identical so
    existing SHA-256 cache keys remain valid:
    - Strip control chars
    - For Japanese: strip redundant inline pure-hiragana furigana right after Kanji
      (e.g. '受注生産(じゅちゅうせいさん)' -> '受注生産'); if Korean Hangul is present,
      extract quoted text containing Japanese chars, else strip Hangul runs.
    - For English: if Korean Hangul is present, extract quoted text containing [A-Za-z]{2,},
      else strip Hangul runs.
    """
    cleaned = re.sub(r"[\x00-\x1f\x7f]+", " ", text or "").strip()
    if not cleaned:
        return ""

    low_lang = (lang or "").lower()
    has_hangul = bool(re.search(r"[\uac00-\ud7af\u3130-\u318f]", cleaned))

    if low_lang.startswith("ja"):
        # Remove inline pure-hiragana reading directly after kanji: 漢字(かんじ) -> 漢字
        cleaned = re.sub(
            r"([\u4e00-\u9fff々]+)\s*[\(（][\u3040-\u309fー\s]+[\)）]",
            r"\1",
            cleaned,
        )
        if has_hangul:
            quoted = re.findall(r"[「『\"']([^」』\"']+)[」』\"']", cleaned)
            jp_quotes = [q.strip() for q in quoted if re.search(r"[\u3040-\u30ff\u4e00-\u9fff]", q)]
            if jp_quotes:
                cleaned = jp_quotes[0]
            else:
                cleaned = re.sub(r"[\uac00-\ud7af\u3130-\u318f]+", " ", cleaned)
    elif low_lang.startswith("en"):
        if has_hangul:
            quoted = re.findall(r"[\"']([^\"']+)[\"']", cleaned)
            en_quotes = [q.strip() for q in quoted if re.search(r"[A-Za-z]{2,}", q)]
            if en_quotes:
                cleaned = en_quotes[0]
            else:
                cleaned = re.sub(r"[\uac00-\ud7af\u3130-\u318f]+", " ", cleaned)

    cleaned = re.sub(r"\s+", " ", cleaned).strip()
    return cleaned


def rate_to_edge_tts_str(rate: float) -> str:
    clamped = max(0.6, min(1.5, float(rate)))
    pct = int(round((clamped - 1.0) * 100.0))
    return f"{pct:+d}%"


def _cache_key(text: str, lang: str, rate_str: str) -> str:
    raw = f"{lang}|{rate_str}|{text}".encode("utf-8")
    return hashlib.sha256(raw).hexdigest()


def mp3_bytes_to_wav_24k(mp3_bytes: bytes) -> bytes:
    """Decode MP3 bytes via PyAV to standard 24kHz 16-bit mono PCM RIFF WAV."""
    samples_list: list[np.ndarray] = []
    with av.open(io.BytesIO(mp3_bytes)) as container:
        audio_stream = next((s for s in container.streams if s.type == "audio"), None)
        if audio_stream is None:
            raise RuntimeError("No audio stream found in MP3 bytes")
        resampler = av.AudioResampler(format="s16", layout="mono", rate=24000)
        for frame in container.decode(audio_stream):
            resampled_frames = resampler.resample(frame)
            for rf in resampled_frames:
                arr = rf.to_ndarray()
                samples_list.append(arr.reshape(-1))
        for rf in resampler.resample(None):
            arr = rf.to_ndarray()
            samples_list.append(arr.reshape(-1))

    if not samples_list:
        raise RuntimeError("Decoded MP3 produced zero audio samples")

    pcm = np.concatenate(samples_list).astype(np.int16)
    buf = io.BytesIO()
    with wave.open(buf, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(24000)
        wf.writeframes(pcm.tobytes())
    return buf.getvalue()


async def _stream_edge_voice(text: str, voice: str, rate_str: str) -> bytes:
    import edge_tts

    communicate = edge_tts.Communicate(text=text, voice=voice, rate=rate_str)
    chunks: list[bytes] = []
    async for chunk in communicate.stream():
        if chunk.get("type") == "audio":
            chunks.append(chunk["data"])
    return b"".join(chunks)


async def synthesize_tts(
    text: str,
    lang: str = "ja-JP",
    rate: float = 1.0,
    fmt: Literal["mp3", "wav"] = "mp3",
) -> tuple[bytes, str, bool]:
    """
    Synthesize (and atomically disk-cache) neural speech using edge-tts.
    Returns (audio_bytes, media_type, cache_hit).
    """
    TTS_CACHE_DIR.mkdir(parents=True, exist_ok=True)
    text = sanitize_tts_text_for_lang(text, lang)
    if not text:
        raise ValueError("TTS text is empty after sanitization")
    rate_str = rate_to_edge_tts_str(rate)
    key = _cache_key(text, lang, rate_str)
    mp3_path = TTS_CACHE_DIR / f"{key}.mp3"
    wav_path = TTS_CACHE_DIR / f"{key}.wav"

    # Fast path without lock
    if fmt == "wav" and wav_path.exists():
        return wav_path.read_bytes(), "audio/wav", True
    if fmt == "mp3" and mp3_path.exists():
        return mp3_path.read_bytes(), "audio/mpeg", True

    lock = await _get_key_lock(key)
    async with lock:
        # Re-check after acquiring per-key lock
        if fmt == "wav" and wav_path.exists():
            return wav_path.read_bytes(), "audio/wav", True
        if fmt == "mp3" and mp3_path.exists():
            return mp3_path.read_bytes(), "audio/mpeg", True

        if mp3_path.exists():
            mp3_bytes = mp3_path.read_bytes()
        else:
            voices = VOICES_BY_LANG.get(lang, VOICES_BY_LANG["en-US"])
            last_exc: Exception | None = None
            mp3_bytes = b""
            for voice in voices:
                try:
                    mp3_bytes = await asyncio.wait_for(
                        _stream_edge_voice(text, voice, rate_str),
                        timeout=PER_VOICE_TIMEOUT_SEC,
                    )
                    if mp3_bytes:
                        break
                except Exception as exc:
                    last_exc = exc
                    mp3_bytes = b""
            if not mp3_bytes:
                raise RuntimeError(str(last_exc or "Empty audio stream from edge-tts"))
            _atomic_write_bytes(mp3_path, mp3_bytes)

        if fmt == "wav":
            wav_bytes = mp3_bytes_to_wav_24k(mp3_bytes)
            _atomic_write_bytes(wav_path, wav_bytes)
            return wav_bytes, "audio/wav", False

        return mp3_bytes, "audio/mpeg", False


async def prewarm_tts_items(
    items: list[tuple[str, str, float]],
    concurrency: int = 4,
) -> dict[str, int]:
    """
    Synthesize and cache BOTH mp3 and 24kHz wav for each (text, lang, rate) tuple.
    """
    # Deduplicate while preserving order
    seen: set[tuple[str, str, str]] = set()
    unique: list[tuple[str, str, float]] = []
    for text, lang, rate in items:
        clean_text = (text or "").strip()
        if not clean_text:
            continue
        k = (clean_text, lang, rate_to_edge_tts_str(rate))
        if k not in seen:
            seen.add(k)
            unique.append((clean_text, lang, float(rate)))

    sem = asyncio.Semaphore(max(1, concurrency))
    warmed = 0
    cache_hits = 0
    failed = 0

    async def _one(text: str, lang: str, rate: float) -> None:
        nonlocal warmed, cache_hits, failed
        async with sem:
            try:
                _, _, hit_wav = await synthesize_tts(text=text, lang=lang, rate=rate, fmt="wav")
                if hit_wav:
                    cache_hits += 1
                else:
                    warmed += 1
            except Exception:
                failed += 1

    await asyncio.gather(*(_one(t, l, r) for t, l, r in unique))
    return {"total": len(unique), "warmed": warmed, "cache_hits": cache_hits, "failed": failed}
