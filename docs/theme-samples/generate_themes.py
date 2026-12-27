import os
import shutil
from pathlib import Path
from playwright.sync_api import sync_playwright

OUT_DIR = Path(r"d:\project\hard_study_working\docs\theme-samples")
COORD_BRAIN = Path(r"C:\Users\BYC-Laptop\.gemini\antigravity\brain\bfb87847-a5c5-4292-8284-fb57765b493b")
SELF_BRAIN = Path(r"C:\Users\BYC-Laptop\.gemini\antigravity\brain\91a1269c-7a66-485c-9ed4-ff9a98052129")

OUT_DIR.mkdir(parents=True, exist_ok=True)
COORD_BRAIN.mkdir(parents=True, exist_ok=True)
SELF_BRAIN.mkdir(parents=True, exist_ok=True)


def common_body(theme_id: str, brand_html: str, top_tag: str, nav_items: list[tuple[str, str, bool]], mobile_badge: str, footer_meta: str) -> str:
    # Simple crisp inline SVG icons (monoline 1.75px)
    icons = {
        "home": '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 10.5L12 3l9 7.5"/><path d="M5 10v10h14V10"/></svg>',
        "book": '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 19.5A2.5 2.5 0 0 1 6.5 17H20"/><path d="M6.5 2H20v20H6.5A2.5 2.5 0 0 1 4 19.5v-15A2.5 2.5 0 0 1 6.5 2z"/></svg>',
        "review": '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 12a9 9 0 1 1-2.64-6.36"/><polyline points="21 3 21 9 15 9"/></svg>',
        "stats": '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="6" y1="20" x2="6" y2="14"/><line x1="12" y1="20" x2="12" y2="6"/><line x1="18" y1="20" x2="18" y2="10"/></svg>',
        "settings": '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="3"/><path d="M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 1 1-2.83 2.83l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 1 1-4 0v-.09a1.65 1.65 0 0 0-1-1.51 1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 1 1-2.83-2.83l.06-.06a1.65 1.65 0 0 0 .33-1.82 1.65 1.65 0 0 0-1.51-1H3a2 2 0 1 1 0-4h.09a1.65 1.65 0 0 0 1.51-1 1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 1 1 2.83-2.83l.06.06a1.65 1.65 0 0 0 1.82.33H9a1.65 1.65 0 0 0 1-1.51V3a2 2 0 1 1 4 0v.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 1 1 2.83 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82V9c.26.6.85 1 1.51 1H21a2 2 0 1 1 0 4h-.09a1.65 1.65 0 0 0-1.51 1z"/></svg>',
    }
    nav_html = "\n".join(
        f'<a class="nav-item{" active" if active else ""}" href="#">{icons[key]}<span>{label}</span></a>'
        for key, label, active in nav_items
    )

    return f"""
<div class="app-shell theme-{theme_id}">
  <!-- LEFT NAVIGATION RAIL -->
  <aside class="nav-rail">
    <div class="brand-wrap">
      {brand_html}
    </div>
    <nav class="nav-list" aria-label="주 메뉴">
      {nav_html}
    </nav>
    <div class="rail-footer">
      <div class="device-sync">
        <span class="sync-dot"></span>
        <span>PC · 모바일 로컬 동기화됨</span>
      </div>
      <div class="rail-note">{footer_meta}</div>
    </div>
  </aside>

  <!-- MAIN WIDE QUIZ WORKBENCH -->
  <main class="workbench">
    <header class="wb-header">
      <div class="wb-title-row">
        <h1>일본어 문장 조립</h1>
        <span class="wb-progress-text">오늘 미션 4 / 12</span>
      </div>
      <div class="wb-progress-track">
        <div class="wb-progress-fill" style="width: 34%;"></div>
      </div>
    </header>

    <section class="prompt-zone">
      <div class="prompt-label">다음 한국어 문장을 자연스러운 일본어 구어체로 조립하세요</div>
      <h2 class="prompt-ko">“방금 올라온 키리누키 정말 웃겼어”</h2>
    </section>

    <!-- ANSWER ASSEMBLY TRAY -->
    <section class="assembly-zone">
      <div class="zone-header">
        <span class="zone-title">조립 영역</span>
        <span class="zone-hint-count">2 / 5 블록 배치됨</span>
      </div>
      <div class="answer-tray">
        <button class="word-block placed" lang="ja">さっき</button>
        <button class="word-block placed" lang="ja"><ruby>上<rt>あ</rt></ruby>がった</button>
        <div class="slot-empty"></div>
        <div class="slot-empty"></div>
        <div class="slot-empty"></div>
      </div>
    </section>

    <!-- WORD BANK -->
    <section class="bank-zone">
      <div class="zone-header">
        <span class="zone-title">단어 블록</span>
        <span class="zone-hint-count">클릭하거나 숫자키 1–5로 배치</span>
      </div>
      <div class="word-bank">
        <button class="word-block" lang="ja"><ruby>切<rt>き</rt></ruby>り<ruby>抜<rt>ぬ</rt></ruby>き</button>
        <button class="word-block" lang="ja">めっちゃ</button>
        <button class="word-block" lang="ja"><ruby>笑<rt>わら</rt></ruby>った</button>
        <button class="word-block distractor" lang="ja"><ruby>静<rt>しず</rt></ruby>かな</button>
        <button class="word-block" lang="ja"><ruby>配信<rt>はいしん</rt></ruby></button>
      </div>
    </section>

    <!-- EXPANDED NON-SPOILER HINT BOX -->
    <section class="hint-box" aria-label="힌트">
      <div class="hint-head">
        <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 18h6"/><path d="M10 22h4"/><path d="M12 2a7 7 0 0 0-4 12.7V17h8v-2.3A7 7 0 0 0 12 2z"/></svg>
        <span class="hint-title">힌트</span>
      </div>
      <p class="hint-body">첫 블록은 ‘방금’을 뜻하는 부사 「さっき」로 시작하고, 뒤에는 구어체 강조 「めっちゃ」+ 과거형 동사를 배치해 보세요.</p>
    </section>

    <!-- ACTION BAR -->
    <div class="action-row">
      <div class="action-left">
        <button class="btn-secondary">블록 초기화</button>
        <button class="btn-secondary">건너뛰기</button>
      </div>
      <button class="btn-primary">정답 확인하기</button>
    </div>

    <!-- BOTTOM ROW: THEME LABEL + NEAT MOBILE INSET PREVIEW -->
    <div class="wb-bottom-strip">
      <div class="theme-caption">
        <span class="theme-code">{top_tag}</span>
        <span class="theme-sub">1520×920 PC 워크스페이스 · 우측은 모바일 축소 레이아웃 미리보기</span>
      </div>
      <div class="mobile-inset">
        <div class="mobile-head">
          <span class="mobile-label">{mobile_badge}</span>
          <span class="mobile-step">4/12</span>
        </div>
        <div class="mobile-prompt">방금 올라온 키리누키 정말 웃겼어</div>
        <div class="mobile-blocks">
          <span class="m-blk m-active" lang="ja">さっき</span>
          <span class="m-blk" lang="ja"><ruby>上<rt>あ</rt></ruby>がった</span>
          <span class="m-blk" lang="ja"><ruby>切<rt>き</rt></ruby>り<ruby>抜<rt>ぬ</rt></ruby>き</span>
          <span class="m-blk" lang="ja">めっちゃ</span>
          <span class="m-blk" lang="ja"><ruby>笑<rt>わら</rt></ruby>った</span>
        </div>
        <div class="mobile-cta">정답 확인</div>
      </div>
    </div>
  </main>

  <!-- RIGHT FULL-HEIGHT DESKTOP CONTEXT PANEL -->
  <aside class="context-panel">
    <section class="ctx-section">
      <h3 class="ctx-heading">오늘 학습 현황</h3>
      <div class="stats-grid">
        <div class="stat-cell">
          <span class="stat-num">14일</span>
          <span class="stat-lbl">연속 학습</span>
        </div>
        <div class="stat-cell">
          <span class="stat-num">28문제</span>
          <span class="stat-lbl">오늘 완료</span>
        </div>
        <div class="stat-cell">
          <span class="stat-num">86%</span>
          <span class="stat-lbl">정답률</span>
        </div>
        <div class="stat-cell">
          <span class="stat-num">42분</span>
          <span class="stat-lbl">집중 시간</span>
        </div>
      </div>
    </section>

    <section class="ctx-section">
      <h3 class="ctx-heading">전공 · 외국어 마스터리</h3>
      <div class="mastery-list">
        <div class="mastery-item">
          <div class="m-row"><span>컴퓨터공학</span><span class="m-pct">78%</span></div>
          <div class="m-bar"><div class="m-fill" style="width:78%;"></div></div>
        </div>
        <div class="mastery-item">
          <div class="m-row"><span>물리학</span><span class="m-pct">64%</span></div>
          <div class="m-bar"><div class="m-fill" style="width:64%;"></div></div>
        </div>
        <div class="mastery-item">
          <div class="m-row"><span>일본어</span><span class="m-pct">82%</span></div>
          <div class="m-bar"><div class="m-fill accent-fill" style="width:82%;"></div></div>
        </div>
        <div class="mastery-item">
          <div class="m-row"><span>영어</span><span class="m-pct">71%</span></div>
          <div class="m-bar"><div class="m-fill" style="width:71%;"></div></div>
        </div>
      </div>
    </section>

    <section class="ctx-section">
      <h3 class="ctx-heading">다음 오답 복습 대기열</h3>
      <div class="queue-list">
        <div class="queue-item">
          <div class="q-title">운영체제 데드락 4조건</div>
          <div class="q-meta">컴퓨터공학 · 12분 전 오답</div>
        </div>
        <div class="queue-item">
          <div class="q-title">맥스웰 패러데이 법칙 부호</div>
          <div class="q-meta">물리학 · 어제 복습 지연</div>
        </div>
        <div class="queue-item">
          <div class="q-title" lang="ja"><ruby>配信<rt>はいしん</rt></ruby>の<ruby>切<rt>き</rt></ruby>り<ruby>抜<rt>ぬ</rt></ruby>き 구어 표현</div>
          <div class="q-meta">일본어 · 오늘 재도전 예정</div>
        </div>
      </div>
    </section>

    <section class="ctx-section mute-section">
      <div class="mute-row">
        <div>
          <div class="mute-title">1시간 무음 모드</div>
          <div class="mute-desc">PC 알림 · 퀴즈 잠금 일시 정지</div>
        </div>
        <div class="toggle-switch" role="switch" aria-checked="false">
          <span class="toggle-knob"></span>
        </div>
      </div>
    </section>
  </aside>
</div>
"""


