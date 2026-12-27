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


class SilenceEndpointTracker:
    """
    Deterministic post-speech silence endpoint detector.
    Uses zero-mean raw RMS + 1st-difference high-pass RMS to ignore <100 Hz laptop fan rumble.
    """

    def __init__(
        self,
        silence_timeout_sec: float = 2.0,
        initial_silence_sec: float = 6.0,
        max_seconds: float = 15.0,
        sample_rate: int = SAMPLE_RATE,
    ) -> None:
        self.silence_timeout_sec = float(silence_timeout_sec)
        self.initial_silence_sec = float(initial_silence_sec)
        self.max_seconds = float(max_seconds)
        self.sample_rate = int(sample_rate)

        self.noise_hp_rms = 0.002
        self.noise_raw_rms = 0.005
        self.speech_duration_sec = 0.0
        self.speech_detected = False
        self.last_speech_elapsed = 0.0
        self.last_level = 0.0
        self.stop_reason: Optional[str] = None

    def process_chunk(self, chunk: np.ndarray, elapsed_sec: float) -> bool:
        if chunk.size == 0:
            if not self.speech_detected and elapsed_sec >= self.initial_silence_sec:
                self.stop_reason = "no_speech_timeout"
                return True
            if elapsed_sec >= self.max_seconds:
                self.stop_reason = "max_duration"
                return True
            return False

        x = chunk.astype(np.float32)
        x = x - float(np.mean(x))
        raw_rms = float(np.sqrt(np.mean(x * x)))

        if x.size >= 2:
            hp = np.diff(x)
            hp_rms = float(np.sqrt(np.mean(hp * hp)))
        else:
            hp_rms = raw_rms

        self.last_level = max(raw_rms, hp_rms)
        chunk_sec = float(x.size) / float(self.sample_rate)

        hp_thresh = max(0.0035, self.noise_hp_rms * 2.6)
        raw_thresh = max(0.012, self.noise_raw_rms * 2.8)
        is_speech = (hp_rms > hp_thresh) or (raw_rms > raw_thresh)

        if is_speech:
            self.speech_duration_sec += chunk_sec
            self.last_speech_elapsed = elapsed_sec
            if self.speech_duration_sec >= 0.12:
                self.speech_detected = True
        elif not self.speech_detected:
            # Adaptive rolling noise floor on quiet frames before speech onset
            self.noise_hp_rms = float(np.clip(self.noise_hp_rms * 0.85 + hp_rms * 0.15, 0.0008, 0.020))
            self.noise_raw_rms = float(np.clip(self.noise_raw_rms * 0.85 + raw_rms * 0.15, 0.002, 0.035))

        if self.speech_detected and (elapsed_sec - self.last_speech_elapsed) >= self.silence_timeout_sec:
            self.stop_reason = "silence_timeout"
            return True
        if not self.speech_detected and elapsed_sec >= self.initial_silence_sec:
            self.stop_reason = "no_speech_timeout"
            return True
        if elapsed_sec >= self.max_seconds:
            self.stop_reason = "max_duration"
            return True
        return False


_model_lock = threading.Lock()
_whisper_model: Any = None

