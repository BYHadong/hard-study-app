from __future__ import annotations

import base64
import io
import re
import threading
import time
from typing import Any, Optional

import av
import numpy as np

ENGINE_NAME = "faster-whisper-small"
SAMPLE_RATE = 16000

_model_lock = threading.Lock()
_whisper_model: Any = None

_rec_lock = threading.Lock()
_rec_state: dict[str, Any] = {
    "active": False,
    "stream": None,
    "chunks": [],
    "lang": "en-US",
    "started_at": 0.0,
    "max_seconds": 12.0,
}


def get_whisper_model():
    global _whisper_model
    if _whisper_model is not None:
        return _whisper_model
    with _model_lock:
        if _whisper_model is None:
            from faster_whisper import WhisperModel

            _whisper_model = WhisperModel(
                "small",
                device="cpu",
                compute_type="int8",
                cpu_threads=8,
            )
    return _whisper_model


def is_model_loaded() -> bool:
    return _whisper_model is not None


def get_default_input_device_name() -> Optional[str]:
    try:
        import sounddevice as sd

        info = sd.query_devices(kind="input")
        if isinstance(info, dict):
            return str(info.get("name") or "") or None
    except Exception:
        return None
    return None


def decode_audio_to_pcm_16k(raw_bytes: bytes) -> np.ndarray:
    """Decode WAV, MP3, WebM/Opus, M4A, OGG bytes into mono float32 PCM @ 16 kHz."""
    chunks: list[np.ndarray] = []
    with av.open(io.BytesIO(raw_bytes)) as container:
        audio_stream = next((s for s in container.streams if s.type == "audio"), None)
        if audio_stream is None:
            raise RuntimeError("No audio stream found in uploaded file")
        resampler = av.AudioResampler(format="fltp", layout="mono", rate=SAMPLE_RATE)
        for frame in container.decode(audio_stream):
            for rf in resampler.resample(frame):
                chunks.append(rf.to_ndarray().reshape(-1))
        for rf in resampler.resample(None):
            chunks.append(rf.to_ndarray().reshape(-1))

    if not chunks:
        return np.zeros(0, dtype=np.float32)
    return np.concatenate(chunks).astype(np.float32)


def preprocess_pcm_16k(pcm: np.ndarray) -> tuple[np.ndarray, float, bool]:
    """
    Enhance laptop mic signal:
    1. Remove DC offset
    2. First-order high-pass filter (~80 Hz) to cut fan rumble
    3. Compute 98th percentile peak level & flag low volume
    4. Auto-gain boost toward 0.85 target (capped at 16x / +24 dB)
    Returns (processed_pcm, mic_level, low_volume_warning).
    """
    if pcm.size == 0:
        return pcm.astype(np.float32), 0.0, True

    x = pcm.astype(np.float32)
    x = x - float(np.mean(x))

    # First-order high-pass filter: y[n] = x[n] - x[n-1] + 0.96 * y[n-1]
    y = np.empty_like(x)
    prev_x = 0.0
    prev_y = 0.0
    for i in range(x.size):
        xi = float(x[i])
        yi = xi - prev_x + 0.96 * prev_y
        y[i] = yi
        prev_x = xi
        prev_y = yi

    peak = float(np.percentile(np.abs(y), 98))
    low_volume_warning = peak < 0.035

    if 0.004 <= peak < 0.75:
        gain = min(16.0, 0.85 / peak)
        y = y * gain

    y = np.clip(y, -1.0, 1.0).astype(np.float32)
    return y, round(peak, 5), low_volume_warning


def sanitize_transcript_for_lang(text: str, lang: str) -> str:
    cleaned = re.sub(r"\s+", " ", (text or "")).strip()
    if lang.lower().startswith("en"):
        # NEVER allow stray CJK / Hiragana / Katakana / Hangul in English mode
        cleaned = re.sub(r"[\u3040-\u30ff\u3400-\u4dbf\u4e00-\u9fff\uac00-\ud7af]+", "", cleaned)
        cleaned = re.sub(r"\s+", " ", cleaned).strip()
    return cleaned


