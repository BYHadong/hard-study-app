from __future__ import annotations


def build_skip_roast(today_skip_count: int, week_skip_count: int) -> str:
    if today_skip_count == 1:
        return (
            f"오늘 벌써 1번째 도망입니다. 15분만 열어드릴게요. "
            f"(이번 주 누적 무시: {week_skip_count}회 — 오시가 보면 살짝 실망할지도?)"
        )
    if today_skip_count == 2:
        return (
            f"오늘 2번째 스킵! 손가락은 빠른데 문제는 안 푸는군요. "
            f"이번 주 {week_skip_count}회째 도주 기록 완료."
        )
    if today_skip_count <= 4:
        return (
            f"오늘 {today_skip_count}회 무시, 이번 주 {week_skip_count}회! "
            f"이 기세면 통판 굿즈 배송 기다리는 것보다 공부가 더 밀립니다."
        )
    return (
        f"레전드 달성: 오늘 {today_skip_count}회 / 이번 주 {week_skip_count}회 도망! "
        f"15분 뒤에 또 만납시다. 다음엔 딱 1문제만 풀어줘요."
    )


def build_stats_roast(
    today_solved: int,
    week_solved: int,
    today_skip_count: int,
    week_skip_count: int,
    defended_count: int,
) -> tuple[int, str]:
    """Return (roast_level, roast_message). Higher level = harsher/funnier."""
    if week_skip_count == 0 and week_solved > 0:
        return (
            0,
            f"완벽 방어 중! 이번 주 딴짓 {defended_count}회 방어, {week_solved}문제 해결, 무시 0회. 폼 미쳤다!",
        )
    if week_skip_count == 0 and week_solved == 0:
        return (
            0,
            "아직 이번 주 기록이 조용합니다. 가볍게 1문제만 풀고 시작해 볼까요?",
        )
    if week_skip_count <= 2 and week_solved >= week_skip_count * 2:
        return (
            1,
            f"나쁘지 않아요! 이번 주 {week_solved}문제 풀고, 딱 {week_skip_count}번만 눈 질끈 감고 도망쳤습니다.",
        )
    if week_skip_count <= 5:
        return (
            2,
            f"이번 주에 문제를 {week_skip_count}번 건너뛰고 도망쳤습니다. "
            f"(오늘 풀이 {today_solved}회 / 무시 {today_skip_count}회) — 다음엔 1문제만 방어해 봅시다!",
        )
    if week_skip_count <= 10:
        return (
            3,
            f"경고등 점멸! 이번 주 {week_skip_count}번이나 도망쳤습니다. "
            f"키리누키 한 편 볼 시간에 1문제는 풉니다. 진짜로요.",
        )
    return (
        4,
        f"팩폭 경보: 이번 주 {week_skip_count}회 스킵! "
        f"이 정도면 게이트가 장식장 수준입니다. 지금 당장 오답 노트 1개만 털어봅시다.",
    )