_rec_lock = threading.Lock()
_finalize_lock = threading.Lock()
_rec_state: dict[str, Any] = {
    "session_id": 0,
    "active": False,
    "auto_stopped": False,
    "stream": None,
    "chunks": [],
    "lang": "en-US",
    "started_at": 0.0,
    "max_seconds": 15.0,
    "silence_timeout_sec": 2.0,
    "tracker": None,
    "finalized_session_id": -1,
    "completed_result": None,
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


def start_mic_recording(
    lang: str = "en-US",
    max_seconds: int = 15,
    silence_timeout_sec: float = 2.0,
) -> dict[str, Any]:
    import sounddevice as sd

    stop_mic_stream_only()
    max_sec = max(1.0, min(30.0, float(max_seconds)))
    sil_sec = max(0.8, min(10.0, float(silence_timeout_sec)))
    tracker = SilenceEndpointTracker(
        silence_timeout_sec=sil_sec,
        initial_silence_sec=6.0,
        max_seconds=max_sec,
        sample_rate=SAMPLE_RATE,
    )

    with _rec_lock:
        new_session_id = int(_rec_state["session_id"]) + 1
        _rec_state["session_id"] = new_session_id
        _rec_state["chunks"] = []
        _rec_state["lang"] = lang
        _rec_state["max_seconds"] = max_sec
        _rec_state["silence_timeout_sec"] = sil_sec
        _rec_state["started_at"] = time.monotonic()
        _rec_state["active"] = True
        _rec_state["auto_stopped"] = False
        _rec_state["tracker"] = tracker
        _rec_state["completed_result"] = None

        def _callback(indata, frames, time_info, status):
            # NEVER call stream.stop() inside the PortAudio callback thread!
            with _rec_lock:
                if not _rec_state["active"] or _rec_state["session_id"] != new_session_id:
                    return
                chunk = indata[:, 0].copy()
                _rec_state["chunks"].append(chunk)
                elapsed = time.monotonic() - _rec_state["started_at"]
                should_stop = tracker.process_chunk(chunk, elapsed)
                if should_stop:
                    _rec_state["active"] = False
                    _rec_state["auto_stopped"] = True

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
        "session_id": new_session_id,
        "lang": lang,
        "max_seconds": int(max_sec),
        "silence_timeout_sec": sil_sec,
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


def _finalize_current_session(default_reason: str = "stopped") -> dict[str, Any]:
    with _finalize_lock:
        with _rec_lock:
            sid = int(_rec_state["session_id"])
            if _rec_state["finalized_session_id"] == sid and _rec_state["completed_result"] is not None:
                return dict(_rec_state["completed_result"])
            tracker: Optional[SilenceEndpointTracker] = _rec_state.get("tracker")
            stop_reason = (tracker.stop_reason if tracker and tracker.stop_reason else default_reason)

        pcm, lang = stop_mic_stream_only()
        result = transcribe_pcm(pcm, lang)
        result["recording"] = False
        result["completed"] = True
        result["stop_reason"] = stop_reason

        with _rec_lock:
            if int(_rec_state["session_id"]) == sid:
                _rec_state["finalized_session_id"] = sid
                _rec_state["completed_result"] = dict(result)
        return result


def poll_mic_recording() -> dict[str, Any]:
    with _rec_lock:
        active = bool(_rec_state["active"])
        sid = int(_rec_state["session_id"])
        started_at = float(_rec_state["started_at"])
        tracker: Optional[SilenceEndpointTracker] = _rec_state.get("tracker")
        finalized_sid = int(_rec_state["finalized_session_id"])
        cached = _rec_state.get("completed_result")

    if active:
        elapsed = max(0.0, time.monotonic() - started_at)
        speech_detected = bool(tracker.speech_detected) if tracker else False
        silence_elapsed = (
            max(0.0, elapsed - float(tracker.last_speech_elapsed))
            if (tracker and speech_detected)
            else 0.0
        )
        live_level = float(tracker.last_level) if tracker else 0.0
        return {
            "ok": True,
            "recording": True,
            "completed": False,
            "speech_detected": speech_detected,
            "silence_elapsed_sec": round(silence_elapsed, 2),
            "live_level": round(live_level, 4),
        }

    if finalized_sid == sid and cached is not None:
        return dict(cached)

    if sid == 0:
        return {
            "ok": True,
            "recording": False,
            "completed": False,
            "speech_detected": False,
            "silence_elapsed_sec": 0.0,
            "live_level": 0.0,
        }

    return _finalize_current_session(default_reason="stopped")


def stop_and_transcribe_mic() -> dict[str, Any]:
    return _finalize_current_session(default_reason="stopped")
