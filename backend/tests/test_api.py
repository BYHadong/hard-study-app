from __future__ import annotations

import json
from datetime import datetime, timedelta, timezone
from pathlib import Path
from unittest.mock import AsyncMock, patch

import pytest
from fastapi.testclient import TestClient

from app import config, database, main
from app.grading import compute_similarity, grade_answer, katakana_to_hiragana, normalize_text
from app.llm import OllamaProvider


@pytest.fixture()
def client(tmp_path: Path, monkeypatch: pytest.MonkeyPatch):
    test_db = tmp_path / "test_study.db"
    monkeypatch.setattr(config, "DB_PATH", test_db)
    monkeypatch.setattr(database, "DB_PATH", test_db)
    database.init_db(test_db)
    with TestClient(main.app) as c:
        yield c


def test_health_and_seed_counts(client: TestClient):
    with patch.object(OllamaProvider, "list_models", new=AsyncMock(return_value=(True, ["gemma4:e4b"]))):
        resp = client.get("/api/health")
    assert resp.status_code == 200
    data = resp.json()
    assert data["status"] == "ok"
    assert data["version"] == "1.1.0"
    assert data["ollama_available"] is True
    assert data["ollama_model"] == "gemma4:e4b"
    assert data["ollama_model_pulled"] is True
    assert data["question_count"] == 90

    subj_resp = client.get("/api/subjects")
    assert subj_resp.status_code == 200
    counts = {s["code"]: s["question_count"] for s in subj_resp.json()["subjects"]}
    assert counts["Japanese"] == 32
    assert counts["English"] == 30
    assert counts["CS"] == 10
    assert counts["Physics"] == 10
    assert counts["Quantum"] == 8


def test_quiz_next_hides_answer_and_history_and_respects_silent_mode(client: TestClient):
    resp = client.get("/api/quiz/next?count=20&subject=Japanese&silent_mode=true")
    assert resp.status_code == 200
    questions = resp.json()["questions"]
    assert len(questions) > 0
    for q in questions:
        assert q["question_type"] not in ("speaking", "listening")
        assert "answer" not in q
        assert "wrong_count" not in q
        assert "previous_attempts" not in q
        assert "history_reminder" not in q

    # Check speaking and listening exist when silent_mode=false
    resp_all = client.get("/api/quiz/next?count=20&subject=Japanese&silent_mode=false")
    types = {q["question_type"] for q in resp_all.json()["questions"]}
    assert "speaking" in types
    assert "listening" in types
    assert "word_blocks" in types
    assert "mcq" in types


def test_katakana_hiragana_and_speaking_similarity():
    assert katakana_to_hiragana("アーカイブ") == "あーかいぶ"
    assert normalize_text("今夜の配信、楽しみです！") == "今夜の配信楽しみです"
    # Kana vs Katakana exact normalized match
    assert compute_similarity("グッツ", "ぐっつ") == 1.0
    # Speaking pass against furigana_prompt even when STT outputs hiragana instead of kanji
    is_ok, score = grade_answer(
        question_type="speaking",
        answer="今夜の配信、楽しみです！",
        furigana_prompt="こんやのはいしんたのしみです",
        user_answer=None,
        self_grade=None,
        spoken_transcript="こんやのはいしんたのしみです",
    )
    assert is_ok is True
    assert score == 1.0


def test_submit_history_reminder_and_wrong_notes_and_sm2_priority(client: TestClient):
    # Pick a Japanese MCQ question
    pack = client.get("/api/sync/pack?limit=150").json()["questions"]
    jp_mcq = next(q for q in pack if q["subject_code"] == "Japanese" and q["question_type"] == "mcq")
    qid = jp_mcq["id"]

    # First attempt: wrong
    r1 = client.post(
        "/api/quiz/submit",
        json={"question_id": qid, "user_answer": "완전히 틀린 답", "elapsed_ms": 1200},
    )
    assert r1.status_code == 200
    d1 = r1.json()
    assert d1["is_correct"] is False
    assert d1["history_reminder"]["previous_attempts"] == 0
    assert d1["history_reminder"]["previous_wrong_count"] == 0
    assert "처음 풀어본 문제" in d1["history_reminder"]["message"]

    # Second attempt: correct -> history reminder must reflect PRIOR 1 attempt / 1 wrong!
    r2 = client.post(
        "/api/quiz/submit",
        json={"question_id": qid, "user_answer": jp_mcq["answer"], "elapsed_ms": 900},
    )
    assert r2.status_code == 200
    d2 = r2.json()
    assert d2["is_correct"] is True
    assert d2["history_reminder"]["previous_attempts"] == 1
    assert d2["history_reminder"]["previous_wrong_count"] == 1
    assert "1번 틀렸던 문제" in d2["history_reminder"]["message"]

    # Verify wrong-notes contains it
    wn = client.get("/api/wrong-notes?subject=Japanese").json()["items"]
    assert any(item["question_id"] == qid and item["wrong_count"] == 1 for item in wn)

    # Backdate next_review_at to verify due SM-2 review gets prioritized first
    conn = database.get_connection()
    past = (datetime.now(timezone.utc) - timedelta(hours=2)).isoformat()
    conn.execute("UPDATE review_schedule SET next_review_at = ? WHERE question_id = ?", (past, qid))
    conn.commit()
    conn.close()

    next_q = client.get("/api/quiz/next?count=1&subject=Japanese").json()["questions"][0]
    assert next_q["id"] == qid


def test_speaking_submit_via_api_and_self_grade(client: TestClient):
    pack = client.get("/api/sync/pack?limit=150").json()["questions"]
    sp_q = next(q for q in pack if q["subject_code"] == "Japanese" and q["question_type"] == "speaking")

    # Submit spoken transcript in hiragana (matching furigana_prompt)
    resp = client.post(
        "/api/quiz/submit",
        json={
            "question_id": sp_q["id"],
            "spoken_transcript": sp_q["furigana_prompt"],
            "elapsed_ms": 2300,
        },
    )
    assert resp.status_code == 200
    assert resp.json()["is_correct"] is True
    assert resp.json()["similarity_score"] >= 0.82

    # Self-grade Physics card
    phys_sg = next(q for q in pack if q["subject_code"] == "Physics" and q["question_type"] == "self_grade")
    r_hard = client.post(
        "/api/quiz/submit",
        json={"question_id": phys_sg["id"], "self_grade": "hard", "elapsed_ms": 4000},
    )
    assert r_hard.status_code == 200
    assert r_hard.json()["is_correct"] is True

    r_again = client.post(
        "/api/quiz/submit",
        json={"question_id": phys_sg["id"], "self_grade": "again", "elapsed_ms": 3000},
    )
    assert r_again.status_code == 200
    assert r_again.json()["is_correct"] is False


