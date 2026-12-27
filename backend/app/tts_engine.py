from __future__ import annotations

import hashlib
import io
import wave
from pathlib import Path
from typing import Literal

import av
import numpy as np

from .config import DATA_DIR

TTS_CACHE_DIR = DATA_DIR / "tts_cache"

VOICES_BY_LANG: dict[str, list[str]] = {
    "ja-JP": ["ja-JP-NanamiNeural"],
    "en-US": ["en-US-AndrewMultilingualNeural", "en-US-AriaNeural"],
}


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


async def synthesize_tts(
    text: str,
    lang: str = "ja-JP",
    rate: float = 1.0,
    fmt: Literal["mp3", "wav"] = "mp3",
) -> tuple[bytes, str, bool]:
    """
    Synthesize (and disk-cache) neural speech using edge-tts.
    Returns (audio_bytes, media_type, cache_hit).
    """
    TTS_CACHE_DIR.mkdir(parents=True, exist_ok=True)
    rate_str = rate_to_edge_tts_str(rate)
    key = _cache_key(text, lang, rate_str)
    mp3_path = TTS_CACHE_DIR / f"{key}.mp3"
    wav_path = TTS_CACHE_DIR / f"{key}.wav"

    if fmt == "wav" and wav_path.exists():
        return wav_path.read_bytes(), "audio/wav", True
    if fmt == "mp3" and mp3_path.exists():
        return mp3_path.read_bytes(), "audio/mpeg", True

    # Ensure MP3 exists (cached or freshly synthesized)
    if mp3_path.exists():
        mp3_bytes = mp3_path.read_bytes()
    else:
        import edge_tts

        voices = VOICES_BY_LANG.get(lang, VOICES_BY_LANG["en-US"])
        last_exc: Exception | None = None
        mp3_bytes = b""
        for voice in voices:
            try:
                communicate = edge_tts.Communicate(text=text, voice=voice, rate=rate_str)
                chunks: list[bytes] = []
                async for chunk in communicate.stream():
                    if chunk.get("type") == "audio":
                        chunks.append(chunk["data"])
                mp3_bytes = b"".join(chunks)
                if mp3_bytes:
                    break
            except Exception as exc:
                last_exc = exc
                mp3_bytes = b""
        if not mp3_bytes:
            raise RuntimeError(str(last_exc or "Empty audio stream from edge-tts"))
        mp3_path.write_bytes(mp3_bytes)

    if fmt == "wav":
        wav_bytes = mp3_bytes_to_wav_24k(mp3_bytes)
        wav_path.write_bytes(wav_bytes)
        return wav_bytes, "audio/wav", False

    return mp3_bytes, "audio/mpeg", False