BASE_CSS = """
* { box-sizing: border-box; margin: 0; padding: 0; }
html, body {
  width: 1520px;
  height: 920px;
  overflow: hidden;
  font-family: 'Malgun Gothic', 'Yu Gothic UI', 'Meiryo', 'Segoe UI', sans-serif;
  -webkit-font-smoothing: antialiased;
  font-variant-numeric: tabular-nums;
}
[lang="ja"] {
  font-family: 'Yu Gothic UI', 'Meiryo', 'Malgun Gothic', sans-serif;
}
ruby {
  ruby-position: over;
  ruby-align: center;
}
rt {
  font-size: 0.56em;
  font-weight: 600;
  line-height: 1.05;
  letter-spacing: 0.01em;
}
button { font-family: inherit; cursor: pointer; background: none; border: none; color: inherit; }
a { text-decoration: none; color: inherit; }

.app-shell {
  width: 1520px;
  height: 920px;
  display: grid;
  grid-template-columns: 236px 1fr 344px;
}

.nav-rail {
  display: flex;
  flex-direction: column;
  padding: 26px 20px 22px;
}
.brand-wrap { margin-bottom: 30px; }
.nav-list { display: flex; flex-direction: column; gap: 6px; }
.nav-item {
  display: flex;
  align-items: center;
  gap: 11px;
  padding: 11px 13px;
  font-size: 14px;
  font-weight: 600;
}
.rail-footer {
  margin-top: auto;
  padding-top: 16px;
  display: flex;
  flex-direction: column;
  gap: 6px;
}
.device-sync {
  display: flex;
  align-items: center;
  gap: 8px;
  font-size: 12.5px;
  font-weight: 600;
}
.sync-dot { width: 7px; height: 7px; border-radius: 50%; display: inline-block; }
.rail-note { font-size: 12px; }

.workbench {
  padding: 28px 40px 24px;
  display: flex;
  flex-direction: column;
  min-width: 0;
  position: relative;
}
.wb-header { margin-bottom: 24px; }
.wb-title-row {
  display: flex;
  align-items: baseline;
  justify-content: space-between;
  margin-bottom: 10px;
}
.wb-title-row h1 {
  font-size: 18px;
  font-weight: 700;
  letter-spacing: -0.02em;
}
.wb-progress-text { font-size: 13.5px; font-weight: 600; }
.wb-progress-track { width: 100%; height: 5px; overflow: hidden; }
.wb-progress-fill { height: 100%; }

.prompt-zone { margin-bottom: 24px; }
.prompt-label { font-size: 13.5px; margin-bottom: 10px; font-weight: 500; }
.prompt-ko {
  font-size: 33px;
  font-weight: 800;
  letter-spacing: -0.03em;
  line-height: 1.25;
}

.assembly-zone { margin-bottom: 22px; }
.bank-zone { margin-bottom: 20px; }
.zone-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 10px;
}
.zone-title { font-size: 13.5px; font-weight: 700; }
.zone-hint-count { font-size: 12.5px; }

.answer-tray {
  min-height: 82px;
  padding: 14px 16px;
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 12px;
}
.slot-empty {
  width: 98px;
  height: 52px;
}

.word-bank {
  display: flex;
  flex-wrap: wrap;
  gap: 12px;
}
.word-block {
  font-size: 20px;
  font-weight: 700;
  padding: 14px 20px 10px;
  line-height: 1.45;
  display: inline-flex;
  align-items: flex-end;
  justify-content: center;
  min-height: 58px;
}

.hint-box {
  padding: 16px 20px;
  margin-bottom: 22px;
}
.hint-head {
  display: flex;
  align-items: center;
  gap: 7px;
  margin-bottom: 6px;
  font-size: 14px;
  font-weight: 700;
}
.hint-body {
  font-size: 14.5px;
  line-height: 1.55;
  font-weight: 500;
}

.action-row {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 22px;
}
.action-left { display: flex; gap: 10px; }
.btn-secondary {
  padding: 11px 18px;
  font-size: 14px;
  font-weight: 600;
}
.btn-primary {
  padding: 12px 30px;
  font-size: 15px;
  font-weight: 700;
}

.wb-bottom-strip {
  margin-top: auto;
  display: flex;
  align-items: flex-end;
  justify-content: space-between;
  gap: 20px;
  padding-top: 14px;
}
.theme-caption {
  display: flex;
  flex-direction: column;
  gap: 4px;
  padding-bottom: 6px;
}
.theme-code { font-size: 15px; font-weight: 800; letter-spacing: -0.01em; }
.theme-sub { font-size: 12.5px; }

/* MOBILE INSET PREVIEW */
.mobile-inset {
  width: 392px;
  padding: 12px 14px 13px;
  flex-shrink: 0;
}
.mobile-head {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 6px;
  font-size: 12px;
  font-weight: 700;
}
.mobile-prompt {
  font-size: 13px;
  font-weight: 700;
  margin-bottom: 9px;
}
.mobile-blocks {
  display: flex;
  flex-wrap: wrap;
  gap: 6px;
  margin-bottom: 9px;
}
.m-blk {
  font-size: 13px;
  font-weight: 700;
  padding: 7px 9px 4px;
  line-height: 1.35;
}
.mobile-cta {
  width: 100%;
  text-align: center;
  padding: 8px 0;
  font-size: 13px;
  font-weight: 700;
}

/* RIGHT CONTEXT PANEL */
.context-panel {
  padding: 26px 24px 22px;
  display: flex;
  flex-direction: column;
  gap: 22px;
}
.ctx-heading {
  font-size: 14px;
  font-weight: 700;
  margin-bottom: 12px;
  letter-spacing: -0.01em;
}
.stats-grid {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 10px;
}
.stat-cell {
  padding: 12px 13px;
  display: flex;
  flex-direction: column;
  gap: 3px;
}
.stat-num { font-size: 20px; font-weight: 800; letter-spacing: -0.02em; }
.stat-lbl { font-size: 12px; font-weight: 500; }

.mastery-list { display: flex; flex-direction: column; gap: 12px; }
.m-row { display: flex; justify-content: space-between; font-size: 13.5px; font-weight: 600; margin-bottom: 5px; }
.m-bar { width: 100%; height: 6px; overflow: hidden; }
.m-fill { height: 100%; }

.queue-list { display: flex; flex-direction: column; gap: 10px; }
.queue-item { padding: 11px 13px; }
.q-title { font-size: 13.5px; font-weight: 700; margin-bottom: 3px; line-height: 1.4; }
.q-meta { font-size: 12px; }

.mute-section { margin-top: auto; padding-top: 16px; }
.mute-row { display: flex; justify-content: space-between; align-items: center; gap: 12px; }
.mute-title { font-size: 14px; font-weight: 700; margin-bottom: 2px; }
.mute-desc { font-size: 12px; }
.toggle-switch {
  width: 46px;
  height: 26px;
  border-radius: 13px;
  padding: 3px;
  display: flex;
  align-items: center;
  flex-shrink: 0;
}
.toggle-knob {
  width: 20px;
  height: 20px;
  border-radius: 50%;
  display: block;
}
"""

