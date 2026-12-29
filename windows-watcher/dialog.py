"""Campus Physics Lab frameless Always-On-Top game launch alert dialog with Win32 fallback."""

from __future__ import annotations

import ctypes
import random
import sys
from typing import Any, Literal

Action = Literal["proceeded", "cancelled"]

HEADLINE = "잠깐! 진짜 지금 게임 실행할 거야?"
BTN_CANCEL_LABEL = "⚡ 퀴즈 1세트 먼저 풀고 게임하겠다 (방어 성공)"
BTN_PROCEED_LABEL = "통계 박제 감수하고 그냥 게임하겠다 (강행 기록)"

GAME_DISPLAY_NAMES: dict[str, str] = {
    "fczf.exe": "FC 온라인 (피파 온라인 4)",
    "fconline.exe": "FC 온라인 런처",
    "leagueclient.exe": "리그 오브 레전드 / TFT",
    "league of legends.exe": "리그 오브 레전드 / TFT",
    "lostark.exe": "로스트아크",
    "stove.exe": "스토브 클라이언트",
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

# Campus Physics Lab light palette aligned with the v1.0.5 desktop alert window.
COLOR_BG = "#EEF2F6"
COLOR_CARD = "#FFFFFF"
COLOR_BORDER = "#1D4ED8"
COLOR_BORDER_ALERT = "#DC2626"
COLOR_TEXT = "#0F172A"
COLOR_MUTED = "#475569"
COLOR_ACCENT = "#1D4ED8"
COLOR_ACCENT_HOVER = "#1E40AF"
COLOR_SECONDARY = "#FFFFFF"
COLOR_SECONDARY_BORDER = "#CBD5E1"
COLOR_SECONDARY_HOVER = "#FEF2F2"
COLOR_NUDGE_BG = "#FFFBEB"
COLOR_NUDGE_BORDER = "#FDE68A"
COLOR_WARNING = "#D97706"
COLOR_SUCCESS = "#059669"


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
    """Display a frameless Campus Physics Lab Always-On-Top tkinter alert."""
    import tkinter as tk

    result: dict[str, Action] = {"action": "proceeded"}
    state: dict[str, Any] = {"chosen": False, "closed": False, "pulse_ticks": 0, "drag_x": 0, "drag_y": 0}
    summary_text, nudge_text = format_stats_line(stats)

    root = tk.Tk()
    root.title("Hard Study Guard")
    root.overrideredirect(True)
    root.configure(bg=COLOR_BORDER)
    root.resizable(False, False)
    root.attributes("-topmost", True)

    width, height = 520, 384
    screen_w = root.winfo_screenwidth()
    screen_h = root.winfo_screenheight()
    pos_x = max(0, (screen_w - width) // 2)
    pos_y = max(0, int((screen_h - height) * 0.32))
    root.geometry(f"{width}x{height}+{pos_x}+{pos_y}")

    def choose(action: Action) -> None:
        if state["closed"]:
            return
        state["chosen"] = True
        state["closed"] = True
        result["action"] = action
        try:
            root.quit()
            root.destroy()
        except Exception:
            pass

    def pulse_border() -> None:
        if state["closed"]:
            return
        ticks = int(state["pulse_ticks"])
        if ticks <= 0:
            root.configure(bg=COLOR_BORDER)
            outer.configure(highlightbackground=COLOR_BORDER)
            return
        color = COLOR_BORDER_ALERT if (ticks % 2 == 1) else COLOR_BORDER
        root.configure(bg=color)
        outer.configure(highlightbackground=color)
        state["pulse_ticks"] = ticks - 1
        root.after(120, pulse_border)

    def block_close(_event: Any = None) -> str:
        if state["chosen"]:
            return "break"
        state["pulse_ticks"] = 5
        pulse_border()
        try:
            root.bell()
        except Exception:
            pass
        return "break"

    def keep_topmost() -> None:
        if state["closed"] or state["chosen"]:
            return
        try:
            root.attributes("-topmost", True)
            root.lift()
        except Exception:
            return
        root.after(250, keep_topmost)

    # Block titlebar close / Alt+F4 bypasses until user explicitly chooses a button.
    root.protocol("WM_DELETE_WINDOW", block_close)
    root.bind("<Alt-F4>", block_close)
    root.bind("<Escape>", block_close)

    # 2px outer blue border frame (pulses red on blocked close attempt).
    outer = tk.Frame(
        root,
        bg=COLOR_CARD,
        highlightbackground=COLOR_BORDER,
        highlightthickness=2,
    )
    outer.pack(fill="both", expand=True)

    # 5px cobalt top accent bar.
    accent_bar = tk.Frame(outer, bg=COLOR_ACCENT, height=5)
    accent_bar.pack(fill="x")

    # Draggable top header (no X button).
    header = tk.Frame(outer, bg=COLOR_BG, padx=20, pady=12, cursor="fleur")
    header.pack(fill="x")

    def on_drag_start(event: Any) -> None:
        state["drag_x"] = event.x_root - root.winfo_x()
        state["drag_y"] = event.y_root - root.winfo_y()

    def on_drag_motion(event: Any) -> None:
        new_x = event.x_root - int(state["drag_x"])
        new_y = event.y_root - int(state["drag_y"])
        root.geometry(f"+{new_x}+{new_y}")

    header_left = tk.Frame(header, bg=COLOR_BG)
    header_left.pack(side="left", fill="x", expand=True)

    title_lbl = tk.Label(
        header_left,
        text="Hard Study 게이트키퍼",
        bg=COLOR_BG,
        fg=COLOR_TEXT,
        font=("Malgun Gothic", 10, "bold"),
        anchor="w",
    )
    title_lbl.pack(fill="x")

    sub_lbl = tk.Label(
        header_left,
        text="CAMPUS PHYSICS LAB · 실시간 게임 감지",
        bg=COLOR_BG,
        fg=COLOR_MUTED,
        font=("Segoe UI", 8),
        anchor="w",
    )
    sub_lbl.pack(fill="x")

    pin_pill = tk.Label(
        header,
        text="📌 최상위 고정 · 선택 필수",
        bg=COLOR_CARD,
        fg=COLOR_ACCENT,
        font=("Malgun Gothic", 8, "bold"),
        padx=10,
        pady=4,
        highlightbackground="#BFDBFE",
        highlightthickness=1,
    )
    pin_pill.pack(side="right")

    for drag_widget in (header, header_left, title_lbl, sub_lbl, pin_pill):
        drag_widget.bind("<ButtonPress-1>", on_drag_start)
        drag_widget.bind("<B1-Motion>", on_drag_motion)

    body = tk.Frame(outer, bg=COLOR_CARD, padx=22, pady=16)
    body.pack(fill="both", expand=True)

    headline_label = tk.Label(
        body,
        text=HEADLINE,
        bg=COLOR_CARD,
        fg=COLOR_TEXT,
        font=("Malgun Gothic", 14, "bold"),
        anchor="w",
        pady=2,
    )
    headline_label.pack(fill="x")

    display_name = get_game_display_name(exe_name)
    exe_frame = tk.Frame(
        body,
        bg=COLOR_BG,
        padx=12,
        pady=8,
        highlightbackground=COLOR_SECONDARY_BORDER,
        highlightthickness=1,
    )
    exe_frame.pack(fill="x", pady=(8, 10))

    tk.Label(
        exe_frame,
        text=display_name,
        bg=COLOR_BG,
        fg=COLOR_TEXT,
        font=("Malgun Gothic", 10, "bold"),
    ).pack(side="left")

    if display_name != exe_name:
        tk.Label(
            exe_frame,
            text=exe_name,
            bg=COLOR_CARD,
            fg=COLOR_MUTED,
            font=("Consolas", 9),
            padx=6,
            pady=1,
        ).pack(side="left", padx=(8, 0))

    tk.Label(
        exe_frame,
        text="실행 감지",
        bg=COLOR_NUDGE_BG,
        fg=COLOR_WARNING,
        font=("Malgun Gothic", 8, "bold"),
        padx=8,
        pady=2,
    ).pack(side="right")

    # 3 KPI chips.
    kpi_row = tk.Frame(body, bg=COLOR_CARD)
    kpi_row.pack(fill="x", pady=(0, 10))

    today_solved = int(stats.get("today_solved", 0) or 0) if stats else 0
    game_cancelled = int(stats.get("today_game_cancelled", 0) or 0) if stats else 0
    today_skip = int(stats.get("today_skip_count", 0) or 0) if stats else 0
    game_proceeded = int(stats.get("today_game_proceeded", 0) or 0) if stats else 0

    for idx, (label, fg_color, bg_color) in enumerate(
        [
            (f"오늘 풀이 {today_solved}문제", COLOR_ACCENT, "#EFF6FF"),
            (f"방어 성공 {game_cancelled}회", COLOR_SUCCESS, "#ECFDF5"),
            (f"강행·도망 {game_proceeded + today_skip}회", COLOR_WARNING, COLOR_NUDGE_BG),
        ]
    ):
        chip = tk.Label(
            kpi_row,
            text=label,
            bg=bg_color,
            fg=fg_color,
            font=("Malgun Gothic", 9, "bold"),
            padx=10,
            pady=5,
        )
        pad_right = 6 if idx < 2 else 0
        chip.pack(side="left", fill="x", expand=True, padx=(0, pad_right))

    # Warm amber nudge box.
    nudge_frame = tk.Frame(
        body,
        bg=COLOR_NUDGE_BG,
        highlightbackground=COLOR_NUDGE_BORDER,
        highlightthickness=1,
    )
    nudge_frame.pack(fill="x", pady=(0, 14))
    tk.Frame(nudge_frame, bg=COLOR_WARNING, width=4).pack(side="left", fill="y")
    nudge_inner = tk.Frame(nudge_frame, bg=COLOR_NUDGE_BG, padx=12, pady=8)
    nudge_inner.pack(side="left", fill="x", expand=True)

    tk.Label(
        nudge_inner,
        text=summary_text,
        bg=COLOR_NUDGE_BG,
        fg=COLOR_MUTED,
        font=("Malgun Gothic", 8),
        anchor="w",
        wraplength=420,
        justify="left",
    ).pack(fill="x")
    tk.Label(
        nudge_inner,
        text=f"“{nudge_text}”",
        bg=COLOR_NUDGE_BG,
        fg=COLOR_TEXT,
        font=("Malgun Gothic", 9, "bold"),
        anchor="w",
        wraplength=420,
        justify="left",
        pady=2,
    ).pack(fill="x")

    # Stacked full-width commitment buttons.
    btn_quiz = tk.Button(
        body,
        text=BTN_CANCEL_LABEL,
        command=lambda: choose("cancelled"),
        bg=COLOR_ACCENT,
        fg="#FFFFFF",
        activebackground=COLOR_ACCENT_HOVER,
        activeforeground="#FFFFFF",
        relief="flat",
        bd=0,
        pady=10,
        font=("Malgun Gothic", 10, "bold"),
        cursor="hand2",
    )
    btn_quiz.pack(fill="x", pady=(0, 8))

    btn_proceed = tk.Button(
        body,
        text=BTN_PROCEED_LABEL,
        command=lambda: choose("proceeded"),
        bg=COLOR_SECONDARY,
        fg=COLOR_MUTED,
        activebackground=COLOR_SECONDARY_HOVER,
        activeforeground=COLOR_BORDER_ALERT,
        relief="solid",
        bd=1,
        highlightbackground=COLOR_SECONDARY_BORDER,
        pady=8,
        font=("Malgun Gothic", 9),
        cursor="hand2",
    )
    btn_proceed.pack(fill="x")

    root.lift()
    root.focus_force()
    try:
        btn_quiz.focus_set()
    except Exception:
        pass

    root.after(250, keep_topmost)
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
    """Show frameless Always-On-Top tkinter alert, falling back to Win32 MessageBoxW."""
    try:
        return _show_tkinter_dialog(exe_name, stats)
    except Exception as exc:
        print(f"[dialog] tkinter fallback triggered: {exc}", file=sys.stderr)
        return _show_win32_messagebox(exe_name, stats)
