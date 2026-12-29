"""Unit and CLI dry-run tests for windows-watcher."""

from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path
from typing import Any

import pytest

WATCHER_DIR = Path(__file__).resolve().parent
if str(WATCHER_DIR) not in sys.path:
    sys.path.insert(0, str(WATCHER_DIR))

from dialog import (
    BTN_CANCEL_LABEL,
    BTN_PROCEED_LABEL,
    HEADLINE,
    format_stats_line,
    get_game_display_name,
)
from watcher import (
    ApiClient,
    GameLaunchTracker,
    GameWatcher,
    build_game_event_payload,
    load_config,
    parse_tasklist_csv,
)


class FakeApiClient(ApiClient):
    def __init__(
        self,
        watched: list[str] | None = None,
        stats: dict[str, Any] | None = None,
    ) -> None:
        super().__init__("http://127.0.0.1:8765")
        self._watched = watched
        self._stats = stats
        self.posted_events: list[dict[str, str]] = []

    def fetch_watched_exes(self, fallback: list[str]) -> list[str]:
        if self._watched is not None:
            return list(self._watched)
        return list(fallback)

    def fetch_stats_summary(self) -> dict[str, Any] | None:
        return self._stats

    def post_game_event(self, exe_name: str, action: str) -> dict[str, Any] | None:
        payload = {"exe_name": exe_name, "action": action}
        self.posted_events.append(payload)
        return {
            "ok": True,
            "exe_name": exe_name,
            "action": action,
            "today_game_proceeded": 1 if action == "proceeded" else 0,
            "today_game_cancelled": 1 if action == "cancelled" else 0,
        }


class FakeScanner:
    def __init__(self, processes: list[tuple[int, str]]) -> None:
        self.processes = processes

    def list_processes(self) -> list[tuple[int, str]]:
        return list(self.processes)


def test_load_config_defaults() -> None:
    cfg = load_config(WATCHER_DIR / "config.json")
    assert cfg["api_base_url"] == "http://127.0.0.1:8765"
    assert cfg["poll_interval_seconds"] == 3.0
    for exe in (
        "fczf.exe",
        "fconline.exe",
        "LeagueClient.exe",
        "League of Legends.exe",
        "LOSTARK.exe",
        "steam.exe",
        "Lethal Company.exe",
        "VALORANT-Win64-Shipping.exe",
        "Overwatch.exe",
        "MapleStory.exe",
        "GenshinImpact.exe",
        "StarRail.exe",
    ):
        assert exe in cfg["watched_game_exes"]


def test_game_display_names() -> None:
    assert get_game_display_name("fczf.exe") == "FC 온라인 (피파 온라인 4)"
    assert get_game_display_name("FCZF.EXE") == "FC 온라인 (피파 온라인 4)"
    assert get_game_display_name("fconline.exe") == "FC 온라인 런처"
    assert get_game_display_name("LeagueClient.exe") == "리그 오브 레전드 / TFT"
    assert get_game_display_name("League of Legends.exe") == "리그 오브 레전드 / TFT"
    assert get_game_display_name("LOSTARK.exe") == "로스트아크"
    assert get_game_display_name("stove.exe") == "스토브 클라이언트"
    assert get_game_display_name("STOVE.EXE") == "스토브 클라이언트"
    assert get_game_display_name("steam.exe") == "Steam"
    assert get_game_display_name("Lethal Company.exe") == "리썰 컴퍼니"
    assert get_game_display_name("UnknownGame.exe") == "UnknownGame.exe"


def test_process_diff_case_insensitive() -> None:
    tracker = GameLaunchTracker(snooze_cooldown_seconds=60.0)
    watched = ["VALORANT-Win64-Shipping.exe", "LeagueClient.exe"]

    procs = [
        (100, "explorer.exe"),
        (200, "valorant-win64-shipping.exe"),
        (300, "chrome.exe"),
    ]
    detected = tracker.diff(procs, watched, now=10.0)
    assert detected == [(200, "valorant-win64-shipping.exe")]


def test_pid_deduplication_while_running() -> None:
    tracker = GameLaunchTracker(snooze_cooldown_seconds=0.0)
    watched = ["Overwatch.exe"]

    procs = [(400, "Overwatch.exe")]
    assert tracker.diff(procs, watched, now=1.0) == [(400, "Overwatch.exe")]
    # Same PID still running -> must NOT nag again.
    assert tracker.diff(procs, watched, now=5.0) == []
    assert tracker.diff(procs, watched, now=500.0) == []


