# Hard Study Working — 프로젝트 기획 및 아키텍처 문서

## 1. 프로젝트 개요 & 핵심 루프

- **목적**: 컴퓨터공학, 물리학, 영어, 일본어 학습을 위한 개인 맞춤형 행동 유도·퀴즈 게이트 시스템 (**외부 API 비용 0원**)
- **대상 플랫폼**: Windows 데스크톱, Android 모바일, Chrome 브라우저 (집 Wi-Fi 환경 중심)
- **핵심 루프**:
  ```text
  딴짓 / 지정 앱·사이트 접근
    → 퀴즈 출제 (또는 게임 실행 확인 알림)
    → 풀이 & 결과 화면 리마인드 (또는 '무시하기' 카운트)
    → 자유시간 해금 & 통계 누적
  ```

---

## 2. 확정 기능 명세

### 2.1 에스컬레이션 (연속 연장 시 난이도·문제 수 상승)
- 자유시간이 끝나고 다시 연장하려 할수록 통행세를 점진적으로 높여 자연스럽게 학습으로 유도합니다.
  - **1차 접근**: 가벼운 1문제 (영단어 / 일본어 / 기초 개념)
  - **2차 연장**: 2문제 (전공/언어 혼합)
  - **3차 이상 연장**: 3문제 이상 또는 심화 개념 문제

### 2.2 "무시하기(건너뛰기)" + 팩폭 통계
- 억지로 완전히 막혀서 스트레스를 받거나 시스템을 끄게 되는 상황을 방지합니다.
- 퀴즈 화면에서 **"무시하기(건너뛰기)"**를 허용하되, 모든 무시 횟수를 `skip_logs` 테이블에 기록합니다.
- 통계 화면에서 주간/월간 학습 성과와 함께 직설적이고 유쾌한 톤으로 리포트합니다.
  - 예: *"이번 주에 문제를 12번 건너뛰고 도망쳤습니다."*, *"이번 주 딴짓 18번 방어 → 영단어 30개, CS 개념 8개 습득"*

### 2.3 오답 복습장 & 결과 화면 리마인드
- 틀린 문제는 오답 복습장에 자동 누적되며, **SM-2 간격 반복 알고리즘**으로 재출제됩니다.
- **중요 UX 원칙**:
  - **문제 풀이 중**에는 과거 풀이 이력을 숨겨 순수하게 실력으로 풀게 합니다.
  - **정답 제출 후 결과 화면에서만** 과거 이력을 리마인드합니다.
    - 예: *"7일 전(2026-12-20)에도 풀었고, 총 3번 틀렸던 문제입니다."*

### 2.4 게임 실행 확인 알림 (Windows)
- 게임을 강제로 종료하지 않습니다.
- 감시 대상 게임(`.exe`) 실행이 감지되면 *"진짜 실행할 거야? 오늘 남은 목표: ..."* 형태의 확인 알림 팝업을 띄워 한 번 더 멈춰 생각하게 합니다.

### 2.5 집 Wi-Fi 기반 활성화 (Android)
- 집 밖에서는 자유롭게 허용합니다.
- 지정된 **집 Wi-Fi SSID**에 연결되었을 때만 모바일 퀴즈 게이트 및 집 PC 백엔드 연동이 활성화됩니다.

### 2.6 의도적으로 제외한 기능
- 유튜브 '공부 모드' 및 쇼츠(Shorts) 숨김 기능
- 별도 횟수 제한 긴급 패스
- 집 밖 오프라인 대용량 미디어·LLM 캐싱 (단, **집 Wi-Fi 연결 시 PC가 미리 생성한 `<1 MB` 텍스트 퀴즈 팩만 Android로 경량 동기화**)
- 금전 / 공개 패널티

### 2.7 Duolingo 스타일 4영역 언어 학습 & 말하기/무음 모드
- **문제 유형 확장**:
  - `mcq` (객관식), `word_blocks` (단어 블록 조립), `short_answer` (단답형), `listening` (듣기), `speaking` (말하기 발음·문장 따라하기), `self_grade` (물리학/CS 유도·개념 자가 채점 카드)
- **TTS (음성 합성)**:
  - 백엔드 `GET /api/tts?text=...&lang=ja-JP|en-US` 엔드포인트에서 `edge-tts`로 MP3를 스트리밍
  - 오프라인이거나 `edge-tts` 실패 시 HTTP `503` JSON을 반환하고, 클라이언트(Chrome/Flutter/Android) 내장 OS/브라우저 TTS로 자동 폴백
