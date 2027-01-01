from __future__ import annotations

import asyncio
import json
import os
import random
import shutil
from contextlib import asynccontextmanager
from datetime import datetime, timedelta, timezone
from pathlib import Path
from typing import Any, Optional

from fastapi import FastAPI, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse, Response

from .config import (
    DEFAULT_OLLAMA_MODEL,
    DEFAULT_UNLOCK_MINUTES,
    ESCALATION_RESET_HOURS,
)
from .database import (
    get_all_settings,
    get_connection,
    init_db,
    set_setting,
    utc_now_iso,
)
from .gpu_recommender import build_model_recommendations, detect_gpu_hardware
from .grading import (
    format_history_reminder,
    grade_answer,
    normalize_text,
    parse_iso,
    update_sm2,
)
from .llm import OllamaProvider
from .roast import build_skip_roast, build_stats_roast
from .source_verifier import (
    MIN_INDEPENDENT_SOURCES,
    dedupe_and_count_families,
    retrieve_multi_sources,
)
from .schemas import (
    GameEventRequest,
    GateSkipRequest,
    GateUnlockRequest,
    GenerateBatchRequest,
    MaterialCreateRequest,
    QuizSubmitRequest,
    SettingsUpdateRequest,
    SttRecordStartRequest,
    SttTranscribeRequest,
    SyncUploadRequest,
    TtsPrefetchRequest,
)
from .stt_engine import (
    ENGINE_NAME as STT_ENGINE_NAME,
    get_default_input_device_name,
    is_model_loaded as stt_is_model_loaded,
    poll_mic_recording,
    start_mic_recording,
    stop_and_transcribe_mic,
    transcribe_audio_base64,
)
from .tts_engine import prewarm_tts_items, sanitize_tts_text_for_lang, synthesize_tts


def _collect_language_tts_items(
    conn,
    question_ids: Optional[list[int]] = None,
) -> list[tuple[str, str, float]]:
    params: list[Any] = []
    id_filter = ""
    if question_ids:
        placeholders = ",".join("?" for _ in question_ids)
        id_filter = f"AND q.id IN ({placeholders})"
        params.extend(question_ids)

    rows = conn.execute(
        f"""
        SELECT q.tts_text, q.prompt, q.tts_lang, q.question_type, s.code AS subject_code
        FROM questions q
        JOIN subjects s ON s.id = q.subject_id
        WHERE s.code IN ('English', 'Japanese')
          AND (
              (q.tts_text IS NOT NULL AND length(trim(q.tts_text)) > 0)
              OR q.question_type IN ('listening', 'speaking')
          )
          {id_filter}
        """,
        params,
    ).fetchall()

    items: list[tuple[str, str, float]] = []
    for r in rows:
        text = str(r["tts_text"] or r["prompt"] or "").strip()
        if not text:
            continue
        subj = str(r["subject_code"])
        lang = str(r["tts_lang"] or ("en-US" if subj == "English" else "ja-JP"))
        if lang not in ("en-US", "ja-JP"):
            lang = "en-US" if subj == "English" else "ja-JP"
        text = sanitize_tts_text_for_lang(text, lang)
        if not text:
            continue
        rates = (0.8, 1.0, 1.2) if lang == "en-US" else (0.8, 1.0)
        for rate in rates:
            items.append((text, lang, rate))
    return items


async def _background_prewarm_all_tts(question_ids: Optional[list[int]] = None) -> None:
    try:
        conn = get_connection()
        try:
            items = _collect_language_tts_items(conn, question_ids=question_ids)
        finally:
            conn.close()
        if items:
            await prewarm_tts_items(items, concurrency=4)
    except Exception:
        pass


@asynccontextmanager
async def lifespan(_: FastAPI):
    init_db()
    if os.environ.get("HARD_STUDY_SKIP_PREWARM") != "1":
        asyncio.create_task(_background_prewarm_all_tts())
    yield


app = FastAPI(
    title="Hard Study Working Backend",
    version="1.1.0",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)


def _today_start_utc() -> str:
    now = datetime.now(timezone.utc)
    return now.replace(hour=0, minute=0, second=0, microsecond=0).isoformat()


def _week_start_utc() -> str:
    now = datetime.now(timezone.utc)
    return (now - timedelta(days=7)).isoformat()


def _required_questions_for_level(level: int) -> int:
    if level <= 1:
        return 1
    if level == 2:
        return 2
    return 3


def _domain_matches(target: str, pattern: str) -> bool:
    t = target.strip().lower()
    p = pattern.strip().lower()
    if not p:
        return False
    return t == p or t.endswith("." + p)


def _is_blocked_target(conn, target: str, target_type: str) -> bool:
    settings = get_all_settings(conn)
    if target_type == "web":
        return any(_domain_matches(target, d) for d in settings.get("blocked_domains", []))
    if target_type == "app":
        return target.strip().lower() in {
            str(p).strip().lower() for p in settings.get("blocked_android_packages", [])
        }
    if target_type == "game":
        return target.strip().lower() in {
            str(e).strip().lower() for e in settings.get("watched_game_exes", [])
        }
    return False


def _today_summary(conn) -> dict[str, int]:
    start = _today_start_utc()
    row = conn.execute(
        """
        SELECT
            COALESCE(SUM(CASE WHEN COALESCE(is_dont_know, 0) = 0 THEN 1 ELSE 0 END), 0) AS graded_cnt,
            COALESCE(SUM(CASE WHEN COALESCE(is_dont_know, 0) = 0 AND is_correct = 1 THEN 1 ELSE 0 END), 0) AS cor,
            COALESCE(SUM(CASE WHEN COALESCE(is_dont_know, 0) = 1 THEN 1 ELSE 0 END), 0) AS dk_cnt
        FROM attempts
        WHERE attempted_at >= ?
        """,
        (start,),
    ).fetchone()
    skip_cnt = conn.execute(
        "SELECT COUNT(*) AS cnt FROM skip_logs WHERE skipped_at >= ?",
        (start,),
    ).fetchone()["cnt"]
    return {
        "solved_count": int(row["graded_cnt"] or 0),
        "correct_count": int(row["cor"] or 0),
        "dont_know_count": int(row["dk_cnt"] or 0),
        "skip_count": int(skip_cnt or 0),
    }


def _compute_gate_state(conn, target: str, target_type: str) -> dict[str, Any]:
    now = datetime.now(timezone.utc)
    settings = get_all_settings(conn)
    unlock_minutes = int(settings.get("unlock_minutes", DEFAULT_UNLOCK_MINUTES))

    row = conn.execute(
        "SELECT escalation_level, unlocked_until, updated_at FROM gate_sessions WHERE target_key = ? AND target_type = ?",
        (target, target_type),
    ).fetchone()

    unlocked = False
    unlocked_until_str: Optional[str] = None
    remaining_seconds = 0
    escalation_level = 1

    if row:
        escalation_level = max(1, int(row["escalation_level"] or 1))
        until_dt = parse_iso(row["unlocked_until"])
        if until_dt is not None:
            if until_dt > now:
                unlocked = True
                unlocked_until_str = until_dt.isoformat()
                remaining_seconds = max(0, int((until_dt - now).total_seconds()))
            else:
                # Reset escalation level if > 2 hours passed since last unlock expiry
                elapsed_hours = (now - until_dt).total_seconds() / 3600.0
                if elapsed_hours > ESCALATION_RESET_HOURS and escalation_level != 1:
                    escalation_level = 1
                    conn.execute(
                        "UPDATE gate_sessions SET escalation_level = 1, updated_at = ? WHERE target_key = ? AND target_type = ?",
                        (now.isoformat(), target, target_type),
                    )
                    conn.commit()
    return {
        "target": target,
        "target_type": target_type,
        "is_blocked_target": _is_blocked_target(conn, target, target_type),
        "unlocked": unlocked,
        "unlocked_until": unlocked_until_str,
        "remaining_seconds": remaining_seconds,
        "escalation_level": escalation_level,
        "required_questions": _required_questions_for_level(escalation_level),
        "unlock_duration_minutes": unlock_minutes,
        "today_summary": _today_summary(conn),
    }