def test_gate_escalation_reset_and_skip(client: TestClient):
    c0 = client.get("/api/gate/check?target=youtube.com&target_type=web").json()
    assert c0["is_blocked_target"] is True
    assert c0["unlocked"] is False
    assert c0["escalation_level"] == 1
    assert c0["required_questions"] == 1

    # Level 1 -> unlock -> becomes level 2 (2 questions)
    u1 = client.post(
        "/api/gate/unlock",
        json={"target": "youtube.com", "target_type": "web", "solved_question_ids": [1], "duration_minutes": 15},
    ).json()
    assert u1["unlocked"] is True
    assert u1["escalation_level"] == 2
    assert u1["required_questions"] == 2

    # Level 2 -> unlock -> becomes level 3 (3 questions)
    u2 = client.post(
        "/api/gate/unlock",
        json={"target": "youtube.com", "target_type": "web", "solved_question_ids": [1, 2], "duration_minutes": 15},
    ).json()
    assert u2["escalation_level"] == 3
    assert u2["required_questions"] == 3

    # Simulate > 2h after unlock expiry -> resets to level 1
    conn = database.get_connection()
    expired = (datetime.now(timezone.utc) - timedelta(hours=3)).isoformat()
    conn.execute(
        "UPDATE gate_sessions SET unlocked_until = ? WHERE target_key = 'youtube.com' AND target_type = 'web'",
        (expired,),
    )
    conn.commit()
    conn.close()

    c_reset = client.get("/api/gate/check?target=youtube.com&target_type=web").json()
    assert c_reset["unlocked"] is False
    assert c_reset["escalation_level"] == 1
    assert c_reset["required_questions"] == 1

    # Skip logs and returns Korean roast message
    sk = client.post(
        "/api/gate/skip",
        json={"target": "laftel.net", "target_type": "web", "reason": "잠깐 쉬기"},
    ).json()
    assert sk["unlocked"] is True
    assert sk["remaining_seconds"] == 900
    assert sk["today_skip_count"] == 1
    assert sk["week_skip_count"] == 1
    assert len(sk["roast_message"]) > 5


def test_game_event_and_stats_summary(client: TestClient):
    g1 = client.post("/api/game/event", json={"exe_name": "VALORANT-Win64-Shipping.exe", "action": "cancelled"}).json()
    assert g1["ok"] is True
    assert g1["today_game_cancelled"] == 1
    assert g1["today_game_proceeded"] == 0

    g2 = client.post("/api/game/event", json={"exe_name": "LeagueClient.exe", "action": "proceeded"}).json()
    assert g2["today_game_proceeded"] == 1

    client.post("/api/gate/skip", json={"target": "youtube.com", "target_type": "web", "reason": ""})

    st = client.get("/api/stats/summary").json()
    assert st["today_game_cancelled"] == 1
    assert st["today_game_proceeded"] == 1
    assert st["today_skip_count"] == 1
    assert st["week_skip_count"] == 1
    assert "by_subject" in st
    assert "roast_message" in st
    assert isinstance(st["roast_level"], int)


def test_materials_settings_sync_and_ollama_keep_alive_zero(client: TestClient):
    # Materials CRUD
    mat = client.post(
        "/api/materials",
        json={
            "subject_code": "CS",
            "title": "운영체제 노트",
            "source_type": "markdown",
            "content": "뮤텍스와 세마포어의 차이 정리",
        },
    ).json()
    assert mat["id"] > 0
    mats = client.get("/api/materials?subject=CS").json()["materials"]
    assert any(m["title"] == "운영체제 노트" for m in mats)

    # Settings GET/PUT
    s_put = client.put(
        "/api/settings",
        json={"home_wifi_ssid": "MyHome5G", "unlock_minutes": 20},
    ).json()
    assert s_put["home_wifi_ssid"] == "MyHome5G"
    assert s_put["unlock_minutes"] == 20
    s_get = client.get("/api/settings").json()
    assert s_get["home_wifi_ssid"] == "MyHome5G"

    # Sync pack size < 200 KB
    pack_resp = client.get("/api/sync/pack?limit=150")
    assert pack_resp.status_code == 200
    assert len(pack_resp.content) < 200 * 1024
    pack_data = pack_resp.json()
    assert pack_data["count"] >= 40
    first_q = pack_data["questions"][0]
    assert "answer" in first_q
    assert "explanation" in first_q

    # Sync upload
    up = client.post(
        "/api/sync/upload",
        json={
            "attempts": [{"question_id": first_q["id"], "is_correct": True, "elapsed_ms": 1500}],
            "skips": [{"target": "net.laftel.app", "target_type": "app", "reason": "offline"}],
        },
    ).json()
    assert up["ok"] is True
    assert up["synced_attempts"] == 1
    assert up["synced_skips"] == 1

    # Mock two-stage Ollama generation + programmatic multi-source retrieval
    captured_payloads = []

    async def fake_post(self, url, json=None, **kwargs):
        captured_payloads.append(json)
        is_stage_a = len(captured_payloads) == 1

        class FakeResp:
            status_code = 200

            def raise_for_status(self):
                pass

            def json(self):
                if is_stage_a:
                    return {
                        "message": {
                            "content": '[{"query_en":"Deadlock computer science","query_local":"교착 상태","concept_focus":"데드락 조건"}]'
                        }
                    }
                return {
                    "message": {
                        "content": '{"question_type":"mcq","prompt":"테스트 문제","furigana_prompt":null,"hint":"힌트입니다","tts_text":null,"tts_lang":null,"choices":["A","B","C","D"],"word_blocks":null,"answer":"A","explanation":"설명","consensus_note":"세 출처 모두 일치합니다.","agreed_source_indices":[0,1,2],"difficulty":1,"tags":["test"],"is_self_graded":false,"self_grade_solution":null}'
                    }
                }

        return FakeResp()

    fake_sources = [
        {"provider": "Wikipedia (EN)", "title": "Deadlock", "url": "https://en.wikipedia.org/wiki/Deadlock_(computer_science)", "snippet": "Coffman conditions"},
        {"provider": "MDN Web Docs", "title": "Deadlock Glossary", "url": "https://developer.mozilla.org/en-US/docs/Glossary/Deadlock", "snippet": "Computing state"},
        {"provider": "OpenAlex", "title": "System Deadlocks", "url": "https://openalex.org/W2146241712", "snippet": "4 conditions"},
    ]

    with (
        patch.object(OllamaProvider, "is_available", new=AsyncMock(return_value=True)),
        patch("app.main.retrieve_multi_sources", new=AsyncMock(return_value=fake_sources)),
        patch("httpx.AsyncClient.post", new=fake_post),
    ):
        gen = client.post(
            "/api/generate/batch",
            json={"subject_code": "CS", "material_id": mat["id"], "count": 1, "theme": "major_core"},
        )
    assert gen.status_code == 200
    assert gen.json()["inserted"] == 1
    assert gen.json()["rejected_count"] == 0
    assert gen.json()["keep_alive"] == 0
    assert len(captured_payloads) == 3
    assert all(p.get("think") is False for p in captured_payloads[:2])
    assert all(p.get("keep_alive") == "2m" for p in captured_payloads[:2])
    assert captured_payloads[2]["messages"] == []
    assert captured_payloads[2]["keep_alive"] == 0


def test_tts_returns_503_gracefully_on_failure(client: TestClient):
    with patch("app.main.synthesize_tts", side_effect=RuntimeError("offline")):
        resp = client.get("/api/tts?text=hello&lang=en-US")
    assert resp.status_code == 503
    assert resp.json()["fallback"] == "client_native_tts"