- **STT 말하기 유사도 채점**:
  - `speaking` 문제 및 일본어/영어 주관식 채점 시 문장부호·대소문자 정규화 + **가타카나→히라가나 변환**을 수행
  - 정답(`answer`)과 후리가나(`furigana_prompt`) 양쪽 모두에 대해 유사도를 비교하여 **0.82 이상이면 정답 처리** (한자 vs 가나 STT 인식 차이 공정 보정)
- **"지금은 말 못 해" 1시간 무음 모드 (`silent_mode=true`)**:
  - 도서관·야간·외출 등 소리를 내기 어려운 환경에서 `silent_mode=true`로 요청하면 `speaking` 및 `listening` 문제를 자동 제외하고 텍스트 기반 문제만 출제

---

## 3. 과목별 콘텐츠 수급 전략 (비용 0원)

| 과목 | 주요 수급 방식 | 채점/학습 방식 |
| :--- | :--- | :--- |
| **일본어** | **서브컬처 · 홀로라이브/VTuber 방송·키리누키 · 굿즈(통판, 수주생산) · 자연스러운 일상 회화** 테마 시드 + 오픈 데이터셋(JLPT/Tatoeba) + Ollama 배치 생성 | 4영역(`mcq`/`word_blocks`/`listening`/`speaking`) 자동·유사도 채점 |
| **영어** | **EN VTuber 방송 · 굿즈 해외 배송 · 개발자 일상 회화** 테마 시드 + 오픈 데이터셋(NGSL/Tatoeba) + Ollama 배치 생성 | 4영역(`mcq`/`word_blocks`/`listening`/`speaking`) 자동·유사도 채점 |
| **컴퓨터공학** | OS / 네트워크 / DB / 자료구조 핵심 개념 + 사용자 보유 교재·PDF·마크다운 노트 → 로컬 Ollama 배치 생성 | 객관식 / 단답형 / 개념 확인 |
| **물리학** | 개념 객관식 + 유도/핵심 원리 `self_grade` 카드 (사용자 보유 교재·노트 → 로컬 Ollama 배치 생성) | 문제/해설 확인 후 **자가 채점(Anki 방식: good/hard/again)** |

### PC 전용 로컬 LLM (`Ollama`) & Android 경량 퀴즈 팩 동기화
- **PC 전용 실행 (`keep_alive=0`)**: LLM은 집 PC의 Ollama (`http://127.0.0.1:11434/api/chat`, 기본 모델 `gemma4:e4b`)에서만 실행하며, **모든 호출에 `"keep_alive": 0`을 강제**해 배치 생성 직후 GPU VRAM을 즉시 반환합니다. (Android 휴대폰에는 LLM을 절대 올리지 않음)
- **지연 0초 출제**: 퀴즈가 필요할 때 실시간으로 LLM을 호출하지 않고, 미리 생성해 SQLite에 적재한 문제 풀에서 즉시 반환합니다.
- **경량 텍스트 퀴즈 팩 동기화 (`<1 MB`)**: 집 Wi-Fi 연결 시 Android가 `GET /api/sync/pack?limit=150`으로 `answer`/`furigana_prompt`/`explanation`이 포함된 경량 JSON 텍스트 팩(일반적으로 `<200 KB`)을 내려받아 로컬에서 즉시 채점하고, 풀이·건너뛰기 이력은 `POST /api/sync/upload`로 PC에 역동기화합니다.
- AI 호출부는 **`LLMProvider` 인터페이스**로 추상화하여 추후 다른 무료/외부 모델로 쉽게 교체할 수 있도록 설계합니다.