def test_exit_and_relaunch_respects_cooldown() -> None:
    tracker = GameLaunchTracker(snooze_cooldown_seconds=120.0)
    watched = ["GenshinImpact.exe"]

    # First launch at t=0.
    assert tracker.diff([(500, "GenshinImpact.exe")], watched, now=0.0) == [
        (500, "GenshinImpact.exe")
    ]
    # Exits at t=30.
    assert tracker.diff([], watched, now=30.0) == []
    # Relaunches with new PID inside cooldown (t=60 < 120) -> suppressed.
    assert tracker.diff([(501, "GenshinImpact.exe")], watched, now=60.0) == []
    # Exits again and relaunches after cooldown (t=150 >= 120) -> triggers.
    assert tracker.diff([], watched, now=140.0) == []
    assert tracker.diff([(502, "GenshinImpact.exe")], watched, now=150.0) == [
        (502, "GenshinImpact.exe")
    ]


def test_parse_tasklist_csv() -> None:
    sample = (
        '"System Idle Process","0","Services","0","8 K"\n'
        '"LeagueClient.exe","12345","Console","1","250,000 K"\n'
        '"bad_row"\n'
    )
    parsed = parse_tasklist_csv(sample)
    assert parsed == [(0, "System Idle Process"), (12345, "LeagueClient.exe")]


def test_build_game_event_payload_validation() -> None:
    assert build_game_event_payload("maple.exe", "cancelled") == {
        "exe_name": "maple.exe",
        "action": "cancelled",
    }
    assert build_game_event_payload("maple.exe", "proceeded") == {
        "exe_name": "maple.exe",
        "action": "proceeded",
    }
    with pytest.raises(ValueError):
        build_game_event_payload("maple.exe", "kill")  # type: ignore[arg-type]


def test_dialog_helpers_and_labels() -> None:
    assert HEADLINE == "잠깐! 진짜 지금 게임 실행할 거야?"
    assert BTN_CANCEL_LABEL == "⚡ 퀴즈 1세트 먼저 풀고 게임하겠다 (방어 성공)"
    assert BTN_PROCEED_LABEL == "통계 박제 감수하고 그냥 게임하겠다 (강행 기록)"

    offline_summary, offline_nudge = format_stats_line(None)
    assert "오프라인" in offline_summary
    assert offline_nudge

    online_summary, online_nudge = format_stats_line(
        {
            "today_solved": 5,
            "today_correct": 4,
            "today_skip_count": 2,
            "today_game_cancelled": 3,
            "today_game_proceeded": 1,
            "roast_message": "오늘 무시하기 2번 했어!",
        }
    )
    assert "5문제" in online_summary
    assert "2회" in online_summary
    assert online_nudge == "오늘 무시하기 2번 했어!"


def test_watcher_live_posts_and_deduplicates() -> None:
    api = FakeApiClient(
        watched=["StarRail.exe"],
        stats={"today_solved": 3, "today_correct": 2, "today_skip_count": 1},
    )
    scanner = FakeScanner([(777, "StarRail.exe")])
    cfg = load_config(WATCHER_DIR / "config.json")

    watcher = GameWatcher(
        config=cfg,
        api_client=api,
        scanner=scanner,
        dialog_fn=lambda _exe, _stats: "cancelled",
        dry_run=False,
        open_url_on_cancel=False,
    )

    events_first = watcher.poll_once(now=10.0)
    assert len(events_first) == 1
    assert events_first[0]["payload"] == {"exe_name": "StarRail.exe", "action": "cancelled"}
    assert api.posted_events == [{"exe_name": "StarRail.exe", "action": "cancelled"}]

    # Second poll while same PID runs -> no duplicate prompt or POST.
    events_second = watcher.poll_once(now=13.0)
    assert events_second == []
    assert len(api.posted_events) == 1


def test_watcher_offline_backend_graceful_fallback() -> None:
    # Port 1 is guaranteed unreachable locally.
    api = ApiClient("http://127.0.0.1:1", timeout=0.2)
    fallback = ["maple.exe"]
    assert api.fetch_watched_exes(fallback) == fallback
    assert api.fetch_stats_summary() is None
    assert api.post_game_event("maple.exe", "proceeded") is None


@pytest.mark.parametrize("choice", ["proceeded", "cancelled"])
def test_cli_simulate_dry_run(choice: str) -> None:
    script = WATCHER_DIR / "watcher.py"
    completed = subprocess.run(
        [
            sys.executable,
            str(script),
            "--dry-run",
            "--simulate",
            "VALORANT-Win64-Shipping.exe",
            "--auto-choice",
            choice,
            "--api-base-url",
            "http://127.0.0.1:1",
            "--no-open-url",
        ],
        capture_output=True,
        text=True,
        encoding="utf-8",
        timeout=15,
        check=False,
    )
    assert completed.returncode == 0, completed.stderr
    data = json.loads(completed.stdout.strip())
    assert data["mode"] == "dry_run"
    assert data["exe_name"] == "VALORANT-Win64-Shipping.exe"
    assert data["action"] == choice
    assert data["payload"] == {
        "exe_name": "VALORANT-Win64-Shipping.exe",
        "action": choice,
    }
    assert data["endpoint"].endswith("/api/game/event")
