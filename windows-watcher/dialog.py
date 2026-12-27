"""Dark always-on-top game launch confirmation dialog with Win32 fallback."""

from __future__ import annotations

import ctypes
import random
import sys
from typing import Any, Literal

Action = Literal["proceeded", "cancelled"]

HEADLINE = "잠깐! 진짜 지금 게임 실행할 거야?"
BTN_CANCEL_LABEL = "잠깐, 퀴즈 1세트 먼저 풀기"
BTN_PROCEED_LABEL = "응, 알고 있어 (기록하고 계속하기)"

GAME_DISPLAY_NAMES: dict[str, str] = {
    "fczf.exe": "FC 온라인 (피파 온라인 4)",
    "fconline.exe": "FC 온라인 런처",
    "leagueclient.exe": "리그 오브 레전드 / TFT",
    "league of legends.exe": "리그 오브 레전드 / TFT",
    "lostark.exe": "로스트아크",
    "steam.exe": "Steam",
    "lethal company.exe": "리썰 컴퍼니",
    "valorant-win64-shipping.exe": "발로란트 (VALORANT)",
    "overwatch.exe": "오버워치 2",
    "maplestory.exe": "메이플스토리",
    "maple.exe": "메이플스토리",
    "genshinimpact.exe": "원신 (Genshin Impact)",
    "starrail.exe": "붕괴: 스타레일",
}


def get_game_display_name(exe_name: str) -> str:
    """Return friendly Korean game name for a watched executable."""
    cleaned = str(exe_name).strip()
    return GAME_DISPLAY_NAMES.get(cleaned.lower(), cleaned)

DEFAULT_NUDGE_MESSAGES = [
    "최애 버튜버 클립 보기 전에 1세트만 털어내자. 딱 1분이면 돼!",
    "지금 게임 켜면 오늘 굿즈 통판 일본어 해석은 내일의 나한테 떠넘기는 거야.",
    "공부 1세트 = 당당한 게임 타임! 잠깐 머리만 식히고 켜는 건 어때?",
    "랭크 연패하면 멘탈만 나가지만, 퀴즈는 맞추면 경험치가 쌓인다!",
    "프로세스는 절대 안 끌게. 대신 네 양심한테 딱 한 번만 물어볼게.",
]

# Dark indigo/violet palette matching the companion Flutter app.
COLOR_BG = "#12131F"
COLOR_CARD = "#1B1D30"
COLOR_BORDER = "#2E3356"
COLOR_TEXT = "#F2F4FF"
COLOR_MUTED = "#A6ACCD"
COLOR_ACCENT = "#7C6CF6"
COLOR_ACCENT_HOVER = "#9284FF"
COLOR_SECONDARY = "#2B2F4A"
COLOR_SECONDARY_HOVER = "#383D5E"
COLOR_WARNING = "#F59E0B"
COLOR_SUCCESS = "#34D399"


def format_stats_line(stats: dict[str, Any] | None) -> tuple[str, str]:
    """Return (solved_skip_summary, nudge_message) from /api/stats/summary."""
    if stats is None:
        return (
            "백엔드 오프라인 — 오늘 통계 조회 불가",
            random.choice(DEFAULT_NUDGE_MESSAGES),
        )

    today_solved = int(stats.get("today_solved", 0) or 0)
    today_correct = int(stats.get("today_correct", 0) or 0)
    today_skip = int(stats.get("today_skip_count", 0) or 0)
    game_cancelled = int(stats.get("today_game_cancelled", 0) or 0)
    game_proceeded = int(stats.get("today_game_proceeded", 0) or 0)

    summary = (
        f"오늘 푼 퀴즈 {today_solved}문제 (정답 {today_correct})  ·  "
        f"무시하기 {today_skip}회  ·  "
        f"게임 방어 {game_cancelled} / 강행 {game_proceeded}"
    )

    roast = str(stats.get("roast_message") or "").strip()
    nudge = roast if roast else random.choice(DEFAULT_NUDGE_MESSAGES)
    return summary, nudge


