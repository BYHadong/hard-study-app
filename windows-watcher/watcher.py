"""Windows Game Launch Detector & Friendly Nudge Confirmation daemon.

IMPORTANT: Never terminates, suspends, or modifies any game process.
"""

from __future__ import annotations

import argparse
import csv
import io
import json
import subprocess
import sys
import time
import urllib.error
import urllib.request
import webbrowser
from pathlib import Path
from typing import Any, Callable, Iterable

from dialog import Action, get_game_display_name, show_confirmation_dialog

try:
    import psutil  # type: ignore
except ImportError:
    psutil = None

try:
    import httpx  # type: ignore
except ImportError:
    httpx = None

DEFAULT_CONFIG: dict[str, Any] = {
    "api_base_url": "http://127.0.0.1:8765",
    "poll_interval_seconds": 3.0,
    "settings_refresh_seconds": 30.0,
    "snooze_cooldown_seconds": 300.0,
    "study_url": "http://127.0.0.1:8765/docs",
    "watched_game_exes": [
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
    ],
}


def load_config(config_path: Path | None = None) -> dict[str, Any]:
    """Load config.json merged over DEFAULT_CONFIG."""
    cfg = dict(DEFAULT_CONFIG)
    cfg["watched_game_exes"] = list(DEFAULT_CONFIG["watched_game_exes"])

    path = config_path or (Path(__file__).resolve().parent / "config.json")
    if path.exists():
        raw = json.loads(path.read_text(encoding="utf-8"))
        if isinstance(raw, dict):
            cfg.update(raw)
    return cfg


def parse_tasklist_csv(output: str) -> list[tuple[int, str]]:
    """Parse `tasklist /FO CSV /NH` output into (pid, exe_name) pairs."""
    processes: list[tuple[int, str]] = []
    reader = csv.reader(io.StringIO(output))
    for row in reader:
        if len(row) < 2:
            continue
        name = row[0].strip()
        pid_str = row[1].strip().replace(",", "")
        if not name or not pid_str.isdigit():
            continue
        processes.append((int(pid_str), name))
    return processes


class ProcessScanner:
    """List active (pid, exe_name) processes via psutil or Windows tasklist."""

    def list_processes(self) -> list[tuple[int, str]]:
        if psutil is not None:
            results: list[tuple[int, str]] = []
            for proc in psutil.process_iter(["pid", "name"]):
                try:
                    info = proc.info
                    pid = info.get("pid")
                    name = info.get("name")
                    if pid is not None and name:
                        results.append((int(pid), str(name)))
                except (psutil.NoSuchProcess, psutil.AccessDenied, psutil.ZombieProcess):
                    continue
            return results

        if sys.platform != "win32":
            return []

        try:
            completed = subprocess.run(
                ["tasklist", "/FO", "CSV", "/NH"],
                capture_output=True,
                text=True,
                encoding="utf-8",
                errors="replace",
                timeout=5,
                check=False,
            )
            return parse_tasklist_csv(completed.stdout)
        except Exception as exc:
            print(f"[scanner] tasklist failed: {exc}", file=sys.stderr)
            return []


class GameLaunchTracker:
    """Tracks active (pid, exe_lower) pairs and per-exe snooze cooldowns."""

    def __init__(self, snooze_cooldown_seconds: float = 300.0) -> None:
        self.snooze_cooldown_seconds = max(0.0, float(snooze_cooldown_seconds))
        self.active_seen: set[tuple[int, str]] = set()
        self.last_prompt_at: dict[str, float] = {}

    def diff(
        self,
        processes: Iterable[tuple[int, str]],
        watched_exes: Iterable[str],
        now: float | None = None,
    ) -> list[tuple[int, str]]:
        """Return newly launched watched game processes as (pid, original_exe_name).

        Prunes exited processes from `active_seen`. Suppresses repeated alerts
        for an exe while within `snooze_cooldown_seconds` of its last alert.
        """
        current_time = time.monotonic() if now is None else float(now)
        watched_map: dict[str, str] = {}
        for exe in watched_exes:
            cleaned = str(exe).strip()
            if cleaned:
                watched_map[cleaned.lower()] = cleaned

        current_watched: list[tuple[int, str, str]] = []
        current_keys: set[tuple[int, str]] = set()

        for pid, exe_name in processes:
            key_exe = str(exe_name).strip().lower()
            if key_exe in watched_map:
                pair = (int(pid), key_exe)
                current_keys.add(pair)
                current_watched.append((int(pid), key_exe, str(exe_name).strip()))

        # Forget processes that have exited so a future relaunch can be detected.
        self.active_seen.intersection_update(current_keys)

        newly_launched: list[tuple[int, str]] = []
        for pid, key_exe, orig_name in current_watched:
            pair = (pid, key_exe)
            if pair in self.active_seen:
                continue

            # Always track as seen while running so we don't nag on every poll tick.
            self.active_seen.add(pair)

            last_time = self.last_prompt_at.get(key_exe)
            if last_time is not None and (current_time - last_time) < self.snooze_cooldown_seconds:
                continue

            self.last_prompt_at[key_exe] = current_time
            newly_launched.append((pid, orig_name))

        return newly_launched