def test_neural_tts_wav_and_whisper_stt_roundtrip(client: TestClient):
    import base64
    import re

    # (a) /api/tts WAV output check (24kHz PCM RIFF) + disk caching
    r_wav = client.get("/api/tts?text=Hello+world&lang=en-US&rate=0.8&format=wav")
    assert r_wav.status_code == 200
    assert r_wav.headers["content-type"].startswith("audio/wav")
    assert r_wav.content[:4] == b"RIFF"
    assert len(r_wav.content) > 1000

    # Second call should be an instant cache HIT
    r_wav_hit = client.get("/api/tts?text=Hello+world&lang=en-US&rate=0.8&format=wav")
    assert r_wav_hit.status_code == 200
    assert r_wav_hit.headers.get("X-TTS-Cache") == "HIT"

    # (b) End-to-End Neural TTS -> Whisper STT Round-Trip (EN)
    en_sentence = "Could you drop the repro steps before we ship it?"
    en_audio = client.get(
        "/api/tts",
        params={"text": en_sentence, "lang": "en-US", "rate": 1.0, "format": "wav"},
    )
    assert en_audio.status_code == 200
    en_stt = client.post(
        "/api/stt/transcribe",
        json={
            "audio_base64": base64.b64encode(en_audio.content).decode("ascii"),
            "filename": "en_test.wav",
            "lang": "en-US",
        },
    )
    assert en_stt.status_code == 200
    en_data = en_stt.json()
    assert en_data["ok"] is True
    assert en_data["engine"] == "faster-whisper-small"
    en_text = en_data["transcript"].lower()
    assert "repro" in en_text or "ship" in en_text, f"Unexpected EN transcript: {en_data}"
    assert not re.search(r"[\u3040-\u30ff\u4e00-\u9fff]", en_data["transcript"]), (
        f"Japanese script leaked into EN mode: {en_data['transcript']}"
    )

    # (c) End-to-End Neural TTS -> Whisper STT Round-Trip (JA)
    ja_sentence = "このグッズ、予約しました"
    ja_audio = client.get(
        "/api/tts",
        params={"text": ja_sentence, "lang": "ja-JP", "rate": 1.0, "format": "wav"},
    )
    assert ja_audio.status_code == 200
    ja_stt = client.post(
        "/api/stt/transcribe",
        json={
            "audio_base64": base64.b64encode(ja_audio.content).decode("ascii"),
            "filename": "ja_test.wav",
            "lang": "ja-JP",
        },
    )
    assert ja_stt.status_code == 200
    ja_data = ja_stt.json()
    assert ja_data["ok"] is True
    sim = compute_similarity(ja_data["transcript"], ja_sentence)
    assert sim >= 0.85 or ("グッズ" in ja_data["transcript"] and "予約" in ja_data["transcript"]), (
        f"Unexpected JA transcript ({sim}): {ja_data}"
    )

    # (d) /api/stt/status reports model loaded
    st_resp = client.get("/api/stt/status")
    assert st_resp.status_code == 200
    assert st_resp.json()["model_loaded"] is True


def test_tts_voices_failover_and_prefetch(client: TestClient, tmp_path: Path, monkeypatch: pytest.MonkeyPatch):
    import asyncio
    from app import tts_engine

    # (1) AndrewMultilingualNeural must be removed; AriaNeural must be primary
    assert "en-US-AndrewMultilingualNeural" not in tts_engine.VOICES_BY_LANG["en-US"]
    assert tts_engine.VOICES_BY_LANG["en-US"][0] == "en-US-AriaNeural"
    assert tts_engine.VOICES_BY_LANG["ja-JP"][0] == "ja-JP-NanamiNeural"

    # (2) Per-voice failover: first voice stalls/fails, second voice succeeds
    monkeypatch.setattr(tts_engine, "TTS_CACHE_DIR", tmp_path / "tts_failover_cache")
    monkeypatch.setattr(tts_engine, "PER_VOICE_TIMEOUT_SEC", 0.05)

    # Grab a real cached MP3 fixture from the existing cache or generate minimal bytes via fallback test
    real_cache_mp3s = list((config.DATA_DIR / "tts_cache").glob("*.mp3"))
    assert real_cache_mp3s, "Expected at least one cached mp3 in backend/data/tts_cache"
    sample_mp3 = real_cache_mp3s[0].read_bytes()

    attempted_voices: list[str] = []

    async def fake_stream(text: str, voice: str, rate_str: str) -> bytes:
        attempted_voices.append(voice)
        if voice == "en-US-AriaNeural":
            await asyncio.sleep(0.5)  # simulate hang exceeding PER_VOICE_TIMEOUT_SEC
            return b""
        return sample_mp3

    monkeypatch.setattr(tts_engine, "_stream_edge_voice", fake_stream)
    audio_bytes, media_type, hit = asyncio.run(
        tts_engine.synthesize_tts("Failover test phrase", lang="en-US", rate=1.0, fmt="wav")
    )
    assert hit is False
    assert media_type == "audio/wav"
    assert audio_bytes[:4] == b"RIFF"
    assert attempted_voices == ["en-US-AriaNeural", "en-US-ChristopherNeural"]

    # (3) POST /api/tts/prefetch + GET /api/tts?format=wav returns 200, RIFF WAV, X-TTS-Cache: HIT
    pref = client.post(
        "/api/tts/prefetch",
        json={"items": [{"text": "Failover test phrase", "lang": "en-US", "rate": 1.0, "format": "wav"}]},
    )
    assert pref.status_code == 200
    assert pref.json()["ok"] is True
    assert pref.json()["cache_hits"] == 1

    get_wav = client.get(
        "/api/tts",
        params={"text": "Failover test phrase", "lang": "en-US", "rate": 1.0, "format": "wav"},
    )
    assert get_wav.status_code == 200
    assert get_wav.content[:4] == b"RIFF"
    assert get_wav.headers.get("X-TTS-Cache") == "HIT"


def test_sanitize_tts_text_for_lang():
    from app.tts_engine import sanitize_tts_text_for_lang

    # Pure Japanese and English stay untouched (preserving SHA-256 cache keys)
    assert sanitize_tts_text_for_lang("切り抜き", "ja-JP") == "切り抜き"
    assert sanitize_tts_text_for_lang("Can you reproduce this bug?", "en-US") == "Can you reproduce this bug?"

    # Redundant inline furigana after kanji is stripped
    assert sanitize_tts_text_for_lang("受注生産(じゅちゅうせいさん)", "ja-JP") == "受注生産"
    assert sanitize_tts_text_for_lang("通販（つうはん）の予約", "ja-JP") == "通販の予約"

    # Mixed Korean prompts extract quoted target-language sentences
    assert sanitize_tts_text_for_lang('다음 문장을 말해보세요: "今夜の配信、楽しみです！"', "ja-JP") == "今夜の配信、楽しみです！"
    assert sanitize_tts_text_for_lang("방송 용어 「切り抜き」를 읽어보세요", "ja-JP") == "切り抜き"
    assert sanitize_tts_text_for_lang('해석해 보세요: "made-to-order merch"', "en-US") == "made-to-order merch"

    # Control characters stripped
    assert sanitize_tts_text_for_lang("Hello\x00\nworld\t!", "en-US") == "Hello world !"