### 다중 출처 근거 검증 & 환각 차단 게이트 (Anti-Hallucination Evidence Gate — v1.0.0)
- **LLM URL 생성 금지**: 모든 참고 URL과 요약문은 `source_verifier.py`가 무료 공개 JSON/Atom API(`Wikipedia`, `Wikidata`, `MDN Web Docs`, `OpenAlex`, `arXiv`, `Crossref`, `Jisho`, `Wiktionary`, `Datamuse`, `Tatoeba`, `Free Dictionary`) 및 사용자 등록 교재에서 직접 조회해 채웁니다.
- **독립 출처 패밀리 중복 제거 (`canonical_source_family`)**: `en.wikipedia.org`, `ko.wikipedia.org`, `ja.wikipedia.org` 등 모든 언어판 위키백과는 **`wikipedia` 1개 패밀리**로 통합 취급합니다. (`wiktionary`도 동일)
- **2단계 하드 드롭 게이트 (`POST /api/generate/batch`, `MIN_INDEPENDENT_SOURCES = 3`)**:
  1. 개념별로 독립 출처 패밀리를 병렬 검색해 **3곳 미만**이면 즉시 폐기(`rejected_items` 기록).
  2. 조회된 스니펫만을 근거로 Ollama(`keep_alive=0`, `temperature=0.2`)가 문제·정답·해설·합의 요약(`consensus_note`)을 생성하고, 구조 검증 및 3개 이상 독립 출처 패밀리 인용을 통과하지 못하면 DB에 넣지 않고 폐기합니다.
- **배포 아키텍처 (v1.0.0)**: GitHub Pages(`https://byhadong.github.io/hard-study-app/`), GitHub Releases(`Setup.exe`, `Android .apk`, `ChromeExt.zip`, `Portable.zip`).
- **스포일러 방지 노출 원칙**:
  - 풀이 중(`GET /api/quiz/next`): `verification_status`, `source_count`, `independent_source_count`, `source_providers` 배지 정보만 제공(출처 문서 제목·스니펫 미노출).
  - 제출 후(`POST /api/quiz/submit`), 오답 복습장(`GET /api/wrong-notes`), 동기화 팩(`GET /api/sync/pack`): 전체 `references` 목록 및 `consensus_note`를 제공합니다.

---

## 4. 기술 스택 & 모노레포 구조

### 기술 스택
- **Backend**: Python 3.13 (`FastAPI`, `SQLite`, `Ollama` 연동, Windows 프로세스 감시 데몬)
- **Chrome Extension**: 초경량 Vanilla JS / HTML / CSS (Manifest V3)
- **App (Windows + Android)**: Flutter 단일 코드베이스 + Android 네이티브 브릿지(집 Wi-Fi SSID 감지, `UsageStatsManager`/오버레이)

### 디렉터리 구조
```text
d:\project\hard_study_working\
├── backend/              # Python FastAPI 백엔드, SQLite DB, Ollama 배치 생성기, Windows 게임 감시 데몬
├── chrome-extension/     # 초경량 Manifest V3 확장 (유튜브/라프텔/OTT 퀴즈 오버레이)
├── app/                  # Flutter 통합 앱 (Windows Desktop + Android Mobile)
└── docs/
    └── PLAN.md           # 본 기획 및 아키텍처 문서
```

---

## 5. 핵심 SQLite 데이터 모델 초안

| 테이블 | 역할 | 주요 컬럼 |
| :--- | :--- | :--- |
| `subjects` | 과목 마스터 (`CS`, `Physics`, `English`, `Japanese`) | `id`, `code`, `name`, `description` |
| `materials` | 등록한 교재/노트/단원 및 원문 청크 | `id`, `subject_id`, `title`, `source_type`, `content`, `created_at` |
| `questions` | 생성·수집된 문제 은행 | `id`, `subject_id`, `material_id`, `prompt`, `choices_json`, `answer`, `explanation`, `difficulty`, `source`, `is_self_graded`, `created_at` |
| `attempts` | 풀이 이력 (결과 화면 리마인드 & 통계 원천) | `id`, `question_id`, `is_correct`, `self_grade`, `elapsed_ms`, `attempted_at` |
| `review_schedule` | SM-2 간격 반복 상태 | `question_id`, `ease_factor`, `interval_days`, `repetitions`, `wrong_count`, `next_review_at` |
| `gate_sessions` | 사이트/앱별 에스컬레이션 단계 및 해금 시각 | `target_key`, `target_type`, `escalation_level`, `unlocked_until`, `updated_at` |
| `skip_logs` | '무시하기' 클릭 로그 (팩폭 통계용) | `id`, `target_key`, `escalation_level`, `skipped_at` |
| `settings` | 앱 설정 키-값 저장소 | `key`, `value` (집 Wi-Fi SSID, 차단 도메인/앱, 감시 `.exe` 목록, Ollama 모델명 등) |