def _parse_references(raw_json: Optional[str]) -> list[dict[str, str]]:
    if not raw_json:
        return []
    try:
        parsed = json.loads(raw_json)
        if isinstance(parsed, list):
            return [r for r in parsed if isinstance(r, dict)]
    except json.JSONDecodeError:
        pass
    return []


_SYS_RAND = random.SystemRandom()


def _is_bad_word_block_order(
    shuffled: list[str],
    original: list[str],
    norm_answer: str,
) -> bool:
    if len(shuffled) >= 4 and shuffled == original:
        return True
    if not norm_answer:
        return False

    # (1) No left-to-right prefix of shuffled may equal normalize_text(answer)
    prefix = ""
    for token in shuffled:
        prefix += normalize_text(token)
        if prefix == norm_answer:
            return True

    # (2) Distractors must not all sit in the tail, and >=1 distractor in first half
    distractor_indices = [
        i for i, b in enumerate(shuffled) if normalize_text(b) not in norm_answer
    ]
    if distractor_indices:
        tail_start = len(shuffled) - len(distractor_indices)
        if all(idx >= tail_start for idx in distractor_indices):
            return True
        half = max(1, len(shuffled) // 2)
        if not any(idx < half for idx in distractor_indices):
            return True

    # (3) Answer block indices (mapped by sentence occurrence position) must NOT be strictly increasing
    answer_positions: list[tuple[int, int]] = []
    search_cursor = 0
    for idx, b in enumerate(shuffled):
        nb = normalize_text(b)
        if not nb:
            continue
        pos = norm_answer.find(nb, search_cursor)
        if pos == -1:
            pos = norm_answer.find(nb)
        if pos != -1:
            answer_positions.append((pos, idx))
    if len(answer_positions) >= 2:
        answer_positions.sort(key=lambda x: x[0])
        ordered_indices = [idx for _, idx in answer_positions]
        if all(ordered_indices[i] < ordered_indices[i + 1] for i in range(len(ordered_indices) - 1)):
            return True

    return False


def shuffle_question_options(
    word_blocks: Optional[list[str]],
    choices: Optional[list[str]],
    answer: Optional[str] = None,
) -> tuple[Optional[list[str]], Optional[list[str]]]:
    shuffled_choices: Optional[list[str]] = None
    if isinstance(choices, list):
        shuffled_choices = list(choices)
        if len(shuffled_choices) >= 2:
            for _ in range(10):
                _SYS_RAND.shuffle(shuffled_choices)
                if shuffled_choices != choices:
                    break

    shuffled_blocks: Optional[list[str]] = None
    if isinstance(word_blocks, list):
        norm_answer = normalize_text(answer or "")
        candidate = list(word_blocks)
        if len(candidate) >= 4:
            for _ in range(30):
                _SYS_RAND.shuffle(candidate)
                if not _is_bad_word_block_order(candidate, word_blocks, norm_answer):
                    break
        elif len(candidate) >= 2:
            _SYS_RAND.shuffle(candidate)
        shuffled_blocks = candidate

    return shuffled_blocks, shuffled_choices


def _row_to_public_question(row) -> dict[str, Any]:
    """Build /api/quiz/next payload. NEVER includes answer (for auto-graded), past attempts, or reference titles/snippets."""
    is_self = bool(row["is_self_graded"])
    refs = _parse_references(row["references_json"])
    deduped_refs, families = dedupe_and_count_families(refs)
    raw_choices = json.loads(row["choices_json"]) if row["choices_json"] else None
    raw_blocks = json.loads(row["word_blocks_json"]) if row["word_blocks_json"] else None
    shuffled_blocks, shuffled_choices = shuffle_question_options(
        word_blocks=raw_blocks,
        choices=raw_choices,
        answer=row["answer"],
    )
    return {
        "id": int(row["id"]),
        "subject_code": row["subject_code"],
        "subject_name": row["subject_name"],
        "question_type": row["question_type"],
        "prompt": row["prompt"],
        "furigana_prompt": row["furigana_prompt"],
        "hint": row["hint"],
        "tts_text": row["tts_text"],
        "tts_lang": row["tts_lang"],
        "choices": shuffled_choices,
        "word_blocks": shuffled_blocks,
        "word_block_readings": json.loads(row["word_block_readings_json"]) if row["word_block_readings_json"] else None,
        "difficulty": int(row["difficulty"]),
        "tags": json.loads(row["tags_json"]) if row["tags_json"] else [],
        "language_part": row["language_part"],
        "is_self_graded": is_self,
        "self_grade_solution": row["self_grade_solution"] if is_self else None,
        "verification_status": row["verification_status"] or "verified",
        "source_count": len(deduped_refs),
        "independent_source_count": len(families),
        "source_providers": [str(r.get("provider", "")) for r in deduped_refs if r.get("provider")],
    }


def _get_ollama_model(conn) -> str:
    settings = get_all_settings(conn)
    return str(settings.get("ollama_model") or DEFAULT_OLLAMA_MODEL)


def _is_ollama_installed() -> bool:
    if shutil.which("ollama") is not None:
        return True
    local_app = os.environ.get("LOCALAPPDATA", "")
    if local_app and (Path(local_app) / "Programs" / "Ollama" / "ollama.exe").exists():
        return True
    return False


def _is_model_pulled(target_model: str, installed_models: list[str]) -> bool:
    def _norm(name: str) -> str:
        n = name.strip().lower()
        return n[:-7] if n.endswith(":latest") else n

    t_norm = _norm(target_model)
    return any(_norm(m) == t_norm for m in installed_models)


async def _get_ollama_status_payload(conn) -> dict[str, Any]:
    model = _get_ollama_model(conn)
    provider = OllamaProvider(model=model)
    installed = _is_ollama_installed()
    available, models = await provider.list_models()
    gpu_info = detect_gpu_hardware()
    recommendations = build_model_recommendations(gpu_info, models, model)
    return {
        "ollama_installed": installed,
        "ollama_available": available,
        "installed_models": models,
        "ollama_model": model,
        "ollama_model_pulled": _is_model_pulled(model, models) if available else False,
        "gpu_info": gpu_info,
        "recommendations": recommendations,
    }


@app.get("/api/ollama/hardware")
def ollama_hardware(refresh: bool = Query(False)):
    conn = get_connection()
    try:
        model = _get_ollama_model(conn)
    finally:
        conn.close()
    gpu_info = detect_gpu_hardware(force_refresh=refresh)
    return {
        "gpu_info": gpu_info,
        "recommendations": build_model_recommendations(gpu_info, [], model),
    }


@app.get("/api/ollama/status")
async def ollama_status():
    conn = get_connection()
    try:
        return await _get_ollama_status_payload(conn)
    finally:
        conn.close()


@app.get("/api/health")
async def health():
    conn = get_connection()
    try:
        q_count = int(conn.execute("SELECT COUNT(*) FROM questions").fetchone()[0])
        ol = await _get_ollama_status_payload(conn)
    finally:
        conn.close()

    return {
        "status": "ok",
        "version": "1.1.0",
        "question_count": q_count,
        **ol,
    }


@app.get("/api/gate/check")
def gate_check(
    target: str = Query(..., min_length=1),
    target_type: str = Query("web", pattern="^(web|app|game)$"),
):
    conn = get_connection()
    try:
        return _compute_gate_state(conn, target.strip(), target_type)
    finally:
        conn.close()


@app.get("/api/quiz/next")
def quiz_next(
    count: int = Query(1, ge=1, le=20),
    category: Optional[str] = Query(None, pattern="^(all|language|major)$"),
    subject: Optional[str] = Query(None),
    part: Optional[str] = Query(
        None, pattern="^(vocab|idiom|proverb|grammar|particle|conversation)$"
    ),
    silent_mode: bool = Query(False),
    max_difficulty: Optional[int] = Query(None, ge=1, le=5),
):
    conn = get_connection()
    try:
        where_clauses: list[str] = [
            "q.verification_status = 'verified'",
            "q.references_json IS NOT NULL",
            f"json_array_length(q.references_json) >= {MIN_INDEPENDENT_SOURCES}",
            "NOT (s.code IN ('Japanese', 'English') AND (q.question_type = 'short_answer' OR (q.question_type = 'listening' AND q.choices_json IS NULL AND q.word_blocks_json IS NULL)))",
        ]
        params: list[Any] = []

        if subject:
            where_clauses.append("s.code = ?")
            params.append(subject)
        elif category == "language":
            where_clauses.append("s.code IN ('Japanese', 'English')")
        elif category == "major":
            where_clauses.append("s.code IN ('CS', 'Physics', 'Quantum')")

        if part:
            where_clauses.append("q.language_part = ?")
            params.append(part)

        if silent_mode:
            where_clauses.append("q.question_type NOT IN ('speaking', 'listening')")

        if max_difficulty is not None:
            where_clauses.append("q.difficulty <= ?")
            params.append(max_difficulty)

        where_sql = ("WHERE " + " AND ".join(where_clauses)) if where_clauses else ""
        now_iso = utc_now_iso()

        # Priority:
        # 0: Due SM-2 review items (next_review_at <= now)
        # 1: Never-attempted questions
        # 2: Future-scheduled review items (soonest first)
        sql = f"""
            SELECT
                q.*,
                s.code AS subject_code,
                s.name AS subject_name,
                CASE
                    WHEN rs.next_review_at IS NOT NULL AND rs.next_review_at <= ? THEN 0
                    WHEN rs.question_id IS NULL THEN 1
                    ELSE 2
                END AS priority_rank,
                COALESCE(rs.next_review_at, '') AS review_sort
            FROM questions q
            JOIN subjects s ON s.id = q.subject_id
            LEFT JOIN review_schedule rs ON rs.question_id = q.id
            {where_sql}
            ORDER BY priority_rank ASC, review_sort ASC, RANDOM()
        """
        rows = conn.execute(sql, [now_iso, *params]).fetchall()

        # Filter to verified items (>= MIN_INDEPENDENT_SOURCES canonical families),
        # then interleave via stratified round-robin across (subject_code, language_part or 'core')
        # within each priority_rank so every quiz batch stays balanced!
        by_priority: dict[int, list[Any]] = {}
        for r in rows:
            pub = _row_to_public_question(r)
            if pub["independent_source_count"] >= MIN_INDEPENDENT_SOURCES:
                pr = int(r["priority_rank"])
                by_priority.setdefault(pr, []).append(pub)

        verified_items: list[dict[str, Any]] = []
        for pr in sorted(by_priority.keys()):
            if len(verified_items) >= count:
                break
            buckets: dict[tuple[str, str], list[dict[str, Any]]] = {}
            for pub in by_priority[pr]:
                key = (pub["subject_code"], pub.get("language_part") or "core")
                buckets.setdefault(key, []).append(pub)
            bucket_keys = list(buckets.keys())
            _SYS_RAND.shuffle(bucket_keys)
            idx = 0
            while bucket_keys and len(verified_items) < count:
                bkey = bucket_keys[idx % len(bucket_keys)]
                verified_items.append(buckets[bkey].pop(0))
                if not buckets[bkey]:
                    bucket_keys.remove(bkey)
                    if not bucket_keys:
                        break
                    idx = idx % len(bucket_keys)
                else:
                    idx += 1

        return {"questions": verified_items}
    finally:
        conn.close()


@app.post("/api/quiz/submit")
def quiz_submit(payload: QuizSubmitRequest):
    conn = get_connection()
    try:
        q_row = conn.execute(
            "SELECT * FROM questions WHERE id = ?",
            (payload.question_id,),
        ).fetchone()
        if not q_row:
            raise HTTPException(status_code=404, detail="Question not found")

        now = datetime.now(timezone.utc)
        now_iso = now.isoformat()

        # CRITICAL: compute history reminder strictly from attempts PRIOR to this submission
        prev_row = conn.execute(
            """
            SELECT
                COUNT(*) AS total_attempts,
                COALESCE(SUM(CASE WHEN COALESCE(is_dont_know, 0) = 0 AND is_correct = 0 THEN 1 ELSE 0 END), 0) AS wrong_attempts,
                COALESCE(SUM(CASE WHEN COALESCE(is_dont_know, 0) = 1 THEN 1 ELSE 0 END), 0) AS dont_know_attempts,
                MAX(attempted_at) AS last_attempted_at
            FROM attempts
            WHERE question_id = ?
            """,
            (payload.question_id,),
        ).fetchone()

        prev_attempts = int(prev_row["total_attempts"] or 0)
        prev_wrong = int(prev_row["wrong_attempts"] or 0)
        prev_dk = int(prev_row["dont_know_attempts"] or 0)
        last_at = prev_row["last_attempted_at"]
        history_reminder = format_history_reminder(
            prev_attempts,
            prev_wrong,
            last_at,
            now=now,
            previous_dont_know_count=prev_dk,
        )

        # Grade current submission (or handle dont_know without penalizing wrong_count)
        is_dont_know = bool(payload.dont_know)
        if is_dont_know:
            is_correct = False
            similarity_score = 0.0
            recorded_answer = None
        else:
            is_correct, similarity_score = grade_answer(
                question_type=q_row["question_type"],
                answer=q_row["answer"],
                furigana_prompt=q_row["furigana_prompt"],
                user_answer=payload.user_answer,
                self_grade=payload.self_grade,
                spoken_transcript=payload.spoken_transcript,
            )
            recorded_answer = (
                payload.spoken_transcript
                if q_row["question_type"] == "speaking" and payload.spoken_transcript is not None
                else payload.user_answer
            )

        # Save attempt
        conn.execute(
            """
            INSERT INTO attempts (
                question_id, is_correct, is_dont_know, similarity_score, user_answer,
                self_grade, elapsed_ms, attempted_at
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (
                payload.question_id,
                1 if is_correct else 0,
                1 if is_dont_know else 0,
                similarity_score,
                recorded_answer,
                None if is_dont_know else payload.self_grade,
                payload.elapsed_ms,
                now_iso,
            ),
        )

        # Update SM-2 review schedule
        rs_row = conn.execute(
            "SELECT ease_factor, interval_days, repetitions, wrong_count, COALESCE(dont_know_count, 0) AS dont_know_count FROM review_schedule WHERE question_id = ?",
            (payload.question_id,),
        ).fetchone()
        ef = float(rs_row["ease_factor"]) if rs_row else 2.5
        interval = float(rs_row["interval_days"]) if rs_row else 0.0
        reps = int(rs_row["repetitions"]) if rs_row else 0
        wrong_cnt = int(rs_row["wrong_count"]) if rs_row else 0
        dk_cnt = int(rs_row["dont_know_count"]) if rs_row else 0

        new_ef, new_interval, new_reps, new_wrong, new_dk, next_review_at = update_sm2(
            ease_factor=ef,
            interval_days=interval,
            repetitions=reps,
            wrong_count=wrong_cnt,
            is_correct=is_correct,
            self_grade=None if is_dont_know else payload.self_grade,
            now=now,
            dont_know_count=dk_cnt,
            is_dont_know=is_dont_know,
        )

        conn.execute(
            """
            INSERT INTO review_schedule (
                question_id, ease_factor, interval_days, repetitions,
                wrong_count, dont_know_count, next_review_at
            )
            VALUES (?, ?, ?, ?, ?, ?, ?)
            ON CONFLICT(question_id) DO UPDATE SET
                ease_factor=excluded.ease_factor,
                interval_days=excluded.interval_days,
                repetitions=excluded.repetitions,
                wrong_count=excluded.wrong_count,
                dont_know_count=excluded.dont_know_count,
                next_review_at=excluded.next_review_at
            """,
            (payload.question_id, new_ef, new_interval, new_reps, new_wrong, new_dk, next_review_at),
        )
        conn.commit()

        return {
            "question_id": payload.question_id,
            "is_correct": is_correct,
            "is_dont_know": is_dont_know,
            "similarity_score": similarity_score,
            "correct_answer": q_row["answer"],
            "explanation": q_row["explanation"],
            "history_reminder": history_reminder,
            "next_review_at": next_review_at,
            "verification_status": q_row["verification_status"] or "verified",
            "references": _parse_references(q_row["references_json"]),
            "consensus_note": q_row["consensus_note"] or "",
        }
    finally:
        conn.close()


@app.post("/api/gate/unlock")
def gate_unlock(payload: GateUnlockRequest):
    conn = get_connection()
    try:
        now = datetime.now(timezone.utc)
        target = payload.target.strip()
        current = _compute_gate_state(conn, target, payload.target_type)
        next_level = int(current["escalation_level"]) + 1
        unlocked_until = (now + timedelta(minutes=payload.duration_minutes)).isoformat()

        conn.execute(
            """
            INSERT INTO gate_sessions (target_key, target_type, escalation_level, unlocked_until, updated_at)
            VALUES (?, ?, ?, ?, ?)
            ON CONFLICT(target_key, target_type) DO UPDATE SET
                escalation_level=excluded.escalation_level,
                unlocked_until=excluded.unlocked_until,
                updated_at=excluded.updated_at
            """,
            (target, payload.target_type, next_level, unlocked_until, now.isoformat()),
        )
        conn.commit()
        return _compute_gate_state(conn, target, payload.target_type)
    finally:
        conn.close()


@app.post("/api/gate/skip")
def gate_skip(payload: GateSkipRequest):
    conn = get_connection()
    try:
        now = datetime.now(timezone.utc)
        target = payload.target.strip()
        current = _compute_gate_state(conn, target, payload.target_type)
        level = int(current["escalation_level"])
        unlocked_until = (now + timedelta(minutes=15)).isoformat()

        conn.execute(
            """
            INSERT INTO skip_logs (target_key, target_type, reason, escalation_level, skipped_at)
            VALUES (?, ?, ?, ?, ?)
            """,
            (target, payload.target_type, payload.reason, level, now.isoformat()),
        )
        conn.execute(
            """
            INSERT INTO gate_sessions (target_key, target_type, escalation_level, unlocked_until, updated_at)
            VALUES (?, ?, ?, ?, ?)
            ON CONFLICT(target_key, target_type) DO UPDATE SET
                unlocked_until=excluded.unlocked_until,
                updated_at=excluded.updated_at
            """,
            (target, payload.target_type, level, unlocked_until, now.isoformat()),
        )
        conn.commit()

        today_skip = int(
            conn.execute(
                "SELECT COUNT(*) FROM skip_logs WHERE skipped_at >= ?",
                (_today_start_utc(),),
            ).fetchone()[0]
        )
        week_skip = int(
            conn.execute(
                "SELECT COUNT(*) FROM skip_logs WHERE skipped_at >= ?",
                (_week_start_utc(),),
            ).fetchone()[0]
        )

        return {
            "target": target,
            "unlocked": True,
            "unlocked_until": unlocked_until,
            "remaining_seconds": 900,
            "today_skip_count": today_skip,
            "week_skip_count": week_skip,
            "roast_message": build_skip_roast(today_skip, week_skip),
        }
    finally:
        conn.close()


@app.post("/api/game/event")
def game_event(payload: GameEventRequest):
    conn = get_connection()
    try:
        now_iso = utc_now_iso()
        conn.execute(
            "INSERT INTO game_events (exe_name, action, created_at) VALUES (?, ?, ?)",
            (payload.exe_name.strip(), payload.action, now_iso),
        )
        conn.commit()

        start = _today_start_utc()
        proceeded = int(
            conn.execute(
                "SELECT COUNT(*) FROM game_events WHERE action = 'proceeded' AND created_at >= ?",
                (start,),
            ).fetchone()[0]
        )
        cancelled = int(
            conn.execute(
                "SELECT COUNT(*) FROM game_events WHERE action = 'cancelled' AND created_at >= ?",
                (start,),
            ).fetchone()[0]
        )
        return {
            "ok": True,
            "exe_name": payload.exe_name.strip(),
            "action": payload.action,
            "today_game_proceeded": proceeded,
            "today_game_cancelled": cancelled,
        }
    finally:
        conn.close()


@app.get("/api/tts")
async def tts_audio(
    text: str = Query(..., min_length=1, max_length=300),
    lang: str = Query("ja-JP", pattern="^(ja-JP|en-US)$"),
    rate: float = Query(1.0, ge=0.6, le=1.5),
    format: str = Query("mp3", pattern="^(mp3|wav)$"),
):
    try:
        audio_bytes, media_type, cache_hit = await synthesize_tts(
            text=text,
            lang=lang,
            rate=rate,
            fmt=format,  # type: ignore[arg-type]
        )
        return Response(
            content=audio_bytes,
            media_type=media_type,
            headers={"X-TTS-Cache": "HIT" if cache_hit else "MISS"},
        )
    except Exception as exc:
        return JSONResponse(
            status_code=503,
            content={
                "error": "tts_unavailable",
                "detail": str(exc),
                "fallback": "client_native_tts",
            },
        )


@app.post("/api/tts/prefetch")
async def tts_prefetch(payload: TtsPrefetchRequest):
    warmed = 0
    cache_hits = 0
    sem = asyncio.Semaphore(4)

    async def _one(item):
        nonlocal warmed, cache_hits
        async with sem:
            try:
                _, _, hit = await synthesize_tts(
                    text=item.text,
                    lang=item.lang,
                    rate=item.rate,
                    fmt=item.format,
                )
                if hit:
                    cache_hits += 1
                else:
                    warmed += 1
            except Exception:
                pass

    await asyncio.gather(*(_one(it) for it in payload.items))
    return {"ok": True, "warmed": warmed, "cache_hits": cache_hits}


@app.get("/api/stt/status")
def stt_status():
    return {
        "ok": True,
        "engine": STT_ENGINE_NAME,
        "model_loaded": stt_is_model_loaded(),
        "default_input_device": get_default_input_device_name(),
    }


@app.post("/api/stt/record/start")
def stt_record_start(payload: SttRecordStartRequest):
    try:
        return start_mic_recording(
            lang=payload.lang,
            max_seconds=payload.max_seconds,
            silence_timeout_sec=payload.silence_timeout_sec,
        )
    except Exception as exc:
        return JSONResponse(
            status_code=503,
            content={"ok": False, "error": "mic_unavailable", "detail": str(exc)},
        )


@app.get("/api/stt/record/poll")
def stt_record_poll():
    try:
        return poll_mic_recording()
    except Exception as exc:
        return JSONResponse(
            status_code=500,
            content={"ok": False, "error": "stt_poll_failed", "detail": str(exc)},
        )


@app.post("/api/stt/record/stop")
def stt_record_stop():
    try:
        return stop_and_transcribe_mic()
    except Exception as exc:
        return JSONResponse(
            status_code=500,
            content={"ok": False, "error": "stt_failed", "detail": str(exc)},
        )


@app.post("/api/stt/transcribe")
def stt_transcribe(payload: SttTranscribeRequest):
    try:
        return transcribe_audio_base64(audio_base64=payload.audio_base64, lang=payload.lang)
    except Exception as exc:
        return JSONResponse(
            status_code=400,
            content={"ok": False, "error": "stt_transcribe_failed", "detail": str(exc)},
        )


@app.get("/api/subjects")
def list_subjects():
    conn = get_connection()
    try:
        rows = conn.execute(
            """
            SELECT s.id, s.code, s.name, s.description, COUNT(q.id) AS question_count
            FROM subjects s
            LEFT JOIN questions q ON q.subject_id = s.id
            GROUP BY s.id
            ORDER BY s.id ASC
            """
        ).fetchall()
        return {"subjects": [dict(r) for r in rows]}
    finally:
        conn.close()


@app.get("/api/materials")
def list_materials(subject: Optional[str] = Query(None)):
    conn = get_connection()
    try:
        if subject:
            rows = conn.execute(
                """
                SELECT m.id, s.code AS subject_code, s.name AS subject_name,
                       m.title, m.source_type, m.content, m.created_at
                FROM materials m
                JOIN subjects s ON s.id = m.subject_id
                WHERE s.code = ?
                ORDER BY m.id DESC
                """,
                (subject,),
            ).fetchall()
        else:
            rows = conn.execute(
                """
                SELECT m.id, s.code AS subject_code, s.name AS subject_name,
                       m.title, m.source_type, m.content, m.created_at
                FROM materials m
                JOIN subjects s ON s.id = m.subject_id
                ORDER BY m.id DESC
                """
            ).fetchall()
        return {"materials": [dict(r) for r in rows]}
    finally:
        conn.close()


@app.post("/api/materials")
def create_material(payload: MaterialCreateRequest):
    conn = get_connection()
    try:
        s_row = conn.execute(
            "SELECT id, code, name FROM subjects WHERE code = ?",
            (payload.subject_code,),
        ).fetchone()
        if not s_row:
            raise HTTPException(status_code=400, detail=f"Unknown subject_code: {payload.subject_code}")

        now_iso = utc_now_iso()
        cur = conn.execute(
            """
            INSERT INTO materials (subject_id, title, source_type, content, created_at)
            VALUES (?, ?, ?, ?, ?)
            """,
            (s_row["id"], payload.title.strip(), payload.source_type.strip(), payload.content, now_iso),
        )
        conn.commit()
        return {
            "id": int(cur.lastrowid),
            "subject_code": s_row["code"],
            "subject_name": s_row["name"],
            "title": payload.title.strip(),
            "source_type": payload.source_type.strip(),
            "content": payload.content,
            "created_at": now_iso,
        }
    finally:
        conn.close()


@app.post("/api/generate/batch")
async def generate_batch(payload: GenerateBatchRequest):
    conn = get_connection()
    try:
        s_row = conn.execute(
            "SELECT id, code FROM subjects WHERE code = ?",
            (payload.subject_code,),
        ).fetchone()
        if not s_row:
            raise HTTPException(status_code=400, detail=f"Unknown subject_code: {payload.subject_code}")

        material_text: Optional[str] = None
        material_title: Optional[str] = None
        if payload.material_id is not None:
            m_row = conn.execute(
                "SELECT title, content FROM materials WHERE id = ?",
                (payload.material_id,),
            ).fetchone()
            if not m_row:
                raise HTTPException(status_code=404, detail="Material not found")
            material_title = m_row["title"]
            material_text = m_row["content"]

        model = _get_ollama_model(conn)
    finally:
        conn.close()

    provider = OllamaProvider(model=model)
    if not await provider.is_available():
        return JSONResponse(
            status_code=503,
            content={"error": "ollama_unavailable", "model": model, "inserted": 0},
        )

    try:
        candidates = await provider.extract_candidate_concepts(
            subject_code=payload.subject_code,
            count=payload.count,
            theme=payload.theme,
            material_text=material_text,
            language_part=payload.language_part,
            keep_alive="2m",
        )
    except Exception as exc:
        await provider.unload_model()
        return JSONResponse(
            status_code=502,
            content={"error": "ollama_generation_failed", "detail": str(exc), "inserted": 0},
        )

    valid_types = {"mcq", "word_blocks", "short_answer", "listening", "speaking", "self_grade"}
    inserted_ids: list[int] = []
    rejected_items: list[dict[str, str]] = []
    candidates_checked = 0

    conn = get_connection()
    try:
        now_iso = utc_now_iso()
        for cand in candidates:
            if len(inserted_ids) >= payload.count:
                break
            candidates_checked += 1
            topic = cand.get("concept_focus") or cand.get("query_en") or "unknown"

            # Stage A -> Real programmatic multi-source retrieval
            sources = await retrieve_multi_sources(
                subject_code=payload.subject_code,
                query_en=cand.get("query_en", ""),
                query_local=cand.get("query_local", ""),
                material_text=material_text,
                material_title=material_title,
            )

            # Hard Gate 1: require >= 3 distinct canonical source families (Wikipedia EN/KO/JA = 1 family)
            deduped_sources, source_families = dedupe_and_count_families(sources)
            if len(source_families) < MIN_INDEPENDENT_SOURCES:
                rejected_items.append(
                    {
                        "topic": topic,
                        "reason": "독립 출처 3곳 이상(위키피디아 언어판 통합 1곳 취급) 미확보로 출제 제외",
                    }
                )
                continue

            # Stage B -> Strictly grounded single-question generation
            try:
                item = await provider.generate_grounded_question(
                    subject_code=payload.subject_code,
                    theme=payload.theme,
                    concept_focus=topic,
                    sources=deduped_sources,
                    language_part=payload.language_part,
                    keep_alive="2m",
                )
            except Exception as exc:
                rejected_items.append({"topic": topic, "reason": f"LLM 생성 오류로 제외됨: {exc}"})
                continue

            if not isinstance(item, dict):
                rejected_items.append({"topic": topic, "reason": "유효한 JSON 문항 형식이 아니어서 제외됨"})
                continue

            prompt = str(item.get("prompt") or "").strip()
            answer = str(item.get("answer") or "").strip()
            q_type = str(item.get("question_type") or "mcq").strip()
            if q_type not in valid_types:
                q_type = "mcq"

            if not prompt or not answer:
                rejected_items.append({"topic": topic, "reason": "문제/정답 필드가 비어 있어 제외됨"})
                continue

            choices = item.get("choices")
            word_blocks = item.get("word_blocks")

            # Enforce zero-typing policy for Japanese / English
            if payload.subject_code in ("Japanese", "English") and (
                q_type == "short_answer"
                or (q_type == "listening" and not isinstance(choices, list) and not isinstance(word_blocks, list))
            ):
                answer_parts = [p for p in answer.split() if p]
                if len(answer_parts) >= 2:
                    distractors = (
                        ["어제", "취소되었습니다", "변경되었습니다"]
                        if payload.subject_code == "Japanese"
                        else ["어제", "품절입니다", "연기되었습니다"]
                    )
                    word_blocks = answer_parts + distractors
                    if q_type == "short_answer":
                        q_type = "word_blocks"
                else:
                    rejected_items.append(
                        {
                            "topic": topic,
                            "reason": "일본어·영어는 직접 타이핑 대신 보기/블록 선택형 문항만 허용되어 제외됨",
                        }
                    )
                    continue

            if q_type == "mcq":
                if not isinstance(choices, list) or len(choices) < 2:
                    rejected_items.append(
                        {"topic": topic, "reason": "객관식 보기에 정확한 정답이 일치하지 않아 제외됨"}
                    )
                    continue
                str_choices = [str(c).strip() for c in choices]
                choices = str_choices
                # Normalize answer matching choices (exact, case-insensitive trim, or A..D / 1..4)
                if answer not in str_choices:
                    ans_low = answer.lower()
                    matched_choice = next((c for c in str_choices if c.lower() == ans_low), None)
                    if matched_choice is None:
                        idx_map = {"a": 0, "b": 1, "c": 2, "d": 3, "1": 0, "2": 1, "3": 2, "4": 3}
                        if ans_low in idx_map and idx_map[ans_low] < len(str_choices):
                            matched_choice = str_choices[idx_map[ans_low]]
                    if matched_choice is None:
                        rejected_items.append(
                            {"topic": topic, "reason": "객관식 보기에 정확한 정답이 일치하지 않아 제외됨"}
                        )
                        continue
                    answer = matched_choice

            # Hard Gate 2: validate >= 3 distinct canonical source families are cited
            raw_indices = item.get("agreed_source_indices")
            raw_cited: list[dict[str, str]] = []
            if isinstance(raw_indices, list):
                for idx in raw_indices:
                    if isinstance(idx, int) and 0 <= idx < len(deduped_sources):
                        raw_cited.append(deduped_sources[idx])
            cited_refs, cited_families = dedupe_and_count_families(raw_cited)

            if len(cited_families) < MIN_INDEPENDENT_SOURCES:
                rejected_items.append(
                    {"topic": topic, "reason": "독립 출처 3곳 이상(위키피디아 언어판 통합 1곳 취급) 미확보로 출제 제외"}
                )
                continue

            if isinstance(word_blocks, list) or isinstance(choices, list):
                word_blocks, choices = shuffle_question_options(
                    word_blocks=word_blocks if isinstance(word_blocks, list) else None,
                    choices=choices if isinstance(choices, list) else None,
                    answer=answer,
                )
            tags = item.get("tags") if isinstance(item.get("tags"), list) else [payload.theme]
            # CRITICAL: never trust raw item.get("is_self_graded") on non-self_grade questions
            is_self = q_type == "self_grade"
            cited_providers = [r["provider"] for r in cited_refs]
            consensus_note = str(item.get("consensus_note") or "").strip() or (
                f"{', '.join(cited_providers)} {len(cited_families)}곳 독립 출처의 공통 사실에 근거하여 검증됨."
            )

            cur = conn.execute(
                """
                INSERT INTO questions (
                    subject_id, material_id, question_type, prompt, furigana_prompt,
                    hint, tts_text, tts_lang, choices_json, word_blocks_json,
                    word_block_readings_json, answer, explanation, difficulty, tags_json,
                    language_part, source, is_self_graded, self_grade_solution,
                    references_json, consensus_note, verification_status, created_at
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'ollama', ?, ?, ?, ?, 'verified', ?)
                """,
                (
                    s_row["id"],
                    payload.material_id,
                    q_type,
                    prompt,
                    item.get("furigana_prompt"),
                    item.get("hint"),
                    item.get("tts_text"),
                    item.get("tts_lang"),
                    json.dumps(choices, ensure_ascii=False) if isinstance(choices, list) else None,
                    json.dumps(word_blocks, ensure_ascii=False) if isinstance(word_blocks, list) else None,
                    json.dumps(item.get("word_block_readings"), ensure_ascii=False)
                    if isinstance(item.get("word_block_readings"), dict)
                    else None,
                    answer,
                    str(item.get("explanation") or ""),
                    int(item.get("difficulty") or 2),
                    json.dumps(tags, ensure_ascii=False),
                    payload.language_part if payload.subject_code in ("Japanese", "English") else None,
                    1 if is_self else 0,
                    item.get("self_grade_solution"),
                    json.dumps(cited_refs, ensure_ascii=False),
                    consensus_note,
                    now_iso,
                ),
            )
            inserted_ids.append(int(cur.lastrowid))
        conn.commit()
    finally:
        conn.close()
        await provider.unload_model()

    if inserted_ids and os.environ.get("HARD_STUDY_SKIP_PREWARM") != "1":
        asyncio.create_task(_background_prewarm_all_tts(question_ids=inserted_ids))

    return {
        "ok": True,
        "model": model,
        "keep_alive": 0,
        "candidates_checked": candidates_checked,
        "inserted": len(inserted_ids),
        "rejected_count": len(rejected_items),
        "rejected_items": rejected_items,
        "question_ids": inserted_ids,
    }


@app.get("/api/wrong-notes")
def wrong_notes(subject: Optional[str] = Query(None)):
    conn = get_connection()
    try:
        where_sql = "WHERE (rs.wrong_count > 0 OR COALESCE(rs.dont_know_count, 0) > 0)"
        params: list[Any] = []
        if subject:
            where_sql += " AND s.code = ?"
            params.append(subject)

        rows = conn.execute(
            f"""
            SELECT
                q.id AS question_id,
                s.code AS subject_code,
                s.name AS subject_name,
                q.question_type,
                q.prompt,
                q.furigana_prompt,
                q.hint,
                q.tts_text,
                q.tts_lang,
                q.choices_json,
                q.word_blocks_json,
                q.word_block_readings_json,
                q.is_self_graded,
                q.self_grade_solution,
                q.answer AS correct_answer,
                q.explanation,
                q.references_json,
                q.consensus_note,
                q.verification_status,
                rs.wrong_count,
                COALESCE(rs.dont_know_count, 0) AS dont_know_count,
                (SELECT MAX(a.attempted_at) FROM attempts a WHERE a.question_id = q.id) AS last_attempted_at,
                rs.next_review_at
            FROM review_schedule rs
            JOIN questions q ON q.id = rs.question_id
            JOIN subjects s ON s.id = q.subject_id
            {where_sql}
            ORDER BY (rs.wrong_count + COALESCE(rs.dont_know_count, 0)) DESC, rs.next_review_at ASC
            """,
            params,
        ).fetchall()
        items = []
        for r in rows:
            d = dict(r)
            refs_raw = d.pop("references_json", None)
            raw_choices = json.loads(d.pop("choices_json")) if d.get("choices_json") else None
            raw_blocks = json.loads(d.pop("word_blocks_json")) if d.get("word_blocks_json") else None
            shuffled_blocks, shuffled_choices = shuffle_question_options(
                word_blocks=raw_blocks,
                choices=raw_choices,
                answer=d["correct_answer"],
            )
            d["choices"] = shuffled_choices
            d["word_blocks"] = shuffled_blocks
            d["word_block_readings"] = (
                json.loads(d.pop("word_block_readings_json"))
                if d.get("word_block_readings_json")
                else None
            )
            d["is_self_graded"] = bool(d.get("is_self_graded"))
            d["references"] = _parse_references(refs_raw)
            d["consensus_note"] = d.get("consensus_note") or ""
            d["verification_status"] = d.get("verification_status") or "verified"
            d["wrong_count"] = int(d.get("wrong_count") or 0)
            d["dont_know_count"] = int(d.get("dont_know_count") or 0)
            items.append(d)
        return {"items": items}
    finally:
        conn.close()


@app.get("/api/stats/summary")
def stats_summary():
    conn = get_connection()
    try:
        today_start = _today_start_utc()
        week_start = _week_start_utc()

        t_row = conn.execute(
            """
            SELECT
                COALESCE(SUM(CASE WHEN COALESCE(is_dont_know, 0) = 0 THEN 1 ELSE 0 END), 0) AS graded,
                COALESCE(SUM(CASE WHEN COALESCE(is_dont_know, 0) = 0 AND is_correct = 1 THEN 1 ELSE 0 END), 0) AS cor,
                COALESCE(SUM(CASE WHEN COALESCE(is_dont_know, 0) = 0 AND is_correct = 0 THEN 1 ELSE 0 END), 0) AS wrg,
                COALESCE(SUM(CASE WHEN COALESCE(is_dont_know, 0) = 1 THEN 1 ELSE 0 END), 0) AS dk
            FROM attempts
            WHERE attempted_at >= ?
            """,
            (today_start,),
        ).fetchone()
        today_solved = int(t_row["graded"] or 0)
        today_correct = int(t_row["cor"] or 0)
        today_wrong = int(t_row["wrg"] or 0)
        today_dont_know = int(t_row["dk"] or 0)

        w_row = conn.execute(
            """
            SELECT
                COALESCE(SUM(CASE WHEN COALESCE(is_dont_know, 0) = 0 THEN 1 ELSE 0 END), 0) AS graded,
                COALESCE(SUM(CASE WHEN COALESCE(is_dont_know, 0) = 0 AND is_correct = 1 THEN 1 ELSE 0 END), 0) AS cor,
                COALESCE(SUM(CASE WHEN COALESCE(is_dont_know, 0) = 0 AND is_correct = 0 THEN 1 ELSE 0 END), 0) AS wrg,
                COALESCE(SUM(CASE WHEN COALESCE(is_dont_know, 0) = 1 THEN 1 ELSE 0 END), 0) AS dk
            FROM attempts
            WHERE attempted_at >= ?
            """,
            (week_start,),
        ).fetchone()
        week_solved = int(w_row["graded"] or 0)
        week_correct = int(w_row["cor"] or 0)
        week_wrong = int(w_row["wrg"] or 0)
        week_dont_know = int(w_row["dk"] or 0)
        week_accuracy = round((week_correct / week_solved) * 100.0, 1) if week_solved > 0 else 0.0

        total_dont_know = int(
            conn.execute(
                "SELECT COUNT(*) FROM attempts WHERE COALESCE(is_dont_know, 0) = 1"
            ).fetchone()[0]
        )

        today_skip = int(
            conn.execute("SELECT COUNT(*) FROM skip_logs WHERE skipped_at >= ?", (today_start,)).fetchone()[0]
        )
        week_skip = int(
            conn.execute("SELECT COUNT(*) FROM skip_logs WHERE skipped_at >= ?", (week_start,)).fetchone()[0]
        )
        total_skip = int(conn.execute("SELECT COUNT(*) FROM skip_logs").fetchone()[0])

        today_game_proceeded = int(
            conn.execute(
                "SELECT COUNT(*) FROM game_events WHERE action = 'proceeded' AND created_at >= ?",
                (today_start,),
            ).fetchone()[0]
        )
        today_game_cancelled = int(
            conn.execute(
                "SELECT COUNT(*) FROM game_events WHERE action = 'cancelled' AND created_at >= ?",
                (today_start,),
            ).fetchone()[0]
        )

        # Defended count: correct attempts in the week + cancelled game launches today
        defended_count = week_correct + today_game_cancelled

        subj_rows = conn.execute(
            """
            SELECT
                s.code,
                s.name,
                COALESCE(SUM(CASE WHEN a.id IS NOT NULL AND COALESCE(a.is_dont_know, 0) = 0 THEN 1 ELSE 0 END), 0) AS solved,
                COALESCE(SUM(CASE WHEN a.id IS NOT NULL AND COALESCE(a.is_dont_know, 0) = 0 AND a.is_correct = 1 THEN 1 ELSE 0 END), 0) AS correct,
                COALESCE(SUM(CASE WHEN a.id IS NOT NULL AND COALESCE(a.is_dont_know, 0) = 0 AND a.is_correct = 0 THEN 1 ELSE 0 END), 0) AS wrong,
                COALESCE(SUM(CASE WHEN a.id IS NOT NULL AND COALESCE(a.is_dont_know, 0) = 1 THEN 1 ELSE 0 END), 0) AS dont_know
            FROM subjects s
            LEFT JOIN questions q ON q.subject_id = s.id
            LEFT JOIN attempts a ON a.question_id = q.id AND a.attempted_at >= ?
            GROUP BY s.id
            ORDER BY s.id ASC
            """,
            (week_start,),
        ).fetchall()
        by_subject = {}
        for r in subj_rows:
            s_solved = int(r["solved"] or 0)
            s_correct = int(r["correct"] or 0)
            by_subject[r["code"]] = {
                "name": r["name"],
                "solved": s_solved,
                "correct": s_correct,
                "wrong": int(r["wrong"] or 0),
                "dont_know": int(r["dont_know"] or 0),
                "accuracy": round(s_correct / s_solved, 4) if s_solved > 0 else 0.0,
            }

        roast_level, roast_message = build_stats_roast(
            today_solved=today_solved,
            week_solved=week_solved,
            today_skip_count=today_skip,
            week_skip_count=week_skip,
            defended_count=defended_count,
        )

        # Build backward-compatible enriched stats for Campus Physics Lab Stats screen
        day_labels = ["월", "화", "수", "목", "금", "토", "일"]
        now_dt = datetime.now(timezone.utc)
        weekly_map: dict[str, dict[str, int]] = {}
        for offset in range(6, -1, -1):
            d = (now_dt - timedelta(days=offset)).date()
            weekly_map[d.isoformat()] = {"solved": 0, "skipped": 0, "dont_know": 0, "weekday": d.weekday()}

        hourly_activity = [0] * 24

        attempt_rows = conn.execute(
            """
            SELECT a.attempted_at, a.is_correct, COALESCE(a.is_dont_know, 0) AS is_dont_know, s.name AS subject_name
            FROM attempts a
            JOIN questions q ON q.id = a.question_id
            JOIN subjects s ON s.id = q.subject_id
            WHERE a.attempted_at >= ?
            ORDER BY a.attempted_at DESC
            """,
            (week_start,),
        ).fetchall()
        for ar in attempt_rows:
            dt = parse_iso(ar["attempted_at"])
            if not dt:
                continue
            key = dt.date().isoformat()
            if key in weekly_map:
                if ar["is_dont_know"]:
                    weekly_map[key]["dont_know"] += 1
                else:
                    weekly_map[key]["solved"] += 1
            hourly_activity[dt.hour] += 1

        skip_rows = conn.execute(
            "SELECT skipped_at, target_key, escalation_level FROM skip_logs WHERE skipped_at >= ? ORDER BY skipped_at DESC",
            (week_start,),
        ).fetchall()
        for sr in skip_rows:
            dt = parse_iso(sr["skipped_at"])
            if not dt:
                continue
            key = dt.date().isoformat()
            if key in weekly_map:
                weekly_map[key]["skipped"] += 1
            hourly_activity[dt.hour] += 1

        game_rows = conn.execute(
            "SELECT created_at, exe_name, action FROM game_events WHERE created_at >= ? ORDER BY created_at DESC",
            (week_start,),
        ).fetchall()
        for gr in game_rows:
            dt = parse_iso(gr["created_at"])
            if dt:
                hourly_activity[dt.hour] += 1

        weekly_daily = [
            {
                "date": date_str,
                "day_label": day_labels[vals["weekday"]],
                "solved": vals["solved"],
                "skipped": vals["skipped"],
                "dont_know": vals["dont_know"],
            }
            for date_str, vals in weekly_map.items()
        ]

        # Build recent_logs (up to 8 most recent events across attempts, skips, game events)
        combined_logs: list[tuple[str, dict[str, str]]] = []
        for ar in attempt_rows[:8]:
            if ar["is_dont_know"]:
                combined_logs.append(
                    (
                        ar["attempted_at"],
                        {
                            "time": ar["attempted_at"],
                            "target": ar["subject_name"],
                            "kind": "dont_know",
                            "detail": f"{ar['subject_name']} 모르겠음 → 복습장 등록",
                        },
                    )
                )
            else:
                status = "정답" if ar["is_correct"] else "오답"
                combined_logs.append(
                    (
                        ar["attempted_at"],
                        {
                            "time": ar["attempted_at"],
                            "target": ar["subject_name"],
                            "kind": "solved",
                            "detail": f"{ar['subject_name']} 퀴즈 풀이 ({status})",
                        },
                    )
                )
        for sr in skip_rows[:8]:
            combined_logs.append(
                (
                    sr["skipped_at"],
                    {
                        "time": sr["skipped_at"],
                        "target": sr["target_key"],
                        "kind": "skipped",
                        "detail": f"{sr['target_key']} {sr['escalation_level']}단계 무시하기 (+1)",
                    },
                )
            )
        for gr in game_rows[:8]:
            is_cancel = gr["action"] == "cancelled"
            combined_logs.append(
                (
                    gr["created_at"],
                    {
                        "time": gr["created_at"],
                        "target": gr["exe_name"],
                        "kind": "game_cancelled" if is_cancel else "game_proceeded",
                        "detail": (
                            f"{gr['exe_name']} 실행 취소하고 학습 전환"
                            if is_cancel
                            else f"{gr['exe_name']} 확인 후 실행 계속"
                        ),
                    },
                )
            )
        combined_logs.sort(key=lambda x: x[0], reverse=True)
        recent_logs = [entry for _, entry in combined_logs[:8]]

        return {
            "today_solved": today_solved,
            "today_correct": today_correct,
            "today_wrong": today_wrong,
            "today_dont_know": today_dont_know,
            "week_solved": week_solved,
            "week_wrong": week_wrong,
            "week_dont_know": week_dont_know,
            "total_dont_know": total_dont_know,
            "week_accuracy": week_accuracy,
            "defended_count": defended_count,
            "today_skip_count": today_skip,
            "week_skip_count": week_skip,
            "total_skip_count": total_skip,
            "today_game_proceeded": today_game_proceeded,
            "today_game_cancelled": today_game_cancelled,
            "by_subject": by_subject,
            "roast_level": roast_level,
            "roast_message": roast_message,
            "weekly_daily": weekly_daily,
            "hourly_activity": hourly_activity,
            "recent_logs": recent_logs,
        }
    finally:
        conn.close()


@app.get("/api/sync/pack")
def sync_pack(limit: int = Query(150, ge=1, le=500)):
    """Lightweight text-only quiz pack for Android offline grading (<200 KB typical)."""
    conn = get_connection()
    try:
        rows = conn.execute(
            """
            SELECT q.*, s.code AS subject_code, s.name AS subject_name
            FROM questions q
            JOIN subjects s ON s.id = q.subject_id
            WHERE NOT (
                s.code IN ('Japanese', 'English')
                AND (
                    q.question_type = 'short_answer'
                    OR (q.question_type = 'listening' AND q.choices_json IS NULL AND q.word_blocks_json IS NULL)
                )
            )
            ORDER BY q.id ASC
            LIMIT ?
            """,
            (limit,),
        ).fetchall()

        items = []
        for r in rows:
            raw_choices = json.loads(r["choices_json"]) if r["choices_json"] else None
            raw_blocks = json.loads(r["word_blocks_json"]) if r["word_blocks_json"] else None
            shuffled_blocks, shuffled_choices = shuffle_question_options(
                word_blocks=raw_blocks,
                choices=raw_choices,
                answer=r["answer"],
            )
            items.append(
                {
                    "id": int(r["id"]),
                    "subject_code": r["subject_code"],
                    "subject_name": r["subject_name"],
                    "question_type": r["question_type"],
                    "prompt": r["prompt"],
                    "furigana_prompt": r["furigana_prompt"],
                    "hint": r["hint"],
                    "tts_text": r["tts_text"],
                    "tts_lang": r["tts_lang"],
                    "choices": shuffled_choices,
                    "word_blocks": shuffled_blocks,
                    "word_block_readings": json.loads(r["word_block_readings_json"]) if r["word_block_readings_json"] else None,
                    "answer": r["answer"],
                    "explanation": r["explanation"],
                    "difficulty": int(r["difficulty"]),
                    "tags": json.loads(r["tags_json"]) if r["tags_json"] else [],
                    "language_part": r["language_part"],
                    "is_self_graded": bool(r["is_self_graded"]),
                    "self_grade_solution": r["self_grade_solution"],
                    "verification_status": r["verification_status"] or "verified",
                    "references": _parse_references(r["references_json"]),
                    "consensus_note": r["consensus_note"] or "",
                }
            )
        return {
            "generated_at": utc_now_iso(),
            "count": len(items),
            "questions": items,
        }
    finally:
        conn.close()


@app.post("/api/sync/upload")
def sync_upload(payload: SyncUploadRequest):
    conn = get_connection()
    try:
        now = datetime.now(timezone.utc)
        synced_attempts = 0
        synced_skips = 0

        for item in payload.attempts:
            exists = conn.execute(
                "SELECT id FROM questions WHERE id = ?",
                (item.question_id,),
            ).fetchone()
            if not exists:
                continue
            attempted_at = item.attempted_at or now.isoformat()
            is_dk = bool(item.is_dont_know)
            conn.execute(
                """
                INSERT INTO attempts (
                    question_id, is_correct, is_dont_know, similarity_score, user_answer,
                    self_grade, elapsed_ms, attempted_at
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    item.question_id,
                    0 if is_dk else (1 if item.is_correct else 0),
                    1 if is_dk else 0,
                    0.0 if is_dk else (1.0 if item.is_correct else 0.0),
                    None if is_dk else item.user_answer,
                    None if is_dk else item.self_grade,
                    item.elapsed_ms,
                    attempted_at,
                ),
            )
            rs_row = conn.execute(
                "SELECT ease_factor, interval_days, repetitions, wrong_count, COALESCE(dont_know_count, 0) AS dont_know_count FROM review_schedule WHERE question_id = ?",
                (item.question_id,),
            ).fetchone()
            ef = float(rs_row["ease_factor"]) if rs_row else 2.5
            interval = float(rs_row["interval_days"]) if rs_row else 0.0
            reps = int(rs_row["repetitions"]) if rs_row else 0
            wrong_cnt = int(rs_row["wrong_count"]) if rs_row else 0
            dk_cnt = int(rs_row["dont_know_count"]) if rs_row else 0
            new_ef, new_interval, new_reps, new_wrong, new_dk, next_review_at = update_sm2(
                ef,
                interval,
                reps,
                wrong_cnt,
                False if is_dk else item.is_correct,
                None if is_dk else item.self_grade,
                now=now,
                dont_know_count=dk_cnt,
                is_dont_know=is_dk,
            )
            conn.execute(
                """
                INSERT INTO review_schedule (
                    question_id, ease_factor, interval_days, repetitions,
                    wrong_count, dont_know_count, next_review_at
                )
                VALUES (?, ?, ?, ?, ?, ?, ?)
                ON CONFLICT(question_id) DO UPDATE SET
                    ease_factor=excluded.ease_factor,
                    interval_days=excluded.interval_days,
                    repetitions=excluded.repetitions,
                    wrong_count=excluded.wrong_count,
                    dont_know_count=excluded.dont_know_count,
                    next_review_at=excluded.next_review_at
                """,
                (item.question_id, new_ef, new_interval, new_reps, new_wrong, new_dk, next_review_at),
            )
            synced_attempts += 1

        for skip in payload.skips:
            conn.execute(
                """
                INSERT INTO skip_logs (target_key, target_type, reason, escalation_level, skipped_at)
                VALUES (?, ?, ?, ?, ?)
                """,
                (
                    skip.target,
                    skip.target_type,
                    skip.reason,
                    skip.escalation_level,
                    skip.skipped_at or now.isoformat(),
                ),
            )
            synced_skips += 1

        conn.commit()
        return {
            "ok": True,
            "synced_attempts": synced_attempts,
            "synced_skips": synced_skips,
        }
    finally:
        conn.close()


@app.get("/api/settings")
def get_settings():
    conn = get_connection()
    try:
        return get_all_settings(conn)
    finally:
        conn.close()


@app.put("/api/settings")
def update_settings(payload: SettingsUpdateRequest):
    conn = get_connection()
    try:
        data = payload.model_dump(exclude_none=True)
        extra = data.pop("extra", None)
        for key, value in data.items():
            set_setting(conn, key, value)
        if isinstance(extra, dict):
            for key, value in extra.items():
                set_setting(conn, key, value)
        conn.commit()
        return get_all_settings(conn)
    finally:
        conn.close()