THEMES = [
    {
        "id": "sumi",
        "file": "theme_1_sumi.html",
        "png": "theme_1_sumi.png",
        "top_tag": "01 · Washi & Sumi Ink (종이와 먹색 에디토리얼 라이트)",
        "mobile_badge": "모바일 엄지 뷰",
        "footer_meta": "원고지 격자 · 한코 인주 강조",
        "brand_html": """
          <div class="sumi-brand">
            <span class="hanko">学</span>
            <div>
              <div class="brand-name">Hard Study</div>
              <div class="brand-sub">Working</div>
            </div>
          </div>
        """,
        "css": """
          body { background: #F6F4EF; color: #18181B; }
          .nav-rail { background: #F6F4EF; border-right: 1px solid #E2DFD7; }
          .sumi-brand { display: flex; align-items: center; gap: 11px; }
          .hanko {
            width: 34px; height: 34px; border: 2px solid #D93829; color: #D93829;
            display: inline-flex; align-items: center; justify-content: center;
            font-size: 18px; font-weight: 900; font-family: 'Yu Mincho', 'Batang', serif;
          }
          .brand-name { font-size: 17px; font-weight: 800; letter-spacing: -0.02em; line-height: 1.1; }
          .brand-sub { font-size: 12px; color: #52525B; font-weight: 600; }
          .nav-item { color: #52525B; border-left: 2px solid transparent; }
          .nav-item.active { color: #18181B; background: #EFECE5; border-left-color: #D93829; font-weight: 800; }
          .rail-footer { border-top: 1px solid #E2DFD7; }
          .sync-dot { background: #18181B; }
          .rail-note { color: #6B6A63; }

          .workbench { background: #FFFFFF; }
          .wb-progress-text { color: #52525B; }
          .wb-progress-track { background: #EAE6DC; }
          .wb-progress-fill { background: #D93829; }
          .prompt-label { color: #52525B; }
          .prompt-ko { color: #18181B; }
          .zone-title { color: #18181B; }
          .zone-hint-count { color: #6B6A63; }

          .answer-tray {
            background: #FAF9F6;
            border: 1px solid #E2DFD7;
            border-bottom: 2px solid #18181B;
          }
          .slot-empty { border-bottom: 1px dashed #C7C2B6; }
          .word-block {
            background: #FFFFFF;
            border: 1px solid #C9C4B8;
            color: #18181B;
          }
          .word-block.placed {
            background: #F6F4EF;
            border: 1px solid #18181B;
          }
          .word-block rt { color: #D93829; }
          .word-block.distractor { border-style: dashed; color: #3F3F46; }

          .hint-box {
            background: #FBF6F4;
            border: 1px solid #E7D6D3;
            border-left: 3px solid #D93829;
          }
          .hint-head { color: #B92B1E; }
          .hint-body { color: #27272A; }

          .btn-secondary {
            background: #FFFFFF;
            border: 1px solid #D2CEC4;
            color: #18181B;
          }
          .btn-primary {
            background: #D93829;
            border: 1px solid #D93829;
            color: #FFFFFF;
          }
          .wb-bottom-strip { border-top: 1px solid #E2DFD7; }
          .theme-code { color: #18181B; }
          .theme-sub { color: #6B6A63; }

          .mobile-inset {
            background: #F6F4EF;
            border: 1px solid #18181B;
          }
          .mobile-head { color: #52525B; border-bottom: 1px solid #E2DFD7; padding-bottom: 5px; }
          .mobile-prompt { color: #18181B; }
          .m-blk { background: #FFFFFF; border: 1px solid #C9C4B8; color: #18181B; }
          .m-blk rt { color: #D93829; }
          .m-blk.m-active { border-color: #18181B; background: #EFECE5; }
          .mobile-cta { background: #D93829; color: #FFFFFF; }

          .context-panel { background: #F6F4EF; border-left: 1px solid #E2DFD7; }
          .ctx-heading { color: #18181B; border-bottom: 1px solid #E2DFD7; padding-bottom: 7px; }
          .stat-cell { background: #FFFFFF; border: 1px solid #E2DFD7; }
          .stat-num { color: #18181B; }
          .stat-lbl { color: #52525B; }
          .m-row { color: #18181B; }
          .m-pct { color: #52525B; }
          .m-bar { background: #E2DFD7; }
          .m-fill { background: #18181B; }
          .m-fill.accent-fill { background: #D93829; }
          .queue-item { background: #FFFFFF; border: 1px solid #E2DFD7; }
          .q-title { color: #18181B; }
          .q-meta { color: #6B6A63; }
          .mute-section { border-top: 1px solid #E2DFD7; }
          .mute-title { color: #18181B; }
          .mute-desc { color: #6B6A63; }
          .toggle-switch { background: #DDD8CC; border: 1px solid #C7C2B6; }
          .toggle-knob { background: #FFFFFF; border: 1px solid #18181B; }
        """,
    },
    {
        "id": "studio",
        "file": "theme_2_studio.html",
        "png": "theme_2_studio.png",
        "top_tag": "02 · Shibuya Broadcast Studio (카본 방송 콘솔 다크)",
        "mobile_badge": "모바일 키캡 뷰",
        "footer_meta": "CH-01 · 방송 콘솔 무드",
        "brand_html": """
          <div class="studio-brand">
            <span class="rec-bar"></span>
            <div>
              <div class="brand-name">Hard Study</div>
              <div class="brand-sub">Broadcast Desk</div>
            </div>
          </div>
        """,
        "css": """
          body { background: #111315; color: #F3F5F7; }
          .nav-rail { background: #14171A; border-right: 1px solid #262A30; }
          .studio-brand { display: flex; align-items: center; gap: 11px; }
          .rec-bar { width: 6px; height: 32px; background: #00B8F0; border-radius: 2px; }
          .brand-name { font-size: 17px; font-weight: 800; letter-spacing: -0.02em; color: #F3F5F7; line-height: 1.1; }
          .brand-sub { font-size: 12px; color: #8B95A1; font-weight: 600; }
          .nav-item { color: #9BA3AE; border-radius: 6px; border-left: 3px solid transparent; }
          .nav-item.active { color: #FFFFFF; background: #1D2228; border-left-color: #00B8F0; }
          .rail-footer { border-top: 1px solid #262A30; }
          .sync-dot { background: #00B8F0; }
          .device-sync { color: #CBD2D9; }
          .rail-note { color: #7B8490; }

          .workbench { background: #111315; }
          .wb-title-row h1 { color: #F3F5F7; }
          .wb-progress-text { color: #00B8F0; }
          .wb-progress-track { background: #20242A; border-radius: 3px; }
          .wb-progress-fill { background: #00B8F0; border-radius: 3px; }
          .prompt-label { color: #9BA3AE; }
          .prompt-ko { color: #FFFFFF; }
          .zone-title { color: #E4E8EC; }
          .zone-hint-count { color: #7B8490; }

          .answer-tray {
            background: #181B1F;
            border: 1px solid #262A30;
            border-radius: 8px;
          }
          .slot-empty {
            background: #131619;
            border: 1px dashed #343A42;
            border-radius: 6px;
          }
          .word-block {
            background: #20242A;
            border: 1px solid #323842;
            border-bottom: 4px solid #0B0D0F;
            border-radius: 7px;
            color: #F3F5F7;
            box-shadow: inset 0 1px 0 rgba(255,255,255,0.08);
          }
          .word-block.placed {
            background: #162B34;
            border-color: #00B8F0;
            border-bottom-color: #00779C;
            color: #FFFFFF;
          }
          .word-block rt { color: #00B8F0; }
          .word-block.distractor { color: #CBD2D9; }

          .hint-box {
            background: #1B1914;
            border: 1px solid #4A3918;
            border-left: 3px solid #F59E0B;
            border-radius: 7px;
          }
          .hint-head { color: #F59E0B; }
          .hint-body { color: #E6E2D8; }

          .btn-secondary {
            background: #181B1F;
            border: 1px solid #2F353D;
            border-bottom: 3px solid #0B0D0F;
            border-radius: 7px;
            color: #D7DCE2;
          }
          .btn-primary {
            background: #00B8F0;
            border: 1px solid #33CCFA;
            border-bottom: 3px solid #007AA3;
            border-radius: 7px;
            color: #0A0D10;
          }
          .wb-bottom-strip { border-top: 1px solid #262A30; }
          .theme-code { color: #F3F5F7; }
          .theme-sub { color: #7B8490; }

          .mobile-inset {
            background: #181B1F;
            border: 1px solid #2E343D;
            border-radius: 9px;
          }
          .mobile-head { color: #00B8F0; }
          .mobile-prompt { color: #F3F5F7; }
          .m-blk {
            background: #22272E;
            border: 1px solid #343A42;
            border-bottom: 3px solid #0B0D0F;
            border-radius: 5px;
            color: #F3F5F7;
          }
          .m-blk rt { color: #00B8F0; }
          .m-blk.m-active { border-color: #00B8F0; background: #162B34; }
          .mobile-cta {
            background: #00B8F0;
            color: #0A0D10;
            border-radius: 5px;
          }

          .context-panel { background: #181B1F; border-left: 1px solid #262A30; }
          .ctx-heading { color: #F3F5F7; }
          .stat-cell { background: #111315; border: 1px solid #262A30; border-radius: 7px; }
          .stat-num { color: #FFFFFF; }
          .stat-lbl { color: #8B95A1; }
          .m-row { color: #E4E8EC; }
          .m-pct { color: #9BA3AE; }
          .m-bar { background: #262A30; border-radius: 3px; }
          .m-fill { background: #4E5866; border-radius: 3px; }
          .m-fill.accent-fill { background: #00B8F0; }
          .queue-item { background: #111315; border: 1px solid #262A30; border-radius: 7px; }
          .q-title { color: #F3F5F7; }
          .q-meta { color: #8B95A1; }
          .mute-section { border-top: 1px solid #262A30; }
          .mute-title { color: #F3F5F7; }
          .mute-desc { color: #8B95A1; }
          .toggle-switch { background: #262A30; border: 1px solid #3A414B; }
          .toggle-knob { background: #F3F5F7; }
        """,
    },
    {
        "id": "nordic",
        "file": "theme_3_nordic.html",
        "png": "theme_3_nordic.png",
        "top_tag": "03 · Campus Physics Lab (쿨 스톤 & 코발트 데이라이트)",
        "mobile_badge": "모바일 벤토 뷰",
        "footer_meta": "Academic Lab · Bento Grid",
        "brand_html": """
          <div class="nordic-brand">
            <span class="lab-mark">H</span>
            <div>
              <div class="brand-name">Hard Study</div>
              <div class="brand-sub">Physics Lab UI</div>
            </div>
          </div>
        """,
        "css": """
          body { background: #EEF2F6; color: #0F172A; }
          .nav-rail { background: #EEF2F6; padding-right: 14px; }
          .nordic-brand { display: flex; align-items: center; gap: 11px; }
          .lab-mark {
            width: 34px; height: 34px; border-radius: 9px; background: #1D4ED8; color: #FFFFFF;
            display: inline-flex; align-items: center; justify-content: center;
            font-size: 18px; font-weight: 800;
          }
          .brand-name { font-size: 17px; font-weight: 800; letter-spacing: -0.02em; color: #0F172A; line-height: 1.1; }
          .brand-sub { font-size: 12px; color: #475569; font-weight: 600; }
          .nav-item { color: #475569; border-radius: 10px; }
          .nav-item.active { background: #FFFFFF; color: #1D4ED8; box-shadow: 0 1px 2px rgba(15,23,42,0.06); }
          .rail-footer { border-top: 1px solid #D5DEE8; }
          .sync-dot { background: #059669; }
          .device-sync { color: #334155; }
          .rail-note { color: #64748B; }

          .workbench {
            background: #FFFFFF;
            margin: 14px 10px;
            border-radius: 14px;
            border: 1px solid #DCE3EC;
            padding: 26px 34px 20px;
            background-image: radial-gradient(#DCE3EC 1px, transparent 1px);
            background-size: 22px 22px;
          }
          .wb-header { background: rgba(255,255,255,0.92); padding-bottom: 4px; }
          .wb-title-row h1 { color: #0F172A; }
          .wb-progress-text { color: #1D4ED8; }
          .wb-progress-track { background: #E2E8F0; border-radius: 4px; }
          .wb-progress-fill { background: #1D4ED8; border-radius: 4px; }
          .prompt-zone { background: rgba(255,255,255,0.92); border-radius: 8px; }
          .prompt-label { color: #475569; }
          .prompt-ko { color: #0F172A; }
          .zone-title { color: #0F172A; }
          .zone-hint-count { color: #64748B; }

          .answer-tray {
            background: #F8FAFC;
            border: 1.5px solid #CBD5E1;
            border-radius: 12px;
          }
          .slot-empty {
            background: #FFFFFF;
            border: 1.5px dashed #CBD5E1;
            border-radius: 9px;
          }
          .word-block {
            background: #FFFFFF;
            border: 1.5px solid #CBD5E1;
            border-radius: 10px;
            color: #0F172A;
            box-shadow: 0 2px 0 #CBD5E1;
          }
          .word-block.placed {
            background: #EFF6FF;
            border-color: #1D4ED8;
            color: #1E3A8A;
            box-shadow: 0 2px 0 #1D4ED8;
          }
          .word-block rt { color: #1D4ED8; }
          .word-block.distractor { background: #F8FAFC; color: #334155; }

          .hint-box {
            background: #F0FDF4;
            border: 1px solid #BBF7D0;
            border-left: 4px solid #059669;
            border-radius: 11px;
          }
          .hint-head { color: #047857; }
          .hint-body { color: #0F172A; }

          .btn-secondary {
            background: #F8FAFC;
            border: 1px solid #CBD5E1;
            border-radius: 10px;
            color: #334155;
          }
          .btn-primary {
            background: #1D4ED8;
            border: 1px solid #1D4ED8;
            border-radius: 10px;
            color: #FFFFFF;
            box-shadow: 0 2px 0 #1E40AF;
          }
          .wb-bottom-strip {
            border-top: 1px solid #E2E8F0;
            background: rgba(255,255,255,0.95);
          }
          .theme-code { color: #0F172A; }
          .theme-sub { color: #64748B; }

          .mobile-inset {
            background: #EEF2F6;
            border: 1px solid #CBD5E1;
            border-radius: 12px;
          }
          .mobile-head { color: #1D4ED8; }
          .mobile-prompt { color: #0F172A; }
          .m-blk {
            background: #FFFFFF;
            border: 1px solid #CBD5E1;
            border-radius: 7px;
            color: #0F172A;
          }
          .m-blk rt { color: #1D4ED8; }
          .m-blk.m-active { background: #EFF6FF; border-color: #1D4ED8; color: #1E3A8A; }
          .mobile-cta { background: #1D4ED8; color: #FFFFFF; border-radius: 7px; }

          .context-panel {
            background: #FFFFFF;
            margin: 14px 14px 14px 4px;
            border-radius: 14px;
            border: 1px solid #DCE3EC;
          }
          .ctx-heading { color: #0F172A; }
          .stat-cell { background: #F8FAFC; border: 1px solid #E2E8F0; border-radius: 10px; }
          .stat-num { color: #0F172A; }
          .stat-lbl { color: #475569; }
          .m-row { color: #0F172A; }
          .m-pct { color: #1D4ED8; }
          .m-bar { background: #E2E8F0; border-radius: 4px; }
          .m-fill { background: #059669; border-radius: 4px; }
          .m-fill.accent-fill { background: #1D4ED8; }
          .queue-item { background: #F8FAFC; border: 1px solid #E2E8F0; border-radius: 10px; }
          .q-title { color: #0F172A; }
          .q-meta { color: #64748B; }
          .mute-section { border-top: 1px solid #E2E8F0; }
          .mute-title { color: #0F172A; }
          .mute-desc { color: #64748B; }
          .toggle-switch { background: #CBD5E1; }
          .toggle-knob { background: #FFFFFF; box-shadow: 0 1px 2px rgba(15,23,42,0.18); }
        """,
    },
    {
        "id": "matcha",
        "file": "theme_4_matcha.html",
        "png": "theme_4_matcha.png",
        "top_tag": "04 · Late-Night Matcha Desk (심야 포레스트 서재 다크)",
        "mobile_badge": "모바일 야간 뷰",
        "footer_meta": "저자극 다크 · 눈부심 최소화",
        "brand_html": """
          <div class="matcha-brand">
            <span class="leaf-mark"></span>
            <div>
              <div class="brand-name">Hard Study</div>
              <div class="brand-sub">Night Matcha Desk</div>
            </div>
          </div>
        """,
        "css": """
          body { background: #0F1915; color: #EDEAE0; }
          .nav-rail { background: #0F1915; border-right: 1px solid #253A31; }
          .matcha-brand { display: flex; align-items: center; gap: 11px; }
          .leaf-mark {
            width: 32px; height: 32px;
            background: #1D3127; border: 1.5px solid #4ADE80;
            border-radius: 12px 2px 12px 2px;
          }
          .brand-name { font-size: 17px; font-weight: 800; letter-spacing: -0.02em; color: #EDEAE0; line-height: 1.1; }
          .brand-sub { font-size: 12px; color: #95A89E; font-weight: 600; }
          .nav-item { color: #95A89E; border-radius: 8px; }
          .nav-item.active { background: #1B2D24; color: #EDEAE0; border: 1px solid #2E473B; }
          .rail-footer { border-top: 1px solid #253A31; }
          .sync-dot { background: #4ADE80; }
          .device-sync { color: #C7D3CC; }
          .rail-note { color: #7C9186; }

          .workbench {
            background: radial-gradient(circle at 50% 0%, rgba(234,179,8,0.055), transparent 46%), #131F1A;
          }
          .wb-title-row h1 { color: #EDEAE0; }
          .wb-progress-text { color: #4ADE80; }
          .wb-progress-track { background: #1E2E26; border-radius: 4px; }
          .wb-progress-fill { background: #4ADE80; border-radius: 4px; }
          .prompt-label { color: #95A89E; }
          .prompt-ko { color: #F5F2E9; }
          .zone-title { color: #DDE3DC; }
          .zone-hint-count { color: #84998E; }

          .answer-tray {
            background: #16231D;
            border: 1px solid #253A31;
            border-radius: 10px;
          }
          .slot-empty {
            border: 1px dashed #314C3F;
            border-radius: 8px;
          }
          .word-block {
            background: #1B2B24;
            border: 1px solid #2C4439;
            border-radius: 9px;
            color: #EDEAE0;
          }
          .word-block.placed {
            background: #20372C;
            border-color: #4ADE80;
            color: #F6F4EC;
          }
          .word-block rt { color: #EAB308; }
          .word-block.distractor { color: #B8C4BC; }

          .hint-box {
            background: #1D2217;
            border: 1px solid #44421F;
            border-left: 3px solid #EAB308;
            border-radius: 9px;
          }
          .hint-head { color: #EAB308; }
          .hint-body { color: #E5E1D4; }

          .btn-secondary {
            background: #16231D;
            border: 1px solid #2B4237;
            border-radius: 9px;
            color: #C7D3CC;
          }
          .btn-primary {
            background: #4ADE80;
            border: 1px solid #4ADE80;
            border-radius: 9px;
            color: #0B1410;
          }
          .wb-bottom-strip { border-top: 1px solid #253A31; }
          .theme-code { color: #EDEAE0; }
          .theme-sub { color: #84998E; }

          .mobile-inset {
            background: #16231D;
            border: 1px solid #2C4439;
            border-radius: 10px;
          }
          .mobile-head { color: #EAB308; }
          .mobile-prompt { color: #EDEAE0; }
          .m-blk { background: #1D2E26; border: 1px solid #2F493D; border-radius: 6px; color: #EDEAE0; }
          .m-blk rt { color: #EAB308; }
          .m-blk.m-active { border-color: #4ADE80; background: #213A2E; }
          .mobile-cta { background: #4ADE80; color: #0B1410; border-radius: 6px; }

          .context-panel { background: #16231D; border-left: 1px solid #253A31; }
          .ctx-heading { color: #EDEAE0; }
          .stat-cell { background: #111B17; border: 1px solid #253A31; border-radius: 9px; }
          .stat-num { color: #F5F2E9; }
          .stat-lbl { color: #95A89E; }
          .m-row { color: #EDEAE0; }
          .m-pct { color: #95A89E; }
          .m-bar { background: #23352D; border-radius: 4px; }
          .m-fill { background: #4ADE80; border-radius: 4px; }
          .m-fill.accent-fill { background: #EAB308; }
          .queue-item { background: #111B17; border: 1px solid #253A31; border-radius: 9px; }
          .q-title { color: #EDEAE0; }
          .q-meta { color: #84998E; }
          .mute-section { border-top: 1px solid #253A31; }
          .mute-title { color: #EDEAE0; }
          .mute-desc { color: #84998E; }
          .toggle-switch { background: #23352D; border: 1px solid #355044; }
          .toggle-knob { background: #EDEAE0; }
        """,
    },
    {
        "id": "zine",
        "file": "theme_5_zine.html",
        "png": "theme_5_zine.png",
        "top_tag": "05 · Subculture Pop Zine (서브컬처 매거진 네오-팝)",
        "mobile_badge": "모바일 팝 뷰",
        "footer_meta": "Hard Offset · 2px Ink Rule",
        "brand_html": """
          <div class="zine-brand">
            <span class="zine-sticker">HSW</span>
            <div>
              <div class="brand-name">Hard Study</div>
              <div class="brand-sub">Pop Zine Ed.</div>
            </div>
          </div>
        """,
        "css": """
          body { background: #FAF8F5; color: #141414; }
          .nav-rail { background: #FAF8F5; border-right: 2px solid #141414; }
          .zine-brand { display: flex; align-items: center; gap: 10px; }
          .zine-sticker {
            background: #FFD43B; color: #141414; border: 2px solid #141414;
            box-shadow: 2px 2px 0 #141414; padding: 5px 7px; font-size: 13px; font-weight: 900;
          }
          .brand-name { font-size: 17px; font-weight: 900; letter-spacing: -0.02em; color: #141414; line-height: 1.1; }
          .brand-sub { font-size: 12px; color: #3D3D3D; font-weight: 700; }
          .nav-item { color: #141414; border: 2px solid transparent; border-radius: 6px; font-weight: 800; }
          .nav-item.active {
            background: #FFFFFF; border: 2px solid #141414;
            box-shadow: 3px 3px 0 #141414; color: #141414;
          }
          .rail-footer { border-top: 2px solid #141414; }
          .sync-dot { background: #2563EB; border: 1.5px solid #141414; width: 9px; height: 9px; }
          .device-sync { color: #141414; }
          .rail-note { color: #4A4A4A; font-weight: 600; }

          .workbench { background: #FAF8F5; padding: 26px 36px 20px; }
          .wb-title-row h1 { color: #141414; font-weight: 900; }
          .wb-progress-text { color: #2563EB; font-weight: 800; }
          .wb-progress-track { background: #FFFFFF; border: 2px solid #141414; height: 10px; }
          .wb-progress-fill { background: #FF5A36; border-right: 2px solid #141414; }
          .prompt-label { color: #3D3D3D; font-weight: 700; }
          .prompt-ko { color: #141414; font-weight: 900; }
          .zone-title { color: #141414; font-weight: 900; }
          .zone-hint-count { color: #3D3D3D; font-weight: 700; }

          .answer-tray {
            background: #FFFFFF;
            border: 2px solid #141414;
            box-shadow: 4px 4px 0 #141414;
            border-radius: 6px;
          }
          .slot-empty {
            border: 2px dashed #141414;
            border-radius: 5px;
            background: #FAF8F5;
          }
          .word-block {
            background: #FFFFFF;
            border: 2px solid #141414;
            box-shadow: 3px 3px 0 #141414;
            border-radius: 6px;
            color: #141414;
            font-weight: 800;
          }
          .word-block.placed {
            background: #DBEAFE;
            border-color: #141414;
            box-shadow: 3px 3px 0 #2563EB;
            color: #141414;
          }
          .word-block rt { color: #2563EB; font-weight: 800; }
          .word-block.distractor { background: #FFF7ED; }

          .hint-box {
            background: #FFD43B;
            border: 2px solid #141414;
            box-shadow: 4px 4px 0 #141414;
            border-radius: 6px;
          }
          .hint-head { color: #141414; font-weight: 900; }
          .hint-body { color: #141414; font-weight: 700; }

          .btn-secondary {
            background: #FFFFFF;
            border: 2px solid #141414;
            box-shadow: 3px 3px 0 #141414;
            border-radius: 6px;
            color: #141414;
            font-weight: 800;
          }
          .btn-primary {
            background: #FF5A36;
            border: 2px solid #141414;
            box-shadow: 3px 3px 0 #141414;
            border-radius: 6px;
            color: #FFFFFF;
            font-weight: 900;
          }
          .wb-bottom-strip { border-top: 2px solid #141414; }
          .theme-code { color: #141414; font-weight: 900; }
          .theme-sub { color: #3D3D3D; font-weight: 600; }

          .mobile-inset {
            background: #FFFFFF;
            border: 2px solid #141414;
            box-shadow: 4px 4px 0 #141414;
            border-radius: 7px;
          }
          .mobile-head { color: #141414; border-bottom: 2px solid #141414; padding-bottom: 4px; }
          .mobile-prompt { color: #141414; font-weight: 900; }
          .m-blk {
            background: #FAF8F5;
            border: 2px solid #141414;
            box-shadow: 2px 2px 0 #141414;
            border-radius: 4px;
            color: #141414;
          }
          .m-blk rt { color: #2563EB; }
          .m-blk.m-active { background: #FFD43B; }
          .mobile-cta {
            background: #FF5A36;
            color: #FFFFFF;
            border: 2px solid #141414;
            box-shadow: 2px 2px 0 #141414;
            border-radius: 4px;
            font-weight: 900;
          }

          .context-panel { background: #FFFFFF; border-left: 2px solid #141414; }
          .ctx-heading { color: #141414; font-weight: 900; border-bottom: 2px solid #141414; padding-bottom: 6px; }
          .stat-cell {
            background: #FAF8F5; border: 2px solid #141414;
            box-shadow: 3px 3px 0 #141414; border-radius: 5px;
          }
          .stat-num { color: #141414; font-weight: 900; }
          .stat-lbl { color: #3D3D3D; font-weight: 700; }
          .m-row { color: #141414; font-weight: 800; }
          .m-pct { color: #2563EB; font-weight: 800; }
          .m-bar { background: #FAF8F5; border: 2px solid #141414; height: 9px; }
          .m-fill { background: #2563EB; }
          .m-fill.accent-fill { background: #FF5A36; }
          .queue-item {
            background: #FAF8F5; border: 2px solid #141414;
            box-shadow: 2px 2px 0 #141414; border-radius: 5px;
          }
          .q-title { color: #141414; font-weight: 800; }
          .q-meta { color: #3D3D3D; font-weight: 600; }
          .mute-section { border-top: 2px solid #141414; }
          .mute-title { color: #141414; font-weight: 900; }
          .mute-desc { color: #3D3D3D; font-weight: 600; }
          .toggle-switch { background: #FAF8F5; border: 2px solid #141414; }
          .toggle-knob { background: #141414; }
        """,
    },
]