def test_word_blocks_and_choices_shuffled_without_order_leak(client: TestClient):
    pack = client.get("/api/sync/pack?limit=150").json()["questions"]
    answer_by_id = {q["id"]: q["answer"] for q in pack}

    wb_pack = [q for q in pack if q["question_type"] == "word_blocks"]
    assert len(wb_pack) >= 9

    # Check every seeded word_blocks item across repeated /api/quiz/next calls
    seen_orders_by_id: dict[int, set[tuple[str, ...]]] = {q["id"]: set() for q in wb_pack}
    for _ in range(8):
        next_qs = client.get("/api/quiz/next?count=20&silent_mode=true").json()["questions"]
        for q in next_qs:
            if q["question_type"] != "word_blocks":
                continue
            blocks = q["word_blocks"]
            assert isinstance(blocks, list) and len(blocks) >= 7, f"Expected >=7 blocks on Q{q['id']}, got {blocks}"
            norm_ans = normalize_text(answer_by_id[q["id"]])

            # No left-to-right prefix may equal normalized answer
            prefix = ""
            for b in blocks:
                prefix += normalize_text(b)
                assert prefix != norm_ans, f"Left-to-right prefix leaked answer on Q{q['id']}: {blocks}"

            # Distractors must not all sit at the tail
            dist_idx = [i for i, b in enumerate(blocks) if normalize_text(b) not in norm_ans]
            assert len(dist_idx) >= 2
            tail_start = len(blocks) - len(dist_idx)
            assert not all(i >= tail_start for i in dist_idx), f"Distractors clustered at tail on Q{q['id']}: {blocks}"
            assert any(i < len(blocks) // 2 for i in dist_idx), f"No distractor in first half on Q{q['id']}: {blocks}"

            seen_orders_by_id[q["id"]].add(tuple(blocks))

    assert any(len(orders) >= 2 for orders in seen_orders_by_id.values()), "Expected block order to vary across calls"

    # Verify MCQ choices vary answer position across calls while exact answer submission grades True
    mcq_cs = next(q for q in pack if q["subject_code"] == "CS" and q["question_type"] == "mcq")
    ans_positions: set[int] = set()
    for _ in range(10):
        qs = client.get("/api/quiz/next?count=20&subject=CS").json()["questions"]
        matched = next((x for x in qs if x["id"] == mcq_cs["id"]), None)
        if matched:
            ans_positions.add(matched["choices"].index(mcq_cs["answer"]))
    assert len(ans_positions) >= 2, f"Expected MCQ answer index to vary, got {ans_positions}"

    sub = client.post(
        "/api/quiz/submit",
        json={"question_id": mcq_cs["id"], "user_answer": mcq_cs["answer"], "elapsed_ms": 500},
    )
    assert sub.status_code == 200
    assert sub.json()["is_correct"] is True


def test_dont_know_queues_review_without_wrong_stat_penalty(client: TestClient):
    pack = client.get("/api/sync/pack?limit=150").json()["questions"]
    cs_mcqs = [q for q in pack if q["subject_code"] == "CS" and q["question_type"] == "mcq"]
    q1, q2 = cs_mcqs[0], cs_mcqs[1]

    # Q1: answered correctly
    r1 = client.post(
        "/api/quiz/submit",
        json={"question_id": q1["id"], "user_answer": q1["answer"], "elapsed_ms": 800},
    )
    assert r1.status_code == 200
    assert r1.json()["is_correct"] is True
    assert r1.json()["is_dont_know"] is False

    # Q2: pressed "모르겠습니다" (dont_know=True)
    r2 = client.post(
        "/api/quiz/submit",
        json={"question_id": q2["id"], "dont_know": True, "elapsed_ms": 300},
    )
    assert r2.status_code == 200
    d2 = r2.json()
    assert d2["is_dont_know"] is True
    assert d2["is_correct"] is False
    assert d2["correct_answer"] == q2["answer"]
    assert len(d2["references"]) >= 3

    # Stats must isolate dont_know from wrong and accuracy!
    st = client.get("/api/stats/summary").json()
    assert st["week_accuracy"] == 100.0
    assert st["today_wrong"] == 0
    assert st["today_dont_know"] == 1
    assert st["today_solved"] == 1
    assert st["by_subject"]["CS"]["dont_know"] == 1
    assert st["by_subject"]["CS"]["wrong"] == 0
    assert st["by_subject"]["CS"]["accuracy"] == 1.0
    assert st["weekly_daily"][-1]["dont_know"] == 1
    assert st["recent_logs"][0]["kind"] == "dont_know"

    # Q2 must appear in /api/wrong-notes with wrong_count=0, dont_know_count=1 and full replay fields
    wn = client.get("/api/wrong-notes?subject=CS").json()["items"]
    matched = next(i for i in wn if i["question_id"] == q2["id"])
    assert matched["wrong_count"] == 0
    assert matched["dont_know_count"] == 1
    assert matched["choices"] is not None
    assert matched["hint"]

    # 2nd attempt on Q2 reports previous_dont_know_count == 1 in history_reminder
    r2_again = client.post(
        "/api/quiz/submit",
        json={"question_id": q2["id"], "user_answer": q2["answer"], "elapsed_ms": 700},
    )
    assert r2_again.status_code == 200
    hr = r2_again.json()["history_reminder"]
    assert hr["previous_dont_know_count"] == 1
    assert hr["previous_wrong_count"] == 0
    assert "모르겠음" in hr["message"]


def test_v101_defaults_and_ollama_status(client: TestClient):
    settings = client.get("/api/settings").json()
    for d in ("tving.com", "wavve.com", "coupangplay.com", "disneyplus.com", "watcha.com", "kone.gg"):
        assert d in settings["blocked_domains"], f"Missing domain {d}"
    for exe in ("fczf.exe", "LeagueClient.exe", "League of Legends.exe", "LOSTARK.exe", "steam.exe", "Lethal Company.exe"):
        assert exe in settings["watched_game_exes"], f"Missing game exe {exe}"

    with (
        patch("app.main._is_ollama_installed", return_value=True),
        patch.object(OllamaProvider, "list_models", new=AsyncMock(return_value=(True, ["gemma4:e4b", "llama3:latest"]))),
    ):
        ol = client.get("/api/ollama/status")
    assert ol.status_code == 200
    body = ol.json()
    assert body["ollama_installed"] is True
    assert body["ollama_available"] is True
    assert body["ollama_model"] == "gemma4:e4b"
    assert body["ollama_model_pulled"] is True
    assert "gemma4:e4b" in body["installed_models"]

    with (
        patch("app.main._is_ollama_installed", return_value=False),
        patch.object(OllamaProvider, "list_models", new=AsyncMock(return_value=(False, []))),
    ):
        ol_off = client.get("/api/ollama/status").json()
    assert ol_off["ollama_installed"] is False
    assert ol_off["ollama_available"] is False
    assert ol_off["ollama_model_pulled"] is False


def test_v103_game_event_alias_relevance_filter_and_self_grade_guard(client: TestClient):
    from app.source_verifier import _is_relevant_hit

    # GameEventRequest accepts both exe_name and exe
    r_name = client.post("/api/game/event", json={"exe_name": "fczf.exe", "action": "cancelled"})
    assert r_name.status_code == 200
    assert r_name.json()["exe_name"] == "fczf.exe"

    r_alias = client.post("/api/game/event", json={"exe": "LOSTARK.exe", "action": "proceeded"})
    assert r_alias.status_code == 200
    assert r_alias.json()["exe_name"] == "LOSTARK.exe"

    # Relevance filter rejects off-topic hits and keeps relevant hits
    assert _is_relevant_hit("Deadlock", "CSSContainerRule", "CSS container query interface") is False
    assert _is_relevant_hit("Deadlock", "Four-fermion production", "Collider physics measurement") is False
    assert _is_relevant_hit("Deadlock", "System Deadlocks", "Mutual exclusion and circular wait") is True

    # generate_batch forces is_self_graded=False on mcq even if LLM emits true
    fake_sources = [
        {"provider": "Wikipedia (EN)", "title": "Deadlock", "url": "https://en.wikipedia.org/wiki/Deadlock_(computer_science)", "snippet": "Coffman conditions"},
        {"provider": "MDN Web Docs", "title": "Deadlock Glossary", "url": "https://developer.mozilla.org/en-US/docs/Glossary/Deadlock", "snippet": "Computing state"},
        {"provider": "OpenAlex", "title": "System Deadlocks", "url": "https://openalex.org/W2146241712", "snippet": "4 conditions"},
    ]
    fake_mcq = {
        "question_type": "mcq",
        "prompt": "데드락의 4조건 중 하나는?",
        "furigana_prompt": None,
        "hint": "자원을 강제로 빼앗을 수 없는 조건",
        "choices": ["비선점", "선점", "무한루프", "병렬성"],
        "answer": "a",  # index letter snapped to exact choice[0]
        "explanation": "비선점이 필요조건입니다.",
        "consensus_note": "3개 출처 일치",
        "agreed_source_indices": [0, 1, 2],
        "difficulty": 1,
        "tags": ["os"],
        "is_self_graded": True,  # MUST be forced False for mcq!
        "self_grade_solution": None,
    }
    with (
        patch.object(OllamaProvider, "is_available", new=AsyncMock(return_value=True)),
        patch.object(OllamaProvider, "unload_model", new=AsyncMock(return_value=None)) as mock_unload,
        patch.object(
            OllamaProvider,
            "extract_candidate_concepts",
            new=AsyncMock(return_value=[{"query_en": "Deadlock", "query_local": "교착 상태", "concept_focus": "데드락"}]),
        ),
        patch("app.main.retrieve_multi_sources", new=AsyncMock(return_value=fake_sources)),
        patch.object(OllamaProvider, "generate_grounded_question", new=AsyncMock(return_value=fake_mcq)),
    ):
        res = client.post("/api/generate/batch", json={"subject_code": "CS", "count": 1, "theme": "major_core"})
    assert res.status_code == 200
    assert res.json()["inserted"] == 1
    assert mock_unload.await_count == 1
    qid = res.json()["question_ids"][0]
    conn = database.get_connection()
    row = conn.execute("SELECT is_self_graded, answer FROM questions WHERE id = ?", (qid,)).fetchone()
    conn.close()
    assert row["is_self_graded"] == 0
    assert row["answer"] == "비선점"


def test_stt_2s_silence_endpoint_tracker_and_poll_autofinalize(client: TestClient):
    import numpy as np
    from app import stt_engine

    sr = stt_engine.SAMPLE_RATE
    chunk_n = int(sr * 0.1)  # 100ms chunks

    # (1) 60 Hz laptop fan hum must NOT falsely trigger speech_detected
    t = np.arange(chunk_n, dtype=np.float32) / sr
    fan_chunk = 0.008 * np.sin(2 * np.pi * 60.0 * t)
    tracker_fan = stt_engine.SilenceEndpointTracker(silence_timeout_sec=2.0, initial_silence_sec=6.0, max_seconds=15.0)
    elapsed = 0.0
    for _ in range(25):  # 2.5s of fan hum
        elapsed += 0.1
        stopped = tracker_fan.process_chunk(fan_chunk, elapsed)
        assert stopped is False
        assert tracker_fan.speech_detected is False

    # (2) 400 + 1100 Hz speech -> 1.9s silence (still open) -> 2.05s silence (silence_timeout)
    speech_chunk = 0.08 * (np.sin(2 * np.pi * 400.0 * t) + 0.7 * np.sin(2 * np.pi * 1100.0 * t))
    quiet_chunk = np.zeros(chunk_n, dtype=np.float32)
    tracker = stt_engine.SilenceEndpointTracker(silence_timeout_sec=2.0, initial_silence_sec=6.0, max_seconds=15.0)
    assert tracker.process_chunk(speech_chunk, 0.1) is False
    assert tracker.process_chunk(speech_chunk, 0.2) is False
    assert tracker.speech_detected is True
    assert tracker.process_chunk(quiet_chunk, 2.10) is False  # 1.9s silence -> still open
    assert tracker.process_chunk(quiet_chunk, 2.25) is True   # 2.05s silence -> auto-stop!
    assert tracker.stop_reason == "silence_timeout"

    # (3) 6.05s initial no-speech -> no_speech_timeout
    tracker_empty = stt_engine.SilenceEndpointTracker(silence_timeout_sec=2.0, initial_silence_sec=6.0, max_seconds=15.0)
    assert tracker_empty.process_chunk(quiet_chunk, 5.9) is False
    assert tracker_empty.process_chunk(quiet_chunk, 6.05) is True
    assert tracker_empty.stop_reason == "no_speech_timeout"

    # (4) GET /api/stt/record/poll auto-finalizes a synthetic auto-stopped buffer exactly once
    fake_tracker = stt_engine.SilenceEndpointTracker()
    fake_tracker.speech_detected = True
    fake_tracker.stop_reason = "silence_timeout"
    with stt_engine._rec_lock:
        sid = int(stt_engine._rec_state["session_id"]) + 1
        stt_engine._rec_state.update(
            {
                "session_id": sid,
                "active": False,
                "auto_stopped": True,
                "stream": None,
                "chunks": [speech_chunk.copy()],
                "lang": "en-US",
                "tracker": fake_tracker,
                "finalized_session_id": -1,
                "completed_result": None,
            }
        )

    fake_result = {
        "ok": True,
        "transcript": "hello world",
        "lang": "en-US",
        "engine": stt_engine.ENGINE_NAME,
        "duration_sec": 0.1,
        "mic_level": 0.1,
        "low_volume_warning": False,
    }
    with patch("app.stt_engine.transcribe_pcm", return_value=fake_result) as mock_tx:
        p1 = client.get("/api/stt/record/poll")
        assert p1.status_code == 200
        d1 = p1.json()
        assert d1["completed"] is True
        assert d1["recording"] is False
        assert d1["stop_reason"] == "silence_timeout"
        assert d1["transcript"] == "hello world"

        # Second poll returns cached result without double-transcribing!
        p2 = client.get("/api/stt/record/poll")
        assert p2.status_code == 200
        assert p2.json()["transcript"] == "hello world"
        assert mock_tx.call_count == 1


def test_hints_and_non_spoiler_furigana(client: TestClient):
    pack = client.get("/api/sync/pack?limit=150").json()["questions"]
    assert len(pack) >= 44
    for q in pack:
        # (a) Every seeded question must have a non-empty hint that does NOT equal answer
        hint = q.get("hint")
        assert isinstance(hint, str) and len(hint.strip()) >= 8, f"Missing hint on Q{q['id']}"
        assert normalize_text(hint) != normalize_text(q["answer"]), f"Hint equals answer on Q{q['id']}"

        # (b) Japanese word_blocks must NOT spoil full sentence via furigana_prompt; kanji-block items must have word_block_readings
        if q["subject_code"] == "Japanese" and q["question_type"] == "word_blocks":
            assert q["furigana_prompt"] is None, f"Spoiler furigana_prompt on word_blocks Q{q['id']}"
            has_kanji_block = any(
                any("\u4e00" <= ch <= "\u9fff" for ch in str(b))
                for b in (q.get("word_blocks") or [])
            )
            if has_kanji_block:
                readings = q.get("word_block_readings")
                assert isinstance(readings, dict) and len(readings) > 0, f"Missing word_block_readings on Q{q['id']}"

        # Reading-MCQ must not expose furigana_prompt
        if q["subject_code"] == "Japanese" and q["question_type"] == "mcq" and "읽기" in q["prompt"]:
            assert q["furigana_prompt"] is None, f"Spoiler furigana_prompt on reading MCQ Q{q['id']}"

    # Verify /api/quiz/next exposes hint and word_block_readings too
    next_jp = client.get("/api/quiz/next?count=20&subject=Japanese&silent_mode=true").json()["questions"]
    wb_items = [
        q for q in next_jp
        if q["question_type"] == "word_blocks"
        and any(any("\u4e00" <= ch <= "\u9fff" for ch in str(b)) for b in (q.get("word_blocks") or []))
    ]
    assert len(wb_items) > 0
    for item in wb_items:
        assert "hint" in item and item["hint"]
        assert item["furigana_prompt"] is None
        assert isinstance(item["word_block_readings"], dict) and len(item["word_block_readings"]) > 0


def test_seed_references_spoiler_safe_next_and_full_submit_citations(client: TestClient):
    from app.source_verifier import canonical_source_family, dedupe_and_count_families

    # (a) Multi-language Wikipedia URLs must collapse to ONE single family ("wikipedia")
    wiki_only = [
        {"provider": "Wikipedia (EN)", "title": "A", "url": "https://en.wikipedia.org/wiki/Deadlock", "snippet": "a"},
        {"provider": "Wikipedia (KO)", "title": "B", "url": "https://ko.wikipedia.org/wiki/교착_상태", "snippet": "b"},
        {"provider": "Wikipedia (JA)", "title": "C", "url": "https://ja.wikipedia.org/wiki/デッドロック", "snippet": "c"},
    ]
    deduped, families = dedupe_and_count_families(wiki_only)
    assert families == ["wikipedia"]
    assert len(deduped) == 1
    assert canonical_source_family("https://en.wikipedia.org/wiki/Foo") == "wikipedia"
    assert canonical_source_family("https://ko.wikipedia.org/wiki/Foo") == "wikipedia"
    assert canonical_source_family("https://ja.wikipedia.org/wiki/Foo") == "wikipedia"

    # (b) ALL 90 seeded questions must have >= 3 distinct canonical_source_family origins
    pack = client.get("/api/sync/pack?limit=150").json()["questions"]
    assert len(pack) == 90
    for q in pack:
        refs = q.get("references")
        assert isinstance(refs, list) and len(refs) >= 3, f"Missing >=3 refs on Q{q['id']}"
        _, q_families = dedupe_and_count_families(refs)
        assert len(q_families) >= 3, f"Expected >=3 independent families on Q{q['id']}, got {q_families}"
        for r in refs:
            assert str(r.get("url", "")).startswith("https://"), f"Non-https URL on Q{q['id']}: {r}"
            assert r.get("provider") and r.get("title") and r.get("snippet")
        assert q.get("consensus_note"), f"Missing consensus_note on Q{q['id']}"
        assert q.get("verification_status") == "verified"

    # Insert an unverified question with 3 Wikipedia mirrors (counts as ONLY 1 family!) and confirm /api/quiz/next excludes it!
    conn = database.get_connection()
    sid = conn.execute("SELECT id FROM subjects WHERE code = 'CS'").fetchone()[0]
    cur = conn.execute(
        """
        INSERT INTO questions (
            subject_id, question_type, prompt, answer, explanation,
            references_json, consensus_note, verification_status, created_at
        ) VALUES (?, 'mcq', 'UNVERIFIED_WIKI_ONLY', 'X', '', ?, '', 'verified', '2026-01-01T00:00:00+00:00')
        """,
        (sid, json.dumps(wiki_only, ensure_ascii=False)),
    )
    unverified_id = cur.lastrowid
    conn.commit()
    conn.close()

    next_resp = client.get("/api/quiz/next?count=20&subject=CS").json()["questions"]
    assert all(q["id"] != unverified_id for q in next_resp)
    for q in next_resp:
        assert q["verification_status"] == "verified"
        assert q["source_count"] >= 3
        assert q["independent_source_count"] >= 3
        assert isinstance(q["source_providers"], list) and len(q["source_providers"]) >= 3
        # Spoiler safety: full references/titles/snippets must NOT appear while solving
        assert "references" not in q
        assert "consensus_note" not in q

    # Submit wrong answer -> full references & consensus_note returned on submit and wrong-notes
    target_q = next(q for q in pack if q["subject_code"] == "CS")
    sub = client.post(
        "/api/quiz/submit",
        json={"question_id": target_q["id"], "user_answer": "WRONG", "elapsed_ms": 500},
    ).json()
    assert len(sub["references"]) >= 3
    assert sub["consensus_note"]

    wn = client.get("/api/wrong-notes?subject=CS").json()["items"]
    matched = next(i for i in wn if i["question_id"] == target_q["id"])
    assert len(matched["references"]) >= 3
    assert matched["consensus_note"]


def test_generate_batch_hard_drops_unsourced_topics(client: TestClient):
    wiki_mirrors = [
        {"provider": "Wikipedia (EN)", "title": "A", "url": "https://en.wikipedia.org/wiki/Test", "snippet": "S1"},
        {"provider": "Wikipedia (KO)", "title": "B", "url": "https://ko.wikipedia.org/wiki/Test", "snippet": "S2"},
        {"provider": "Wikipedia (JA)", "title": "C", "url": "https://ja.wikipedia.org/wiki/Test", "snippet": "S3"},
    ]
    with (
        patch.object(OllamaProvider, "is_available", new=AsyncMock(return_value=True)),
        patch.object(
            OllamaProvider,
            "extract_candidate_concepts",
            new=AsyncMock(
                return_value=[
                    {"query_en": "xyznonexistentterm999", "query_local": "xyznonexistentterm999", "concept_focus": "위키피디아만 3개"}
                ]
            ),
        ),
        patch("app.main.retrieve_multi_sources", new=AsyncMock(return_value=wiki_mirrors)),
    ):
        resp = client.post(
            "/api/generate/batch",
            json={"subject_code": "CS", "count": 1, "theme": "major_core"},
        )
    assert resp.status_code == 200
    data = resp.json()
    assert data["inserted"] == 0
    assert data["rejected_count"] == 1
    assert data["candidates_checked"] == 1
    assert "독립 출처 3곳" in data["rejected_items"][0]["reason"]


def test_stats_summary_enriched_fields(client: TestClient):
    client.post("/api/gate/skip", json={"target": "youtube.com", "target_type": "web", "reason": "test"})
    client.post("/api/game/event", json={"exe_name": "LeagueClient.exe", "action": "cancelled"})
    st = client.get("/api/stats/summary").json()
    assert "weekly_daily" in st and len(st["weekly_daily"]) == 7
    assert "hourly_activity" in st and len(st["hourly_activity"]) == 24
    assert "recent_logs" in st and len(st["recent_logs"]) >= 2


def test_live_source_verifier_smoke():
    import asyncio
    from app.source_verifier import retrieve_multi_sources

    async def _run():
        cs_refs = await retrieve_multi_sources("CS", "Deadlock computer science", "교착 상태")
        jp_refs = await retrieve_multi_sources("Japanese", "配信", "配信")
        return cs_refs, jp_refs

    cs_refs, jp_refs = asyncio.run(_run())
    if len(cs_refs) == 0 and len(jp_refs) == 0:
        pytest.skip("Public reference APIs unreachable in current network")
    assert len(cs_refs) >= 2, f"Expected >=2 CS refs, got {cs_refs}"
    assert len(jp_refs) >= 2, f"Expected >=2 JP refs, got {jp_refs}"


def test_wikipedia_and_wikidata_unified_as_single_source(client: TestClient):
    from app.source_verifier import canonical_source_family, dedupe_and_count_families

    # Wikidata and Wikipedia both map to "wikipedia"
    assert canonical_source_family("https://www.wikidata.org/wiki/Q171048", "Wikidata") == "wikipedia"
    assert canonical_source_family("https://en.wikipedia.org/wiki/Deadlock", "Wikipedia (EN)") == "wikipedia"
    assert canonical_source_family("", "Wikidata") == "wikipedia"
    assert canonical_source_family("", "Wikipedia (KO)") == "wikipedia"

    # Prefer human-readable Wikipedia over Wikidata within the single family
    mixed_wd_first = [
        {"provider": "Wikidata", "title": "Deadlock (Q171048)", "url": "https://www.wikidata.org/wiki/Q171048", "snippet": "wd"},
        {"provider": "Wikipedia (EN)", "title": "Deadlock", "url": "https://en.wikipedia.org/wiki/Deadlock", "snippet": "wp"},
        {"provider": "SQLite Docs", "title": "Atomic Commit", "url": "https://www.sqlite.org/atomiccommit.html", "snippet": "sq"},
    ]
    deduped, families = dedupe_and_count_families(mixed_wd_first)
    assert len(deduped) == 2
    assert families == ["wikipedia", "sqlite.org"]
    assert deduped[0]["provider"] == "Wikipedia (EN)"

    # /api/generate/batch drops [Wikipedia (EN), Wikidata, OpenAlex] (only 2 independent families!)
    wp_wd_oa = [
        {"provider": "Wikipedia (EN)", "title": "Deadlock", "url": "https://en.wikipedia.org/wiki/Deadlock", "snippet": "wp"},
        {"provider": "Wikidata", "title": "Deadlock (Q171048)", "url": "https://www.wikidata.org/wiki/Q171048", "snippet": "wd"},
        {"provider": "OpenAlex", "title": "System Deadlocks", "url": "https://openalex.org/W2146241712", "snippet": "oa"},
    ]
    with (
        patch.object(OllamaProvider, "is_available", new=AsyncMock(return_value=True)),
        patch.object(OllamaProvider, "unload_model", new=AsyncMock(return_value=None)),
        patch.object(
            OllamaProvider,
            "extract_candidate_concepts",
            new=AsyncMock(return_value=[{"query_en": "Deadlock", "query_local": "Deadlock", "concept_focus": "데드락"}]),
        ),
        patch("app.main.retrieve_multi_sources", new=AsyncMock(return_value=wp_wd_oa)),
    ):
        resp = client.post("/api/generate/batch", json={"subject_code": "CS", "count": 1, "theme": "major_core"})
    assert resp.status_code == 200
    assert resp.json()["inserted"] == 0
    assert resp.json()["rejected_count"] == 1

    # All 90 seeded items in /api/sync/pack have >= 3 independent families and ZERO wikidata.org URLs
    pack = client.get("/api/sync/pack?limit=150").json()["questions"]
    assert len(pack) == 90
    for q in pack:
        refs = q["references"]
        _, fams = dedupe_and_count_families(refs)
        assert len(fams) >= 3, f"Q{q['id']} has <3 independent families: {fams}"
        for r in refs:
            assert "wikidata.org" not in str(r.get("url", "")).lower(), f"Found wikidata.org on Q{q['id']}: {r}"

    # /api/quiz/next excludes a DB row containing [Wikipedia (EN), Wikidata, OpenAlex]
    conn = database.get_connection()
    sid = conn.execute("SELECT id FROM subjects WHERE code = 'CS'").fetchone()[0]
    cur = conn.execute(
        """
        INSERT INTO questions (
            subject_id, question_type, prompt, answer, explanation,
            references_json, consensus_note, verification_status, created_at
        ) VALUES (?, 'mcq', 'UNVERIFIED_WIKI_WIKIDATA', 'X', '', ?, '', 'verified', '2026-01-01T00:00:00+00:00')
        """,
        (sid, json.dumps(wp_wd_oa, ensure_ascii=False)),
    )
    bad_id = cur.lastrowid
    conn.commit()
    conn.close()

    next_qs = client.get("/api/quiz/next?count=20&subject=CS").json()["questions"]
    assert all(q["id"] != bad_id for q in next_qs)


def test_v110_no_typing_in_language_subjects_and_seed_migration(client: TestClient):
    pack = client.get("/api/sync/pack?limit=150").json()["questions"]
    assert len(pack) == 90
    by_subj: dict[str, int] = {}
    for q in pack:
        sc = q["subject_code"]
        by_subj[sc] = by_subj.get(sc, 0) + 1
        if sc in ("Japanese", "English"):
            assert q["question_type"] != "short_answer", f"Unexpected short_answer in {sc}: Q{q['id']}"
            if q["question_type"] == "listening":
                has_choices = isinstance(q.get("choices"), list) and len(q["choices"]) >= 2
                has_blocks = isinstance(q.get("word_blocks"), list) and len(q["word_blocks"]) >= 2
                assert has_choices or has_blocks, f"Open-text listening in {sc}: Q{q['id']}"

    assert by_subj["Japanese"] == 32
    assert by_subj["English"] == 30
    assert by_subj["CS"] == 10
    assert by_subj["Physics"] == 10
    assert by_subj["Quantum"] == 8

    # Verify /api/quiz/next excludes any legacy typing JA/EN row
    conn = database.get_connection()
    ja_sid = conn.execute("SELECT id FROM subjects WHERE code = 'Japanese'").fetchone()[0]
    refs_3 = json.dumps(
        [
            {"provider": "Jisho (JMdict)", "title": "t1", "url": "https://jisho.org/word/test", "snippet": "s1"},
            {"provider": "Wiktionary (JA)", "title": "t2", "url": "https://ja.wiktionary.org/wiki/test", "snippet": "s2"},
            {"provider": "Tatoeba", "title": "t3", "url": "https://tatoeba.org/en/sentences/show/1", "snippet": "s3"},
        ],
        ensure_ascii=False,
    )
    cur = conn.execute(
        """
        INSERT INTO questions (
            subject_id, question_type, prompt, answer, explanation,
            references_json, consensus_note, verification_status, created_at
        ) VALUES (?, 'short_answer', 'LEGACY_TYPING_JA', 'X', '', ?, 'c', 'verified', '2026-01-01T00:00:00+00:00')
        """,
        (ja_sid, refs_3),
    )
    legacy_id = cur.lastrowid
    conn.commit()
    conn.close()

    next_ja = client.get("/api/quiz/next?count=20&subject=Japanese").json()["questions"]
    assert all(q["id"] != legacy_id for q in next_ja)

    # Verify /api/generate/batch converts multi-word short_answer in English to word_blocks
    fake_sources = [
        {"provider": "Free Dictionary", "title": "t1", "url": "https://api.dictionaryapi.dev/api/v2/entries/en/test", "snippet": "s1"},
        {"provider": "Wiktionary (EN)", "title": "t2", "url": "https://en.wiktionary.org/wiki/test", "snippet": "s2"},
        {"provider": "Datamuse (WordNet)", "title": "t3", "url": "https://api.datamuse.com/words?sp=test&md=d", "snippet": "s3"},
    ]
    fake_short = {
        "question_type": "short_answer",
        "prompt": "영어 표현 'ship it'의 한국어 뜻은?",
        "hint": "배포할 때 씁니다.",
        "answer": "바로 배포하자 지금",
        "explanation": "설명",
        "consensus_note": "3곳 일치",
        "agreed_source_indices": [0, 1, 2],
        "difficulty": 1,
        "tags": ["daily_conversation"],
    }
    with (
        patch.object(OllamaProvider, "is_available", new=AsyncMock(return_value=True)),
        patch.object(OllamaProvider, "unload_model", new=AsyncMock(return_value=None)),
        patch.object(
            OllamaProvider,
            "extract_candidate_concepts",
            new=AsyncMock(return_value=[{"query_en": "ship", "query_local": "ship", "concept_focus": "배포"}]),
        ),
        patch("app.main.retrieve_multi_sources", new=AsyncMock(return_value=fake_sources)),
        patch.object(OllamaProvider, "generate_grounded_question", new=AsyncMock(return_value=fake_short)),
    ):
        gen = client.post("/api/generate/batch", json={"subject_code": "English", "count": 1, "theme": "vtuber_daily"})
    assert gen.status_code == 200
    assert gen.json()["inserted"] == 1
    new_qid = gen.json()["question_ids"][0]
    conn = database.get_connection()
    row = conn.execute("SELECT question_type, word_blocks_json FROM questions WHERE id = ?", (new_qid,)).fetchone()
    conn.close()
    assert row["question_type"] == "word_blocks"
    assert len(json.loads(row["word_blocks_json"])) >= 5




def test_v110_hierarchical_categories_quantum_subject_and_balanced_language_parts(client: TestClient):
    expected_parts = {"vocab", "idiom", "proverb", "grammar", "particle", "conversation"}

    # (a) 5 subjects including Quantum
    subjects = {s["code"]: s for s in client.get("/api/subjects").json()["subjects"]}
    assert set(subjects.keys()) == {"Japanese", "English", "CS", "Physics", "Quantum"}
    assert subjects["Quantum"]["name"] == "양자컴퓨터"
    assert subjects["Japanese"]["question_count"] == 32
    assert subjects["English"]["question_count"] == 30
    assert subjects["CS"]["question_count"] == 10
    assert subjects["Physics"]["question_count"] == 10
    assert subjects["Quantum"]["question_count"] == 8

    # (b) Every JA/EN item has valid language_part & matching part:<part> tag, and all 6 parts exist in both
    pack = client.get("/api/sync/pack?limit=150").json()["questions"]
    assert len(pack) == 90
    ja_parts: set[str] = set()
    en_parts: set[str] = set()
    for q in pack:
        sc = q["subject_code"]
        lp = q.get("language_part")
        if sc == "Japanese":
            assert lp in expected_parts, f"Invalid JA language_part on Q{q['id']}: {lp}"
            assert f"part:{lp}" in q["tags"]
            ja_parts.add(lp)
        elif sc == "English":
            assert lp in expected_parts, f"Invalid EN language_part on Q{q['id']}: {lp}"
            assert f"part:{lp}" in q["tags"]
            en_parts.add(lp)
        else:
            assert lp is None, f"Unexpected language_part on {sc} Q{q['id']}: {lp}"
    assert ja_parts == expected_parts
    assert en_parts == expected_parts

    # (c) Macro category=language returns only JA/EN and covers >= 4 distinct language_parts (stratified round-robin)
    lang_batch = client.get("/api/quiz/next?category=language&count=12").json()["questions"]
    assert len(lang_batch) == 12
    assert {q["subject_code"] for q in lang_batch} == {"Japanese", "English"}
    assert len({q["language_part"] for q in lang_batch}) >= 4

    # (d) Macro category=major returns only CS/Physics/Quantum and includes all 3
    major_batch = client.get("/api/quiz/next?category=major&count=9").json()["questions"]
    assert len(major_batch) == 9
    assert {q["subject_code"] for q in major_batch} == {"CS", "Physics", "Quantum"}

    # (e) Dedicated Quantum filter
    q_batch = client.get("/api/quiz/next?subject=Quantum&count=10").json()["questions"]
    assert len(q_batch) == 8
    assert all(q["subject_code"] == "Quantum" for q in q_batch)

    # (f) Theory part filters
    ja_idioms = client.get("/api/quiz/next?subject=Japanese&part=idiom&count=10").json()["questions"]
    assert len(ja_idioms) == 3
    assert all(q["subject_code"] == "Japanese" and q["language_part"] == "idiom" for q in ja_idioms)

    en_proverbs = client.get("/api/quiz/next?subject=English&part=proverb&count=10").json()["questions"]
    assert len(en_proverbs) == 2
    assert all(q["subject_code"] == "English" and q["language_part"] == "proverb" for q in en_proverbs)

    # (g) POST /api/generate/batch persists language_part
    fake_sources = [
        {"provider": "Jisho (JMdict)", "title": "t1", "url": "https://jisho.org/word/test", "snippet": "s1"},
        {"provider": "Wiktionary (JA)", "title": "t2", "url": "https://ja.wiktionary.org/wiki/test", "snippet": "s2"},
        {"provider": "Tatoeba", "title": "t3", "url": "https://tatoeba.org/en/sentences/show/999", "snippet": "s3"},
    ]
    fake_q = {
        "question_type": "mcq",
        "prompt": "테스트 속담 문제",
        "hint": "힌트입니다 충분히 길게",
        "choices": ["A", "B", "C", "D"],
        "answer": "A",
        "explanation": "설명",
        "consensus_note": "3곳 일치",
        "agreed_source_indices": [0, 1, 2],
        "difficulty": 1,
        "tags": ["proverb"],
    }
    with (
        patch.object(OllamaProvider, "is_available", new=AsyncMock(return_value=True)),
        patch.object(OllamaProvider, "unload_model", new=AsyncMock(return_value=None)),
        patch.object(
            OllamaProvider,
            "extract_candidate_concepts",
            new=AsyncMock(return_value=[{"query_en": "proverb", "query_local": "ことわざ", "concept_focus": "속담"}]),
        ),
        patch("app.main.retrieve_multi_sources", new=AsyncMock(return_value=fake_sources)),
        patch.object(OllamaProvider, "generate_grounded_question", new=AsyncMock(return_value=fake_q)),
    ):
        gen = client.post(
            "/api/generate/batch",
            json={
                "subject_code": "Japanese",
                "count": 1,
                "theme": "vtuber_daily",
                "language_part": "proverb",
            },
        )
    assert gen.status_code == 200
    assert gen.json()["inserted"] == 1
    gid = gen.json()["question_ids"][0]
    conn = database.get_connection()
    row = conn.execute("SELECT language_part FROM questions WHERE id = ?", (gid,)).fetchone()
    conn.close()
    assert row["language_part"] == "proverb"
