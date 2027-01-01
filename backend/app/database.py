from __future__ import annotations

import json
import sqlite3
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

from .config import DB_PATH, DEFAULT_SETTINGS, SUBJECTS
from .seed_data import SEED_MATERIALS, SEED_QUESTIONS
from .seed_references import get_seed_reference

SCHEMA_SQL = """
CREATE TABLE IF NOT EXISTS subjects (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    code TEXT NOT NULL UNIQUE,
    name TEXT NOT NULL,
    description TEXT NOT NULL DEFAULT ''
);

CREATE TABLE IF NOT EXISTS materials (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    subject_id INTEGER NOT NULL,
    title TEXT NOT NULL,
    source_type TEXT NOT NULL DEFAULT 'note',
    content TEXT NOT NULL,
    created_at TEXT NOT NULL,
    FOREIGN KEY (subject_id) REFERENCES subjects(id)
);

CREATE TABLE IF NOT EXISTS questions (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    subject_id INTEGER NOT NULL,
    material_id INTEGER,
    question_type TEXT NOT NULL DEFAULT 'mcq',
    prompt TEXT NOT NULL,
    furigana_prompt TEXT,
    hint TEXT,
    tts_text TEXT,
    tts_lang TEXT,
    choices_json TEXT,
    word_blocks_json TEXT,
    word_block_readings_json TEXT,
    answer TEXT NOT NULL,
    explanation TEXT NOT NULL DEFAULT '',
    difficulty INTEGER NOT NULL DEFAULT 1,
    tags_json TEXT NOT NULL DEFAULT '[]',
    language_part TEXT,
    source TEXT NOT NULL DEFAULT 'seed',
    is_self_graded INTEGER NOT NULL DEFAULT 0,
    self_grade_solution TEXT,
    references_json TEXT,
    consensus_note TEXT,
    verification_status TEXT NOT NULL DEFAULT 'verified',
    created_at TEXT NOT NULL,
    FOREIGN KEY (subject_id) REFERENCES subjects(id),
    FOREIGN KEY (material_id) REFERENCES materials(id)
);

CREATE TABLE IF NOT EXISTS attempts (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    question_id INTEGER NOT NULL,
    is_correct INTEGER NOT NULL,
    is_dont_know INTEGER NOT NULL DEFAULT 0,
    similarity_score REAL NOT NULL DEFAULT 0.0,
    user_answer TEXT,
    self_grade TEXT,
    elapsed_ms INTEGER NOT NULL DEFAULT 0,
    attempted_at TEXT NOT NULL,
    FOREIGN KEY (question_id) REFERENCES questions(id)
);

CREATE TABLE IF NOT EXISTS review_schedule (
    question_id INTEGER PRIMARY KEY,
    ease_factor REAL NOT NULL DEFAULT 2.5,
    interval_days REAL NOT NULL DEFAULT 0.0,
    repetitions INTEGER NOT NULL DEFAULT 0,
    wrong_count INTEGER NOT NULL DEFAULT 0,
    dont_know_count INTEGER NOT NULL DEFAULT 0,
    next_review_at TEXT,
    FOREIGN KEY (question_id) REFERENCES questions(id)
);

CREATE TABLE IF NOT EXISTS gate_sessions (
    target_key TEXT NOT NULL,
    target_type TEXT NOT NULL,
    escalation_level INTEGER NOT NULL DEFAULT 1,
    unlocked_until TEXT,
    updated_at TEXT NOT NULL,
    PRIMARY KEY (target_key, target_type)
);

CREATE TABLE IF NOT EXISTS skip_logs (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    target_key TEXT NOT NULL,
    target_type TEXT NOT NULL DEFAULT 'web',
    reason TEXT NOT NULL DEFAULT '',
    escalation_level INTEGER NOT NULL DEFAULT 1,
    skipped_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS game_events (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    exe_name TEXT NOT NULL,
    action TEXT NOT NULL,
    created_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS settings (
    key TEXT PRIMARY KEY,
    value TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_attempts_question ON attempts(question_id);
CREATE INDEX IF NOT EXISTS idx_attempts_time ON attempts(attempted_at);
CREATE INDEX IF NOT EXISTS idx_skip_logs_time ON skip_logs(skipped_at);
CREATE INDEX IF NOT EXISTS idx_game_events_time ON game_events(created_at);
CREATE INDEX IF NOT EXISTS idx_review_next ON review_schedule(next_review_at);
"""