### HTTP REST API 계약 (포트 `8765`)
| 메서드 & 경로 | 설명 |
| :--- | :--- |
| `GET /api/health` | 서버 상태, Ollama 가용 여부 및 모델명(`gemma4:e4b`), 문제 수 반환 |
| `GET /api/gate/check?target=&target_type=` | 게이트 잠금 여부, 남은 시간, 에스컬레이션 단계(`1→1문제`, `2→2문제`, `3+→3문제`, 만료 후 2시간 경과 시 초기화), 오늘 요약 |
| `GET /api/quiz/next?count=1&subject=&silent_mode=false&max_difficulty=` | SM-2 도래 복습 우선 출제. 풀이 중 **과거 오답/시도 이력 및 자동 채점 정답(`answer`) 절대 미노출**, `silent_mode=true` 시 `listening`/`speaking` 제외 |
| `POST /api/quiz/submit` | 채점(말하기/주관식 한자↔가나 정규화 및 유사도 `>= 0.82`), SM-2 스케줄 갱신, **제출 직전까지의 과거 이력 리마인드(`history_reminder`)** 반환 |
| `POST /api/gate/unlock` | 문제 풀이 완료 후 `duration_minutes`(기본 15분) 해금 및 다음 연장 에스컬레이션 단계 증가 |
| `POST /api/gate/skip` | `skip_logs` 기록, 15분 해금, 오늘/주간 스킵 횟수 및 직설적 한국어 `roast_message` 반환 |
| `POST /api/game/event` | Windows 게임 실행 확인 결과(`proceeded` / `cancelled`) 기록 및 오늘 통계 반환 |
| `GET /api/tts?text=&lang=` | `edge-tts` MP3 스트리밍(오프라인/실패 시 HTTP `503` JSON으로 클라이언트 내장 TTS 폴백 유도) |
| `GET /api/subjects`, `GET/POST /api/materials` | 과목 목록 및 교재/노트 관리 |
| `POST /api/generate/batch` | `OllamaProvider`(`keep_alive: 0`) 기반 배치 문제 생성 및 DB 적재 |
| `GET /api/wrong-notes?subject=` | 오답 복습장 목록 |
| `GET /api/stats/summary` | 오늘/주간 학습, 방어, 스킵, 게임 실행 확인 통계 및 팩폭 레벨/메시지 |
| `GET /api/sync/pack?limit=150` | Android 경량 오프라인 채점용 `<1 MB` 텍스트 퀴즈 팩 (`answer`/`furigana_prompt`/`explanation` 포함) |
| `POST /api/sync/upload` | Android 로컬 풀이·스킵 이력 일괄 역동기화 |
| `GET/PUT /api/settings` | `home_wifi_ssid`, `blocked_domains`, `blocked_android_packages`, `watched_game_exes`, `unlock_minutes`, `ollama_model`, `interest_tags` 설정 조회/저장 |

---

## 6. 로컬 개발 환경 확인 결과

- `Python 3.13` (`C:\Python313\python.exe`) — 준비됨
- `Ollama` (`gemma4:e4b` 6.6 GB 모델 설치 확인) — 준비됨
- `Flutter` (`C:\Users\BYC-Laptop\flutter_sdk\flutter\bin\flutter.bat`) — 준비됨
- `Node.js` (`C:\Program Files\nodejs\node.exe`) — 준비됨
- `Git` (`C:\Program Files\Git\cmd\git.exe`) — 준비됨

---

## 7. 단계별 개발 로드맵

- **Phase 1 — Python 백엔드 코어**
  - `FastAPI` + `SQLite` 스키마 초기화
  - `LLMProvider` 추상화 및 `Ollama` (`gemma4:e4b`) 배치 퀴즈 생성기
  - 영어/일본어 초기 시드 데이터 적재
  - 퀴즈 출제 / 채점 & 과거 이력 리마인드 / 에스컬레이션 / 무시하기(`skip_logs`) / 통계 / 오답 복습장 API 구현
- **Phase 2 — PC 즉시 체감**
  - 초경량 크롬 확장 (유튜브·라프텔·OTT 퀴즈 게이트 오버레이)
  - Windows 게임(`.exe`) 실행 감지 및 확인 알림 데몬
- **Phase 3 — Flutter 통합 앱 (Windows + Android)**
  - 대시보드, 주간/월간 통계(무시 횟수 포함), 오답 복습장, 교재/노트 등록 UI
- **Phase 4 — Android 네이티브 연동**
  - 집 Wi-Fi SSID 감지 및 지정 앱 실행 감지 시 퀴즈 오버레이 연동