def transcribe_pcm(pcm_raw: np.ndarray, lang: str) -> dict[str, Any]:
    """Run laptop mic preprocessing + language-locked faster-whisper small transcription."""
    duration_sec = round(float(pcm_raw.size) / SAMPLE_RATE, 2) if pcm_raw.size else 0.0
    pcm, mic_level, low_volume_warning = preprocess_pcm_16k(pcm_raw)

    if pcm.size < int(SAMPLE_RATE * 0.15):
        return {
            "ok": True,
            "transcript": "",
            "lang": lang,
            "engine": ENGINE_NAME,
            "duration_sec": duration_sec,
            "mic_level": mic_level,
            "low_volume_warning": True,
        }

    is_en = lang.lower().startswith("en")
    whisper_lang = "en" if is_en else "ja"
    initial_prompt = (
        "Spoken English practice sentence."
        if is_en
        else "日本語の発音・会話練習です。"
    )

    model = get_whisper_model()
    segments, _ = model.transcribe(
        pcm,
        language=whisper_lang,
        task="transcribe",
        vad_filter=True,
        vad_parameters={"min_silence_duration_ms": 300, "speech_pad_ms": 250},
        beam_size=5,
        temperature=0.0,
        condition_on_previous_text=False,
        initial_prompt=initial_prompt,
    )
    raw_text = " ".join(seg.text.strip() for seg in segments if seg.text and seg.text.strip())
    transcript = sanitize_transcript_for_lang(raw_text, lang)

    return {
        "ok": True,
        "transcript": transcript,
        "lang": lang,
        "engine": ENGINE_NAME,
        "duration_sec": duration_sec,
        "mic_level": mic_level,
        "low_volume_warning": low_volume_warning,
    }


def transcribe_audio_base64(audio_base64: str, lang: str) -> dict[str, Any]:
    payload = audio_base64.strip()
    if "," in payload and payload.startswith("data:"):
        payload = payload.split(",", 1)[1]
    raw_bytes = base64.b64decode(payload)
    pcm = decode_audio_to_pcm_16k(raw_bytes)
    return transcribe_pcm(pcm, lang)


def start_mic_recording(lang: str = "en-US", max_seconds: int = 12) -> dict[str, Any]:
    import sounddevice as sd

    stop_mic_stream_only()
    max_sec = max(1.0, min(30.0, float(max_seconds)))

    def _callback(indata, frames, time_info, status):
        with _rec_lock:
            if not _rec_state["active"]:
                return
            if time.monotonic() - _rec_state["started_at"] >= _rec_state["max_seconds"]:
                _rec_state["active"] = False
                return
            _rec_state["chunks"].append(indata[:, 0].copy())

    with _rec_lock:
        _rec_state["chunks"] = []
        _rec_state["lang"] = lang
        _rec_state["max_seconds"] = max_sec
        _rec_state["started_at"] = time.monotonic()
        _rec_state["active"] = True
        stream = sd.InputStream(
            samplerate=SAMPLE_RATE,
            channels=1,
            dtype="float32",
            callback=_callback,
        )
        stream.start()
        _rec_state["stream"] = stream

    return {
        "ok": True,
        "recording": True,
        "lang": lang,
        "max_seconds": int(max_sec),
        "default_input_device": get_default_input_device_name(),
    }


def stop_mic_stream_only() -> tuple[np.ndarray, str]:
    with _rec_lock:
        _rec_state["active"] = False
        stream = _rec_state.get("stream")
        _rec_state["stream"] = None
        chunks = list(_rec_state.get("chunks") or [])
        _rec_state["chunks"] = []
        lang = str(_rec_state.get("lang") or "en-US")

    if stream is not None:
        try:
            stream.stop()
            stream.close()
        except Exception:
            pass

    if not chunks:
        return np.zeros(0, dtype=np.float32), lang
    return np.concatenate(chunks).astype(np.float32), lang


def stop_and_transcribe_mic() -> dict[str, Any]:
    pcm, lang = stop_mic_stream_only()
    return transcribe_pcm(pcm, lang)