def utc_now_iso() -> str:
    return datetime.now(timezone.utc).isoformat()


def get_connection(db_path: Path | None = None) -> sqlite3.Connection:
    path = db_path or DB_PATH
    path.parent.mkdir(parents=True, exist_ok=True)
    conn = sqlite3.connect(str(path), check_same_thread=False)
    conn.row_factory = sqlite3.Row
    conn.execute("PRAGMA foreign_keys = ON;")
    conn.execute("PRAGMA journal_mode = WAL;")
    return conn


def init_db(db_path: Path | None = None) -> None:
    conn = get_connection(db_path)
    try:
        conn.executescript(SCHEMA_SQL)
        now_iso = utc_now_iso()

        # Seed subjects
        for code, name, description in SUBJECTS:
            conn.execute(
                """
                INSERT INTO subjects (code, name, description)
                VALUES (?, ?, ?)
                ON CONFLICT(code) DO UPDATE SET name=excluded.name, description=excluded.description
                """,
                (code, name, description),
            )

        # Seed default settings (do not overwrite existing user values)
        for key, value in DEFAULT_SETTINGS.items():
            conn.execute(
                "INSERT OR IGNORE INTO settings (key, value) VALUES (?, ?)",
                (key, json.dumps(value, ensure_ascii=False)),
            )

        # Build subject id map
        subject_rows = conn.execute("SELECT id, code FROM subjects").fetchall()
        subject_map = {row["code"]: row["id"] for row in subject_rows}

        # Seed materials if empty, and idempotently ensure Quantum material exists
        mat_count = conn.execute("SELECT COUNT(*) FROM materials").fetchone()[0]
        if mat_count == 0:
            for mat in SEED_MATERIALS:
                sid = subject_map.get(mat["subject_code"])
                if sid is None:
                    continue
                conn.execute(
                    """
                    INSERT INTO materials (subject_id, title, source_type, content, created_at)
                    VALUES (?, ?, ?, ?, ?)
                    """,
                    (sid, mat["title"], mat["source_type"], mat["content"], now_iso),
                )
        elif "Quantum" in subject_map:
            q_mat_cnt = conn.execute(
                "SELECT COUNT(*) FROM materials WHERE subject_id = ?",
                (subject_map["Quantum"],),
            ).fetchone()[0]
            if q_mat_cnt == 0:
                for mat in SEED_MATERIALS:
                    if mat["subject_code"] == "Quantum":
                        conn.execute(
                            """
                            INSERT INTO materials (subject_id, title, source_type, content, created_at)
                            VALUES (?, ?, ?, ?, ?)
                            """,
                            (subject_map["Quantum"], mat["title"], mat["source_type"], mat["content"], now_iso),
                        )

        # Idempotent column migrations for existing DBs
        existing_cols = {
            row["name"] for row in conn.execute("PRAGMA table_info(questions)").fetchall()
        }
        if "hint" not in existing_cols:
            conn.execute("ALTER TABLE questions ADD COLUMN hint TEXT;")
        if "word_block_readings_json" not in existing_cols:
            conn.execute("ALTER TABLE questions ADD COLUMN word_block_readings_json TEXT;")
        if "references_json" not in existing_cols:
            conn.execute("ALTER TABLE questions ADD COLUMN references_json TEXT;")
        if "consensus_note" not in existing_cols:
            conn.execute("ALTER TABLE questions ADD COLUMN consensus_note TEXT;")
        if "verification_status" not in existing_cols:
            conn.execute(
                "ALTER TABLE questions ADD COLUMN verification_status TEXT NOT NULL DEFAULT 'verified';"
            )
        if "language_part" not in existing_cols:
            conn.execute("ALTER TABLE questions ADD COLUMN language_part TEXT;")

        attempt_cols = {
            row["name"] for row in conn.execute("PRAGMA table_info(attempts)").fetchall()
        }
        if "is_dont_know" not in attempt_cols:
            conn.execute("ALTER TABLE attempts ADD COLUMN is_dont_know INTEGER NOT NULL DEFAULT 0;")

        rs_cols = {
            row["name"] for row in conn.execute("PRAGMA table_info(review_schedule)").fetchall()
        }
        if "dont_know_count" not in rs_cols:
            conn.execute("ALTER TABLE review_schedule ADD COLUMN dont_know_count INTEGER NOT NULL DEFAULT 0;")

        # Seed questions if empty, otherwise idempotently sync seed hints/furigana/citations in-place
        q_count = conn.execute("SELECT COUNT(*) FROM questions").fetchone()[0]
        if q_count == 0:
            for q in SEED_QUESTIONS:
                sid = subject_map.get(str(q["subject_code"]))
                if sid is None:
                    continue
                readings = q.get("word_block_readings")
                ref_bundle = get_seed_reference(str(q["prompt"]), str(q["tts_text"]) if q.get("tts_text") else None)
                refs = ref_bundle["references"] if ref_bundle else []
                consensus = str(ref_bundle["consensus_note"]) if ref_bundle else ""
                conn.execute(
                    """
                    INSERT INTO questions (
                        subject_id, material_id, question_type, prompt, furigana_prompt,
                        hint, tts_text, tts_lang, choices_json, word_blocks_json,
                        word_block_readings_json, answer, explanation, difficulty, tags_json,
                        language_part, source, is_self_graded, self_grade_solution,
                        references_json, consensus_note, verification_status, created_at
                    ) VALUES (?, NULL, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'seed', ?, ?, ?, ?, 'verified', ?)
                    """,
                    (
                        sid,
                        q["question_type"],
                        q["prompt"],
                        q["furigana_prompt"],
                        q.get("hint"),
                        q["tts_text"],
                        q["tts_lang"],
                        json.dumps(q["choices"], ensure_ascii=False) if q["choices"] is not None else None,
                        json.dumps(q["word_blocks"], ensure_ascii=False) if q["word_blocks"] is not None else None,
                        json.dumps(readings, ensure_ascii=False) if readings is not None else None,
                        q["answer"],
                        q["explanation"],
                        q["difficulty"],
                        json.dumps(q["tags"], ensure_ascii=False),
                        q.get("language_part"),
                        1 if q["is_self_graded"] else 0,
                        q["self_grade_solution"],
                        json.dumps(refs, ensure_ascii=False),
                        consensus,
                        now_iso,
                    ),
                )
        else:
            # In-place seed sync preserving IDs, attempts, skip_logs, game_events, and review_schedule
            # Match across ALL subjects so Quantum items previously under Physics move to Quantum cleanly!
            for q in SEED_QUESTIONS:
                sid = subject_map.get(str(q["subject_code"]))
                if sid is None:
                    continue
                readings = q.get("word_block_readings")
                ref_bundle = get_seed_reference(str(q["prompt"]), str(q["tts_text"]) if q.get("tts_text") else None)
                refs = ref_bundle["references"] if ref_bundle else []
                consensus = str(ref_bundle["consensus_note"]) if ref_bundle else ""
                tts_text = q.get("tts_text")

                if tts_text:
                    cur = conn.execute(
                        """
                        UPDATE questions
                        SET
                            subject_id = ?,
                            question_type = ?,
                            prompt = ?,
                            furigana_prompt = ?,
                            hint = ?,
                            choices_json = ?,
                            word_blocks_json = ?,
                            word_block_readings_json = ?,
                            answer = ?,
                            explanation = ?,
                            tags_json = ?,
                            language_part = ?,
                            references_json = ?,
                            consensus_note = ?,
                            verification_status = 'verified'
                        WHERE source = 'seed' AND tts_text = ?
                        """,
                        (
                            sid,
                            q["question_type"],
                            q["prompt"],
                            q["furigana_prompt"],
                            q.get("hint"),
                            json.dumps(q["choices"], ensure_ascii=False) if q["choices"] is not None else None,
                            json.dumps(q["word_blocks"], ensure_ascii=False) if q["word_blocks"] is not None else None,
                            json.dumps(readings, ensure_ascii=False) if readings is not None else None,
                            q["answer"],
                            q["explanation"],
                            json.dumps(q["tags"], ensure_ascii=False),
                            q.get("language_part"),
                            json.dumps(refs, ensure_ascii=False),
                            consensus,
                            tts_text,
                        ),
                    )
                else:
                    cur = conn.execute(
                        """
                        UPDATE questions
                        SET
                            subject_id = ?,
                            question_type = ?,
                            prompt = ?,
                            furigana_prompt = ?,
                            hint = ?,
                            choices_json = ?,
                            word_blocks_json = ?,
                            word_block_readings_json = ?,
                            answer = ?,
                            explanation = ?,
                            tags_json = ?,
                            language_part = ?,
                            references_json = ?,
                            consensus_note = ?,
                            verification_status = 'verified'
                        WHERE source = 'seed' AND prompt = ?
                        """,
                        (
                            sid,
                            q["question_type"],
                            q["prompt"],
                            q["furigana_prompt"],
                            q.get("hint"),
                            json.dumps(q["choices"], ensure_ascii=False) if q["choices"] is not None else None,
                            json.dumps(q["word_blocks"], ensure_ascii=False) if q["word_blocks"] is not None else None,
                            json.dumps(readings, ensure_ascii=False) if readings is not None else None,
                            q["answer"],
                            q["explanation"],
                            json.dumps(q["tags"], ensure_ascii=False),
                            q.get("language_part"),
                            json.dumps(refs, ensure_ascii=False),
                            consensus,
                            q["prompt"],
                        ),
                    )
                    if cur.rowcount == 0:
                        cur = conn.execute(
                            """
                            UPDATE questions
                            SET
                                subject_id = ?,
                                question_type = ?,
                                prompt = ?,
                                furigana_prompt = ?,
                                hint = ?,
                                choices_json = ?,
                                word_blocks_json = ?,
                                word_block_readings_json = ?,
                                answer = ?,
                                explanation = ?,
                                tags_json = ?,
                                language_part = ?,
                                references_json = ?,
                                consensus_note = ?,
                                verification_status = 'verified'
                            WHERE source = 'seed' AND answer = ? AND question_type = ?
                            """,
                            (
                                sid,
                                q["question_type"],
                                q["prompt"],
                                q["furigana_prompt"],
                                q.get("hint"),
                                json.dumps(q["choices"], ensure_ascii=False) if q["choices"] is not None else None,
                                json.dumps(q["word_blocks"], ensure_ascii=False) if q["word_blocks"] is not None else None,
                                json.dumps(readings, ensure_ascii=False) if readings is not None else None,
                                q["answer"],
                                q["explanation"],
                                json.dumps(q["tags"], ensure_ascii=False),
                                q.get("language_part"),
                                json.dumps(refs, ensure_ascii=False),
                                consensus,
                                q["answer"],
                                q["question_type"],
                            ),
                        )

                # Insert newly added seed questions if not present yet
                if cur.rowcount == 0:
                    conn.execute(
                        """
                        INSERT INTO questions (
                            subject_id, material_id, question_type, prompt, furigana_prompt,
                            hint, tts_text, tts_lang, choices_json, word_blocks_json,
                            word_block_readings_json, answer, explanation, difficulty, tags_json,
                            language_part, source, is_self_graded, self_grade_solution,
                            references_json, consensus_note, verification_status, created_at
                        ) VALUES (?, NULL, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'seed', ?, ?, ?, ?, 'verified', ?)
                        """,
                        (
                            sid,
                            q["question_type"],
                            q["prompt"],
                            q["furigana_prompt"],
                            q.get("hint"),
                            q["tts_text"],
                            q["tts_lang"],
                            json.dumps(q["choices"], ensure_ascii=False) if q["choices"] is not None else None,
                            json.dumps(q["word_blocks"], ensure_ascii=False) if q["word_blocks"] is not None else None,
                            json.dumps(readings, ensure_ascii=False) if readings is not None else None,
                            q["answer"],
                            q["explanation"],
                            q["difficulty"],
                            json.dumps(q["tags"], ensure_ascii=False),
                            q.get("language_part"),
                            1 if q["is_self_graded"] else 0,
                            q["self_grade_solution"],
                            json.dumps(refs, ensure_ascii=False),
                            consensus,
                            now_iso,
                        ),
                    )

        conn.commit()
    finally:
        conn.close()


def get_all_settings(conn: sqlite3.Connection) -> dict[str, Any]:
    rows = conn.execute("SELECT key, value FROM settings").fetchall()
    result: dict[str, Any] = dict(DEFAULT_SETTINGS)
    for row in rows:
        try:
            result[row["key"]] = json.loads(row["value"])
        except json.JSONDecodeError:
            result[row["key"]] = row["value"]
    return result


def set_setting(conn: sqlite3.Connection, key: str, value: Any) -> None:
    conn.execute(
        """
        INSERT INTO settings (key, value) VALUES (?, ?)
        ON CONFLICT(key) DO UPDATE SET value=excluded.value
        """,
        (key, json.dumps(value, ensure_ascii=False)),
    )