class ApiClient:
    """Thin HTTP client for the Hard Study backend with stdlib fallback."""

    def __init__(self, base_url: str, timeout: float = 3.0) -> None:
        self.base_url = base_url.rstrip("/")
        self.timeout = timeout

    def _get_json(self, path: str) -> dict[str, Any] | None:
        url = f"{self.base_url}{path}"
        if httpx is not None:
            try:
                resp = httpx.get(url, timeout=self.timeout)
                if resp.status_code == 200:
                    data = resp.json()
                    return data if isinstance(data, dict) else None
                return None
            except Exception:
                return None

        req = urllib.request.Request(url, method="GET")
        try:
            with urllib.request.urlopen(req, timeout=self.timeout) as resp:
                if resp.status == 200:
                    data = json.loads(resp.read().decode("utf-8"))
                    return data if isinstance(data, dict) else None
                return None
        except Exception:
            return None

    def _post_json(self, path: str, payload: dict[str, Any]) -> dict[str, Any] | None:
        url = f"{self.base_url}{path}"
        if httpx is not None:
            try:
                resp = httpx.post(url, json=payload, timeout=self.timeout)
                if 200 <= resp.status_code < 300:
                    data = resp.json()
                    return data if isinstance(data, dict) else None
                return None
            except Exception:
                return None

        body = json.dumps(payload).encode("utf-8")
        req = urllib.request.Request(
            url,
            data=body,
            headers={"Content-Type": "application/json"},
            method="POST",
        )
        try:
            with urllib.request.urlopen(req, timeout=self.timeout) as resp:
                if 200 <= resp.status < 300:
                    data = json.loads(resp.read().decode("utf-8"))
                    return data if isinstance(data, dict) else None
                return None
        except (urllib.error.URLError, Exception):
            return None

    def fetch_watched_exes(self, fallback: list[str]) -> list[str]:
        """Fetch `watched_game_exes` from GET /api/settings with fallback."""
        data = self._get_json("/api/settings")
        if data and isinstance(data.get("watched_game_exes"), list):
            items = [str(x).strip() for x in data["watched_game_exes"] if str(x).strip()]
            if items:
                return items
        return list(fallback)

    def fetch_stats_summary(self) -> dict[str, Any] | None:
        """Fetch GET /api/stats/summary; return None if offline."""
        return self._get_json("/api/stats/summary")

    def post_game_event(self, exe_name: str, action: Action) -> dict[str, Any] | None:
        """Post game launch confirmation outcome to POST /api/game/event."""
        payload = {"exe_name": exe_name, "action": action}
        return self._post_json("/api/game/event", payload)


def build_game_event_payload(exe_name: str, action: Action) -> dict[str, str]:
    """Construct the exact JSON payload expected by POST /api/game/event."""
    if action not in ("proceeded", "cancelled"):
        raise ValueError(f"Unsupported action: {action!r}")
    return {"exe_name": exe_name, "action": action}


