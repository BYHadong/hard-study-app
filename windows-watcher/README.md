# Windows Game Launch Watcher (`windows-watcher`)

Windows에서 감시 대상 게임(`.exe`)이 실행될 때 **절대 게임을 강제 종료하거나 일시정지하지 않고**, 화면 최상단(Always-On-Top)에 다크 모드 확인 창을 띄워 "잠깐! 진짜 지금 게임 실행할 거야?"라고 친근하게 한 번 물어보는 데몬입니다.

## 주요 동작

1. **주기적 감시 목록 동기화**: `GET http://127.0.0.1:8765/api/settings`에서 `watched_game_exes`를 주기적으로 가져옵니다. 백엔드가 오프라인이면 `config.json`의 기본 목록을 사용합니다.
2. **3초 폴링 & 중복 방지**:
   - 실행 중인 프로세스를 3초마다 확인합니다 (`psutil` 우선, 미설치 시 Windows `tasklist /FO CSV /NH` 자동 폴백).
   - `(pid, exe_name)` 단위로 실행 중인 게임을 추적해 **실행 시 딱 1번만** 묻고, 게임이 종료되기 전까지 다시 귀찮게 하지 않습니다.
   - `snooze_cooldown_seconds`(기본 300초) 동안 같은 게임의 연속 재알림도 억제합니다.
3. **확인 창 (Always-On-Top)**:
   - 백엔드 `GET /api/stats/summary`에서 오늘 푼 퀴즈 수, 무시하기(스킵) 횟수, 팩폭 메시지를 가져옵니다 (오프라인 시 로컬 문구로 대체).
   - `tkinter` 다크 모드 창을 사용하며, `tkinter` 오류 시 Win32 `MessageBoxW`로 자동 폴백합니다.
   - 버튼 1: **"잠깐, 퀴즈 1세트 먼저 풀기"** → `POST /api/game/event` (`{"exe_name": ..., "action": "cancelled"}`) 전송 후 `study_url` 열기
   - 버튼 2: **"응, 알고 있어 (기록하고 계속하기)"** → `POST /api/game/event` (`{"exe_name": ..., "action": "proceeded"}`) 전송 후 창 닫기

## 설치 및 실행

PowerShell에서:

```powershell
# 가상환경 생성 및 패키지 설치
C:\Python313\python.exe -m venv d:\project\hard_study_working\windows-watcher\.venv
d:\project\hard_study_working\windows-watcher\.venv\Scripts\pip.exe install -r d:\project\hard_study_working\windows-watcher\requirements.txt

# 실행
powershell -ExecutionPolicy Bypass -File d:\project\hard_study_working\windows-watcher\run_watcher.ps1
```

## CLI 옵션

- `--dry-run`: 실제 `POST /api/game/event` 전송 및 브라우저 실행 없이 생성된 JSON 페이로드만 출력합니다.
- `--simulate <exe_name>`: 지정한 게임 실행을 1회 시뮬레이션합니다.
- `--auto-choice <proceeded|cancelled>`: GUI 창을 띄우지 않고 선택 결과를 자동으로 지정합니다.
- `--once`: 1회 폴링만 수행하고 종료합니다.
- `--interval <seconds>`: 폴링 주기를 재정의합니다.
- `--api-base-url <url>`: 백엔드 API 주소를 재정의합니다.
- `--no-open-url`: `cancelled` 선택 시 브라우저 열기를 비활성화합니다.

예시 (헤드리스 시뮬레이션):

```powershell
d:\project\hard_study_working\windows-watcher\.venv\Scripts\python.exe d:\project\hard_study_working\windows-watcher\watcher.py --dry-run --simulate VALORANT-Win64-Shipping.exe --auto-choice cancelled
```

## 테스트

```powershell
d:\project\hard_study_working\windows-watcher\.venv\Scripts\pytest.exe d:\project\hard_study_working\windows-watcher\test_watcher.py -v
```

## 설정 파일 (`config.json`)

```json
{
  "api_base_url": "http://127.0.0.1:8765",
  "poll_interval_seconds": 3.0,
  "settings_refresh_seconds": 30.0,
  "snooze_cooldown_seconds": 300.0,
  "study_url": "http://127.0.0.1:8765/docs",
  "watched_game_exes": [
    "VALORANT-Win64-Shipping.exe",
    "LeagueClient.exe",
    "Overwatch.exe",
    "GenshinImpact.exe",
    "StarRail.exe",
    "maple.exe",
    "MapleStory.exe"
  ]
}
```
