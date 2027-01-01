# Hard Study App v1.1.0

> 딴짓하기 전에 **독립 출처 3곳 이상 교차 검증된 문제**를 풀어야 잠금이 풀리는 로컬 AI 기반 자기계발 게이트키퍼  
> *Local-first study gatekeeper for Chrome, Windows, and Android — powered by Ollama (`gemma4:e4b`, `keep_alive=0`) and strict 3+ independent source verification.*

- **공식 소개 & 다운로드 페이지 (GitHub Pages):** https://byhadong.github.io/hard-study-app/
- **v1.1.0 릴리스 (설치 파일 모음):** https://github.com/BYHadong/hard-study-app/releases/tag/v1.1.0

---

## 직접 다운로드 (v1.1.0)

| 플랫폼 | 파일 | 링크 |
| :--- | :--- | :--- |
| **Windows 설치 마법사** | `HardStudyApp-Setup-1.1.0-windows-x64.exe` | [다운로드](https://github.com/BYHadong/hard-study-app/releases/download/v1.1.0/HardStudyApp-Setup-1.1.0-windows-x64.exe) |
| **Windows 포터블 번들** | `HardStudyApp-Portable-1.1.0-windows-x64.zip` | [다운로드](https://github.com/BYHadong/hard-study-app/releases/download/v1.1.0/HardStudyApp-Portable-1.1.0-windows-x64.zip) |
| **Android APK** | `HardStudyApp-v1.1.0-android.apk` | [다운로드](https://github.com/BYHadong/hard-study-app/releases/download/v1.1.0/HardStudyApp-v1.1.0-android.apk) |
| **Chrome 확장 프로그램** | `HardStudyGatekeeper-ChromeExt-1.1.0.zip` | [다운로드](https://github.com/BYHadong/hard-study-app/releases/download/v1.1.0/HardStudyGatekeeper-ChromeExt-1.1.0.zip) |

### v1.1.0 주요 업데이트
- **3단 카테고리 계층(`전체 / 언어 / 전공`) & 6대 언어 이론 파트**: `단어·어휘`, `관용어·숙어`, `속담·격언`, `문법·구문`, `조사·전치사`, `실전 회화·취미` 6개 파트를 계층형 필터 바(`CategoryFilterBar`)와 층화 라운드로빈 균형 출제로 지원합니다.
- **독립 과목 `양자컴퓨터 (Quantum)` 승격**: 기존 물리학의 양자컴퓨팅 2문항을 이동하고 Pauli `Z(X|0⟩)`, No-Cloning 정리, Grover, Shor, 힐베르트 공간 `2ⁿ`, Decoherence/QEC 6문항을 추가해 5대 과목 체계를 완성했습니다.
- **총 90개 3중 검증 문제 & 186개 신경망 MP3 내장**: 일본어 32, 영어 30, CS 10, 물리학 10, 양자컴퓨터 8문항과 72개 신규 신경망 MP3를 추가했습니다(`wikidata.org` 0건, 언어 과목 타이핑 0건).
- **앱 & Chrome 확장 실시간 게이트 카테고리 선택기**: 게이트 모달 및 팝업에서 `전체/언어/전공`과 세부 과목·파트를 바꾸면 남은 게이트 슬롯 문제를 즉시 재조회합니다.

### v1.0.10 주요 업데이트
- **일본어·영어 무타이핑 보기/블록 UX & 드래그앤드롭**: 기존 타이핑·받아쓰기 7문항을 모두 한국어 블록/보기 선택형으로 전환하고, Flutter(`Draggable`/`DragTarget`)와 Chrome 확장(HTML5 Drag & Drop) 모두 탭과 끌어다 놓기를 동시에 지원합니다.
- **듣고 한국어 뜻 조합 & 신규 12문제 추가 (총 58문제 · 114개 신경망 MP3)**: 한자·서브컬처·개발 실전 어휘 및 리스닝 12문항을 추가하고 36개 신규 신경망 MP3를 내장해 총 58문제·114개 음성을 오프라인으로 제공합니다(`wikidata.org` 0건, 언어 과목 타이핑 문항 0건).
- **자동 변환·제외 가드 & 인플레이스 마이그레이션**: LLM 생성·조회 시 언어 과목 `short_answer`와 자유 입력 `listening`을 자동 변환 또는 차단하며, 기존 46문제 DB/상태를 학습 기록 보존 상태로 58문제로 업그레이드합니다.

### v1.0.9 주요 업데이트
- **Wikipedia + Wikidata 통합 1곳 취급**: 백엔드, 내장 `EmbeddedLocalServer`, Chrome 확장에서 모든 `*.wikipedia.org` 및 `*.wikidata.org`를 단일 `'wikipedia'` 출처 패밀리로 통합해 검증 기준을 한층 강화했습니다.
- **16개 시드 출처 전면 교체 & `OpenLibrary` 연동**: `seed_references.py`와 `seed_pack.json`의 기존 `Wikidata` 16건을 Linux Kernel Docs, PostgreSQL Docs, MySQL Reference Manual, cppreference, OpenDSA, NASA Glenn, MIT OCW, Princeton Einstein Papers, Physics LibreTexts, arXiv, Wiktionary (JA) 등 독립 공식 출처로 전면 교체했습니다(`wikidata.org` 0건).
- **학습 기록 보존 인플레이스 마이그레이션**: 기존 `local_study_state_v1.json`의 풀이 이력·오답 노트·설정을 유지한 채 출처를 최신화하고, 독립 출처 3곳 미만 문항은 자동으로 출제 대상에서 제외합니다.

### v1.0.8 주요 업데이트
- **화면 절반 크기(~50%) CS 12종·물리 7종 대형 다이어그램 스테이지 전면 개편**: 데스크톱에서 다이어그램 카드가 화면 높이의 약 50%(`~454px` @ 920p / `~533px` @ 1080p)를 차지하도록 반응형 `computeSubjectDiagramCanvasHeight`를 적용하고, 모든 벡터 도형·화살표·레이블을 비례 확대하여 선명도를 대폭 높였습니다.
- **스포일러 0% 유지 & 모바일 레이아웃 개선**: B+Tree(`Range Scan`), 해시, 병합, `400`, 원자성 등 정답 스포일러 없이 시각적 이해를 돕고, `_buildDbTransactionLedger` 모바일 `Wrap` 전환으로 좁은 화면 오버플로우를 제거했습니다.

### v1.0.7 주요 업데이트
- **Win32 STA 메인 스레드 신경망 TTS 연속 재생 수정**: Dart FFI 스레드에서 발생하던 `MCIERR_DRIVER_INTERNAL (266)` 오류를 Win32 메인 플랫폼 스레드 `mciSendStringW` + 고유 별칭(`hs_tts_<seq>`)으로 해결하여 2회·3회 이상 연속 재생 및 중도 정지 후 재재생을 완벽히 지원합니다.
- **Zero-Python 내장 `whisper.cpp` 네이티브 마이크 STT**: Windows `winmm.lib` `waveInOpen` `MicRecorder`(16 kHz, 2초 무음 자동 종료, DC/고역 통과/AGC)와 번들 `whisper-cli.exe`(`b5907`)를 연동하여 Python 서버 없이도 Windows에서 직접 영어/일본어 음성 인식이 동작합니다. 설정 화면에 `마이크(STT) 인식 테스트` 버튼도 추가했습니다.
- **Chrome 확장 프로그램 반복 TTS 재생 수정**: 이전 `Audio` 핸들러 분리/정리 및 클릭별 새 `Audio` 인스턴스 생성으로 반복 재생 실패를 해결했습니다.

### v1.0.6 주요 업데이트
- **Zero-Python 신경망 TTS 전면 개편 (78개 내장 MP3 팩)**: 모든 시드 일본어·영어 문항(26문항 × `0.8x/1.0x/1.2x` = 78개, `1.33 MB`)을 앱에 기본 내장하고, pure-Dart `EdgeNeuralTtsClient`(`Sec-MS-GEC v2`) 및 `EmbeddedLocalServer` `/api/tts`로 Python 서버 없이도 자연스러운 신경망 음성을 재생합니다.
- **Win32 MCI 네이티브 MP3 재생 & 언어 엄격 검증**: Windows `mciSendStringW`로 MP3를 직접 재생하며, 오프라인 OS TTS 폴백 시에도 `ja`/`en` 음성이 없는 언어는 오독을 방지하기 위해 재생을 차단하고 안내합니다.
- **발음 정제 & 설정 테스트 버튼**: 중복 후리가나·혼합 한글을 발음 전에 정제하고, 설정 화면에 일본어(`切り抜き`)·영어 음성 테스트 버튼을 추가했습니다.

### v1.0.5 주요 업데이트
- **PowerToys 스타일 최상위 고정(`Always On Top`) 커스텀 게임 경고창**: 기존 Win32 `MessageBoxW` 팝업을 `Campus Physics Lab` GDI+/DWM 프레임리스 경고창으로 교체하고, 250ms 최상위 재고정·`Alt+F4` 차단(빨간 테두리 펄스)·드래그 헤더·오늘 통계 KPI를 지원합니다.
- **경고창 미리보기 테스트 & 퀴즈 탭 자동 이동**: 설정 화면의 `경고창 미리보기 테스트` 버튼으로 언제든 동작을 확인할 수 있으며, `'방어 성공'` 선택 시 `홈 · 미션` 탭으로 자동 이동해 3문제 세트를 시작합니다.

### v1.0.4 주요 업데이트
- **Windows 시작 프로그램 강제 자동 실행 (`--background`)**: 설치 마법사 및 앱 실행 시 `HKCU\Software\Microsoft\Windows\CurrentVersion\Run\HardStudyApp`에 자동 등록되며, 설정 화면에서 해제할 수 없도록 잠금 처리되었습니다.
- **작업 표시줄 시스템 트레이 상시 감시 & 단일 인스턴스 복원**: 창 닫기(`✕`) 버튼이 앱을 종료하지 않고 트레이로 숨겨 백그라운드 게임·웹 게이트 감시를 유지하며, 우클릭 메뉴·재실행 시 대시보드 복원을 지원합니다.

### v1.0.3 주요 업데이트
- **상단 정렬 & 인터랙티브 4단계 검증 파이프라인**: `교재 · AI` 화면의 4단계(`교재 청크 → Ollama 후보 → 독립 출처 3곳+ 검증 → 미달 자동 폐기`)를 클릭 가능한 인스펙터 탭으로 개선하고 상단 정렬했습니다.
- **고속 `think=false` Ollama 생성 & 배치 후 VRAM 즉시 해제**: `gemma4`/`qwen3` 생성 속도를 대폭 개선하고 배치 완료 즉시 `keep_alive: 0`으로 VRAM을 반환하며, 출처 관련성 필터링 및 메타 문제 차단을 강화했습니다.
- **안정성 수정**: `Border`/`borderRadius` 렌더링 경고 제거, 내장 서버 `/api/gate/check` Chrome 호환 스키마 및 7일/24시간 통계 집계 정상화, `exe`/`exe_name` 호환성을 확보했습니다.

### v1.0.2 주요 업데이트
- **64비트 GPU/VRAM 자동 감지 & 8단계 Ollama 모델 추천기**: `nvidia-smi` 및 Windows 64비트 레지스트리로 실제 VRAM을 정확히 감지해 `권장` · `우수` · `경량` 로컬 Ollama 모델을 추천하고 원클릭 다운로드·전환을 지원합니다.
- **독립 실행 내장 AI 생성 & `<think>` 필터링**: Python 서버 없이도 내장 `EmbeddedLocalServer`가 Ollama `/api/chat`(`keep_alive=0`)과 3중 출처 검증으로 문제를 생성하며, `qwen3`/`gemma4` 사고(`thinking`) 블록을 자동 제거합니다.

### v1.0.1 주요 업데이트
- **올인원 독립 실행 엔진**: 별도 Python 서버 없이도 Windows 데스크톱 앱이 내장 HTTP 서버(`EmbeddedLocalServer`)와 게임 실행 감지 워처(`EmbeddedGameWatcher`)를 자동 구동합니다.
- **오프라인 46문제 시드 팩 기본 탑재**: 첫 실행 시 인터넷/백엔드 없이도 검증된 46문제를 바로 풀 수 있습니다.
- **게임 `.exe` 파일 탐색기 · 자동 스캔 & 프리셋**: FC 온라인(`fczf.exe`), LoL/TFT, 로스트아크, Steam, 리썰 컴퍼니 등 한국어 프리셋과 `kone.gg`/OTT 차단 도메인 프리셋을 제공합니다.
- **정직한 Ollama 설치·모델 다운로드 가이드**: 로컬 AI(Ollama) 미설치/미실행/모델 미다운로드 상태를 정확히 안내하고 원클릭 설치·다운로드를 지원합니다.
- **전용 브랜드 아이콘 적용**: Windows/Android/Chrome 확장/설치 마법사/GitHub Pages 전반에 통일된 `Campus Physics Lab` 아이콘을 적용했습니다.
- **기존 설치 자동 감지 & 인플레이스 업데이트**: Windows 설치 마법사가 레지스트리·바로가기·실행 프로세스·고정 드라이브를 탐색해 기존 앱을 자동 감지하고, 학습 기록·오답 노트·설정을 유지한 채 최신 버전으로 덮어쓰는 업데이트 확인 창을 띄웁니다.

---

## 핵심 기능

1. **독립 출처 3곳 이상 교차 검증 (할루시네이션 차단)**
   - 모든 `*.wikipedia.org` 언어판(`en`, `ko`, `ja` 등)은 통합 **1개 출처 패밀리**로만 취급합니다.
   - `IETF RFC`, `MDN Web Docs`, `Wikidata`, `OpenAlex`, `OpenStax`, `arXiv`, `CrossRef`, `NIST`, `Qiskit`, `Jisho`, `Tatoeba`, `Wiktionary`, `Datamuse`, `Free Dictionary` 등 **서로 다른 3개 이상 독립 출처**가 확보되지 않으면 출제 및 생성에서 자동 차단됩니다.
2. **비용 0원 로컬 Ollama (`keep_alive=0`)**
   - 외부 유료 API 없이 로컬 Ollama(`gemma4:e4b`)로 문제를 생성하며, 모든 요청에 `keep_alive=0`을 적용해 생성 직후 VRAM을 즉시 반환합니다.
3. **4대 과목 특화 UI (Campus Physics Lab 테마)**
   - **컴퓨터공학(CS)**: 구문 강조 코드 블록 + 아키텍처 SVG 다이어그램
   - **물리학·양자컴퓨팅**: 양자 회로 SVG + Dirac 수식 + 블로흐 구면 미니 다이어그램 + 자기 채점 유도 과정
   - **영어(English)**: 4스킬 듣기·스피킹·문맥 대화 + 파형 플레이어 + 단어별 IPA 발음 비교 + 1시간 무음 모드
   - **일본어(Japanese)**: 한자 위 후리가나(`<ruby>`) 문장 조립 + 한자 해부 인스펙터
4. **에스컬레이션 & 팩폭 통계**
   - 연속 연장 시 요구 문제 수가 `1 → 2 → 3`으로 증가(2시간 이상 미사용 시 초기화)하며, 스킵 사유와 게임 실행 확인 로그를 주간 스택 바·시간대별 히트맵으로 집계합니다.
5. **집 Wi-Fi 모바일 게이트**
   - Android 앱은 집 Wi-Fi SSID 연결 시 PC 로컬 백엔드와 `< 1 MB` 초경량 텍스트 퀴즈 팩을 동기화합니다.

---

## 저장소 구조

```text
hard-study-app/
├── backend/              # FastAPI + SQLite(study.db) + Ollama + 3중 출처 검증기
├── app/                  # Flutter 멀티플랫폼 앱 (Windows Desktop & Android)
├── chrome-extension/     # Manifest V3 도메인 게이트키퍼 & 오버레이 퀴즈
├── windows-watcher/      # Windows 게임 실행 감지 & 확인 알림 워처
├── installer/            # Windows Forms 설치 마법사 (SetupProgram.cs + build_installer.ps1)
├── site/                 # GitHub Pages 정적 랜딩 웹사이트 (Campus Physics Lab 테마)
├── docs/                 # 기획서(PLAN.md) 및 UI 테마 샘플
└── .github/workflows/    # GitHub Pages 자동 배포 워크플로우
```

---

## 빠른 시작

### 1. 백엔드 실행 (PC)
```powershell
# Ollama 모델 준비
ollama pull gemma4:e4b

# FastAPI 서버 실행 (http://0.0.0.0:8765)
.\backend\run_server.ps1
```

### 2. 테스트 실행
```powershell
.\backend\.venv\Scripts\pytest.exe backend\tests
```

### 3. Windows 설치 프로그램 빌드
```powershell
.\installer\build_installer.ps1
```

---

## 스크린샷 미리보기

| 컴퓨터공학 (CS) | 물리학·양자컴퓨팅 |
| :---: | :---: |
| ![CS](./site/assets/screenshots/sample_1_cs.png) | ![Physics Quantum](./site/assets/screenshots/sample_2_physics_quantum.png) |

| 영어 (English) | 일본어 (Japanese) |
| :---: | :---: |
| ![English](./site/assets/screenshots/sample_3_english.png) | ![Japanese](./site/assets/screenshots/sample_4_japanese.png) |

전체 8종 스크린샷과 인터랙티브 갤러리는 [GitHub Pages](https://byhadong.github.io/hard-study-app/)에서 확인할 수 있습니다.