def _show_tkinter_dialog(exe_name: str, stats: dict[str, Any] | None) -> Action:
    """Display a sleek dark always-on-top tkinter confirmation window."""
    import tkinter as tk

    result: dict[str, Action] = {"action": "proceeded"}
    summary_text, nudge_text = format_stats_line(stats)

    root = tk.Tk()
    root.title("Hard Study Guard")
    root.configure(bg=COLOR_BG)
    root.resizable(False, False)
    root.attributes("-topmost", True)

    width, height = 500, 320
    screen_w = root.winfo_screenwidth()
    screen_h = root.winfo_screenheight()
    pos_x = max(0, (screen_w - width) // 2)
    pos_y = max(0, (screen_h - height) // 3)
    root.geometry(f"{width}x{height}+{pos_x}+{pos_y}")

    def choose(action: Action) -> None:
        result["action"] = action
        root.quit()
        root.destroy()

    root.protocol("WM_DELETE_WINDOW", lambda: choose("proceeded"))
    root.bind("<Escape>", lambda _event: choose("cancelled"))

    outer = tk.Frame(
        root,
        bg=COLOR_CARD,
        highlightbackground=COLOR_BORDER,
        highlightthickness=1,
        padx=24,
        pady=22,
    )
    outer.pack(fill="both", expand=True, padx=14, pady=14)

    badge = tk.Label(
        outer,
        text="GAME LAUNCH DETECTED",
        bg=COLOR_CARD,
        fg=COLOR_WARNING,
        font=("Segoe UI", 9, "bold"),
        anchor="w",
    )
    badge.pack(fill="x")

    headline_label = tk.Label(
        outer,
        text=HEADLINE,
        bg=COLOR_CARD,
        fg=COLOR_TEXT,
        font=("Malgun Gothic", 15, "bold"),
        anchor="w",
        pady=6,
    )
    headline_label.pack(fill="x")

    display_name = get_game_display_name(exe_name)
    exe_label_text = f"{display_name} ({exe_name})" if display_name != exe_name else exe_name

    exe_frame = tk.Frame(outer, bg=COLOR_BG, padx=12, pady=8)
    exe_frame.pack(fill="x", pady=(2, 10))
    tk.Label(
        exe_frame,
        text="감지된 게임:",
        bg=COLOR_BG,
        fg=COLOR_MUTED,
        font=("Malgun Gothic", 9),
    ).pack(side="left")
    tk.Label(
        exe_frame,
        text=exe_label_text,
        bg=COLOR_BG,
        fg=COLOR_SUCCESS,
        font=("Malgun Gothic", 10, "bold"),
    ).pack(side="left", padx=(8, 0))

    stats_label = tk.Label(
        outer,
        text=summary_text,
        bg=COLOR_CARD,
        fg=COLOR_MUTED,
        font=("Malgun Gothic", 9),
        anchor="w",
        wraplength=420,
        justify="left",
    )
    stats_label.pack(fill="x", pady=(0, 8))

    nudge_label = tk.Label(
        outer,
        text=f"“{nudge_text}”",
        bg=COLOR_CARD,
        fg=COLOR_TEXT,
        font=("Malgun Gothic", 10),
        anchor="w",
        wraplength=420,
        justify="left",
    )
    nudge_label.pack(fill="x", pady=(0, 18))

    btn_row = tk.Frame(outer, bg=COLOR_CARD)
    btn_row.pack(fill="x", side="bottom")

    btn_quiz = tk.Button(
        btn_row,
        text=BTN_CANCEL_LABEL,
        command=lambda: choose("cancelled"),
        bg=COLOR_ACCENT,
        fg="#FFFFFF",
        activebackground=COLOR_ACCENT_HOVER,
        activeforeground="#FFFFFF",
        relief="flat",
        bd=0,
        padx=14,
        pady=10,
        font=("Malgun Gothic", 10, "bold"),
        cursor="hand2",
    )
    btn_quiz.pack(side="left", fill="x", expand=True, padx=(0, 6))

    btn_proceed = tk.Button(
        btn_row,
        text=BTN_PROCEED_LABEL,
        command=lambda: choose("proceeded"),
        bg=COLOR_SECONDARY,
        fg=COLOR_TEXT,
        activebackground=COLOR_SECONDARY_HOVER,
        activeforeground=COLOR_TEXT,
        relief="flat",
        bd=0,
        padx=12,
        pady=10,
        font=("Malgun Gothic", 9),
        cursor="hand2",
    )
    btn_proceed.pack(side="left", fill="x", expand=True, padx=(6, 0))

    root.lift()
    root.focus_force()
    try:
        btn_quiz.focus_set()
    except Exception:
        pass

    root.mainloop()
    return result["action"]


def _show_win32_messagebox(exe_name: str, stats: dict[str, Any] | None) -> Action:
    """Fallback using Win32 MessageBoxW when tkinter is unavailable."""
    summary_text, nudge_text = format_stats_line(stats)
    display_name = get_game_display_name(exe_name)
    game_line = f"{display_name} ({exe_name})" if display_name != exe_name else exe_name
    body = (
        f"{HEADLINE}\n\n"
        f"감지된 게임: {game_line}\n"
        f"{summary_text}\n\n"
        f"{nudge_text}\n\n"
        f"[예(Yes)] {BTN_CANCEL_LABEL}\n"
        f"[아니오(No)] {BTN_PROCEED_LABEL}"
    )

    MB_YESNO = 0x00000004
    MB_ICONQUESTION = 0x00000020
    MB_TOPMOST = 0x00040000
    MB_SETFOREGROUND = 0x00010000
    IDYES = 6

    if sys.platform != "win32":
        return "proceeded"

    response = ctypes.windll.user32.MessageBoxW(
        0,
        body,
        "Hard Study Guard",
        MB_YESNO | MB_ICONQUESTION | MB_TOPMOST | MB_SETFOREGROUND,
    )
    return "cancelled" if response == IDYES else "proceeded"


def show_confirmation_dialog(exe_name: str, stats: dict[str, Any] | None = None) -> Action:
    """Show tkinter confirmation dialog, falling back to Win32 MessageBoxW."""
    try:
        return _show_tkinter_dialog(exe_name, stats)
    except Exception as exc:
        print(f"[dialog] tkinter fallback triggered: {exc}", file=sys.stderr)
        return _show_win32_messagebox(exe_name, stats)