class GameWatcher:
    """Orchestrates polling, settings sync, confirmation prompt, and reporting."""

    def __init__(
        self,
        config: dict[str, Any],
        api_client: ApiClient | None = None,
        scanner: ProcessScanner | None = None,
        tracker: GameLaunchTracker | None = None,
        dialog_fn: Callable[[str, dict[str, Any] | None], Action] | None = None,
        dry_run: bool = False,
        auto_choice: Action | None = None,
        open_url_on_cancel: bool = True,
    ) -> None:
        self.config = config
        self.api_client = api_client or ApiClient(str(config["api_base_url"]))
        self.scanner = scanner or ProcessScanner()
        self.tracker = tracker or GameLaunchTracker(
            snooze_cooldown_seconds=float(config.get("snooze_cooldown_seconds", 300.0))
        )
        self.dialog_fn = dialog_fn or show_confirmation_dialog
        self.dry_run = dry_run
        self.auto_choice = auto_choice
        self.open_url_on_cancel = open_url_on_cancel

        self.watched_exes: list[str] = list(config.get("watched_game_exes", []))
        self._last_settings_refresh = 0.0

    def refresh_settings_if_due(self, force: bool = False, now: float | None = None) -> list[str]:
        current = time.monotonic() if now is None else float(now)
        interval = float(self.config.get("settings_refresh_seconds", 30.0))
        if force or self._last_settings_refresh == 0.0 or (current - self._last_settings_refresh) >= interval:
            fallback = list(self.config.get("watched_game_exes", []))
            self.watched_exes = self.api_client.fetch_watched_exes(fallback)
            self._last_settings_refresh = current
        return self.watched_exes

    def handle_detection(self, pid: int, exe_name: str) -> dict[str, Any]:
        """Handle a newly detected game launch WITHOUT touching the process."""
        stats = self.api_client.fetch_stats_summary()

        if self.auto_choice is not None:
            action: Action = self.auto_choice
        else:
            action = self.dialog_fn(exe_name, stats)

        payload = build_game_event_payload(exe_name, action)
        api_response: dict[str, Any] | None = None

        if self.dry_run:
            result = {
                "mode": "dry_run",
                "pid": pid,
                "exe_name": exe_name,
                "display_name": get_game_display_name(exe_name),
                "action": action,
                "payload": payload,
                "stats_loaded": stats is not None,
                "api_response": None,
                "endpoint": f"{self.api_client.base_url}/api/game/event",
            }
        else:
            api_response = self.api_client.post_game_event(exe_name, action)
            result = {
                "mode": "live",
                "pid": pid,
                "exe_name": exe_name,
                "display_name": get_game_display_name(exe_name),
                "action": action,
                "payload": payload,
                "stats_loaded": stats is not None,
                "api_response": api_response,
                "endpoint": f"{self.api_client.base_url}/api/game/event",
            }
            if action == "cancelled" and self.open_url_on_cancel:
                study_url = str(self.config.get("study_url") or "").strip()
                if study_url:
                    try:
                        webbrowser.open(study_url)
                    except Exception as exc:
                        print(f"[watcher] failed to open study_url: {exc}", file=sys.stderr)

        print(json.dumps(result, ensure_ascii=False))
        sys.stdout.flush()
        return result

    def poll_once(self, now: float | None = None) -> list[dict[str, Any]]:
        """Run a single scan-and-prompt pass."""
        self.refresh_settings_if_due(now=now)
        processes = self.scanner.list_processes()
        new_games = self.tracker.diff(processes, self.watched_exes, now=now)
        events: list[dict[str, Any]] = []
        for pid, exe_name in new_games:
            events.append(self.handle_detection(pid, exe_name))
        return events

    def run_forever(self) -> None:
        """Continuously watch for launched games every `poll_interval_seconds`."""
        interval = float(self.config.get("poll_interval_seconds", 3.0))
        print(
            f"[watcher] started (interval={interval}s, api={self.api_client.base_url}, "
            f"dry_run={self.dry_run}, watching={len(self.watched_exes)} exes)",
            file=sys.stderr,
        )
        try:
            while True:
                self.poll_once()
                time.sleep(interval)
        except KeyboardInterrupt:
            print("[watcher] stopped by user", file=sys.stderr)


def build_arg_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Windows Game Launch Detector & Friendly Nudge Confirmation daemon"
    )
    parser.add_argument("--config", type=Path, default=None, help="Path to config.json")
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="Print API payloads without posting or opening browser",
    )
    parser.add_argument(
        "--simulate",
        type=str,
        default=None,
        metavar="EXE_NAME",
        help="Simulate a single game launch detection (e.g. VALORANT-Win64-Shipping.exe)",
    )
    parser.add_argument(
        "--auto-choice",
        choices=("proceeded", "cancelled"),
        default=None,
        help="Automatically pick dialog action without blocking on GUI",
    )
    parser.add_argument(
        "--once",
        action="store_true",
        help="Run a single poll iteration and exit",
    )
    parser.add_argument(
        "--interval",
        type=float,
        default=None,
        help="Override poll interval in seconds",
    )
    parser.add_argument(
        "--api-base-url",
        type=str,
        default=None,
        help="Override backend API base URL",
    )
    parser.add_argument(
        "--no-open-url",
        action="store_true",
        help="Do not open study_url when user picks cancelled",
    )
    return parser


def main(argv: list[str] | None = None) -> int:
    parser = build_arg_parser()
    args = parser.parse_args(argv)

    config = load_config(args.config)
    if args.interval is not None:
        config["poll_interval_seconds"] = args.interval
    if args.api_base_url is not None:
        config["api_base_url"] = args.api_base_url

    watcher = GameWatcher(
        config=config,
        dry_run=args.dry_run,
        auto_choice=args.auto_choice,
        open_url_on_cancel=not args.no_open_url,
    )

    if args.simulate:
        watcher.handle_detection(pid=99999, exe_name=args.simulate)
        return 0

    if args.once:
        watcher.poll_once()
        return 0

    watcher.run_forever()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