NAV_ITEMS = [
    ("home", "홈 · 미션", True),
    ("book", "교재 · AI", False),
    ("review", "오답 복습장", False),
    ("stats", "팩폭 통계", False),
    ("settings", "설정 · Wi-Fi", False),
]


def build_html(t: dict) -> str:
    return f"""<!DOCTYPE html>
<html lang="ko">
<head>
<meta charset="UTF-8" />
<title>{t['top_tag']}</title>
<style>
{BASE_CSS}
{t['css']}
</style>
</head>
<body>
{common_body(t['id'], t['brand_html'], t['top_tag'], NAV_ITEMS, t['mobile_badge'], t['footer_meta'])}
</body>
</html>
"""


def main():
    for t in THEMES:
        html_path = OUT_DIR / t["file"]
        html_path.write_text(build_html(t), encoding="utf-8")

    with sync_playwright() as p:
        browser = p.chromium.launch()
        page = browser.new_page(viewport={"width": 1520, "height": 920}, device_scale_factor=2)
        for t in THEMES:
            html_path = OUT_DIR / t["file"]
            png_path = OUT_DIR / t["png"]
            page.goto(html_path.as_uri(), wait_until="load")
            page.wait_for_timeout(150)
            page.screenshot(path=str(png_path), full_page=False)
            shutil.copy2(png_path, COORD_BRAIN / t["png"])
            shutil.copy2(png_path, SELF_BRAIN / t["png"])
            print(f"Rendered: {png_path} ({png_path.stat().st_size} bytes)")
        browser.close()


if __name__ == "__main__":
    main()
