from __future__ import annotations

import os
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = BASE_DIR / "data"
DEFAULT_DB_PATH = DATA_DIR / "study.db"

DB_PATH = Path(os.environ.get("HARD_STUDY_DB_PATH", str(DEFAULT_DB_PATH)))
OLLAMA_BASE_URL = os.environ.get("OLLAMA_BASE_URL", "http://127.0.0.1:11434")
DEFAULT_OLLAMA_MODEL = os.environ.get("OLLAMA_MODEL", "gemma4:e4b")

DEFAULT_SETTINGS: dict[str, object] = {
    "home_wifi_ssid": "",
    "blocked_domains": [
        "youtube.com",
        "laftel.net",
        "netflix.com",
        "tving.com",
        "wavve.com",
        "coupangplay.com",
        "disneyplus.com",
        "watcha.com",
        "chzzk.naver.com",
        "soop.co.kr",
        "twitch.tv",
        "kone.gg",
    ],
    "blocked_android_packages": [
        "com.google.android.youtube",
        "net.laftel.app",
        "com.netflix.mediaclient",
        "tv.twitch.android.app",
        "com.navercorp.game.android.community",
    ],
    "watched_game_exes": [
        "fczf.exe",
        "LeagueClient.exe",
        "League of Legends.exe",
        "LOSTARK.exe",
        "steam.exe",
        "Lethal Company.exe",
    ],
    "unlock_minutes": 15,
    "ollama_model": DEFAULT_OLLAMA_MODEL,
    "interest_tags": [
        "hololive",
        "vtuber",
        "kirinuki",
        "goods",
        "daily_conversation",
        "computer_science",
        "physics",
    ],
}

ESCALATION_RESET_HOURS = 2
SPEAKING_SIMILARITY_THRESHOLD = 0.82
DEFAULT_UNLOCK_MINUTES = 15

SUBJECTS = [
    ("Japanese", "일본어", "서브컬처·VTuber 방송/키리누키·굿즈(통판/수주생산)·일상 회화 4영역 학습"),
    ("English", "영어", "EN VTuber·해외 굿즈 배송·개발자 일상 회화 4영역 학습"),
    ("CS", "컴퓨터공학", "OS·네트워크·DB·자료구조 핵심 개념"),
    ("Physics", "물리학", "개념 객관식 및 유도/핵심 원리 자가 채점 카드"),
    ("Quantum", "양자컴퓨터", "큐비트 중첩·양자 게이트·얽힘·쇼어/그로버 양자 알고리즘 및 오류 정정"),
]
