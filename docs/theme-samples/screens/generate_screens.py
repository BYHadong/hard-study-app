import shutil
from pathlib import Path
from playwright.sync_api import sync_playwright

OUT_DIR = Path(r"d:\project\hard_study_working\docs\theme-samples\screens")
COORD_BRAIN = Path(r"C:\Users\BYC-Laptop\.gemini\antigravity\brain\bfb87847-a5c5-4292-8284-fb57765b493b")
OUT_DIR.mkdir(parents=True, exist_ok=True)
COORD_BRAIN.mkdir(parents=True, exist_ok=True)

ICONS = {
    "home": '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 10.5L12 3l9 7.5"/><path d="M5 10v10h14V10"/></svg>',
    "book": '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 19.5A2.5 2.5 0 0 1 6.5 17H20"/><path d="M6.5 2H20v20H6.5A2.5 2.5 0 0 1 4 19.5v-15A2.5 2.5 0 0 1 6.5 2z"/></svg>',
    "review": '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 12a9 9 0 1 1-2.64-6.36"/><polyline points="21 3 21 9 15 9"/></svg>',
    "stats": '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="6" y1="20" x2="6" y2="14"/><line x1="12" y1="20" x2="12" y2="6"/><line x1="18" y1="20" x2="18" y2="10"/></svg>',
    "settings": '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="3"/><path d="M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 1 1-2.83 2.83l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 1 1-4 0v-.09a1.65 1.65 0 0 0-1-1.51 1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 1 1-2.83-2.83l.06-.06a1.65 1.65 0 0 0 .33-1.82 1.65 1.65 0 0 0-1.51-1H3a2 2 0 1 1 0-4h.09a1.65 1.65 0 0 0 1.51-1 1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 1 1 2.83-2.83l.06.06a1.65 1.65 0 0 0 1.82.33H9a1.65 1.65 0 0 0 1-1.51V3a2 2 0 1 1 4 0v.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 1 1 2.83 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82V9c.26.6.85 1 1.51 1H21a2 2 0 1 1 0 4h-.09a1.65 1.65 0 0 0-1.51 1z"/></svg>',
    "wifi": '<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12.55a11 11 0 0 1 14.08 0"/><path d="M1.42 9a16 16 0 0 1 21.16 0"/><path d="M8.53 16.11a6 6 0 0 1 6.95 0"/><line x1="12" y1="20" x2="12.01" y2="20"/></svg>',
    "shield": '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"><path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z"/><path d="m9 12 2 2 4-4"/></svg>',
    "file": '<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/></svg>',
    "external": '<svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M18 13v6a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h6"/><polyline points="15 3 21 3 21 9"/><line x1="10" y1="14" x2="21" y2="3"/></svg>',
}

BASE_CSS = """
:root {
  --bg: #EEF2F6;
  --surface: #FFFFFF;
  --subtle: #F8FAFC;
  --ink: #0F172A;
  --muted: #475569;
  --soft: #64748B;
  --border: #CBD5E1;
  --hairline: #E2E8F0;
  --cobalt: #1D4ED8;
  --cobalt-dark: #1E40AF;
  --cobalt-tint: #EFF6FF;
  --cobalt-border: #BFDBFE;
  --emerald: #059669;
  --emerald-tint: #ECFDF5;
  --emerald-border: #A7F3D0;
  --amber: #D97706;
  --amber-tint: #FFFBEB;
  --amber-border: #FDE68A;
  --red: #DC2626;
  --red-tint: #FEF2F2;
  --red-border: #FECACA;
}
* { box-sizing: border-box; margin: 0; padding: 0; }
html, body {
  width: 1520px;
  height: 920px;
  overflow: hidden;
  background: var(--bg);
  color: var(--ink);
  font-family: 'Malgun Gothic', 'Yu Gothic UI', 'Segoe UI', sans-serif;
  -webkit-font-smoothing: antialiased;
  font-variant-numeric: tabular-nums;
  word-break: keep-all;
}
[lang="ja"] { font-family: 'Yu Gothic UI', 'Meiryo', 'Malgun Gothic', sans-serif; }
ruby { ruby-position: over; ruby-align: center; }
rt { font-size: 0.56em; font-weight: 700; line-height: 1.05; color: var(--cobalt); }
button { font-family: inherit; cursor: pointer; border: none; background: none; color: inherit; }
a { text-decoration: none; color: inherit; }

.shell {
  width: 1520px;
  height: 920px;
  display: grid;
  grid-template-columns: 224px 1fr;
}
.nav-rail {
  padding: 24px 14px 20px 18px;
  display: flex;
  flex-direction: column;
}
.brand {
  display: flex;
  align-items: center;
  gap: 11px;
  margin-bottom: 28px;
  padding-left: 4px;
}
.brand-mark {
  width: 34px; height: 34px; border-radius: 9px;
  background: var(--cobalt); color: #FFFFFF;
  display: inline-flex; align-items: center; justify-content: center;
  font-size: 18px; font-weight: 800; flex-shrink: 0;
}
.brand-title { font-size: 16.5px; font-weight: 800; letter-spacing: -0.02em; line-height: 1.1; }
.brand-sub { font-size: 12px; color: var(--muted); font-weight: 600; margin-top: 2px; }
.nav-list { display: flex; flex-direction: column; gap: 5px; }
.nav-item {
  display: flex; align-items: center; gap: 10px;
  padding: 11px 13px; border-radius: 10px;
  font-size: 14px; font-weight: 600; color: var(--muted);
}
.nav-item.active {
  background: var(--surface); color: var(--cobalt); font-weight: 800;
  border: 1px solid #DCE3EC;
  box-shadow: 0 1px 2px rgba(15, 23, 42, 0.05);
}
.rail-footer {
  margin-top: auto;
  padding-top: 15px;
  border-top: 1px solid #D5DEE8;
  display: flex;
  flex-direction: column;
  gap: 5px;
  padding-left: 4px;
}
.sync-line { display: flex; align-items: center; gap: 7px; font-size: 12.5px; font-weight: 700; color: #334155; }
.dot-emerald { width: 8px; height: 8px; border-radius: 50%; background: var(--emerald); display: inline-block; flex-shrink: 0; }
.rail-sub { font-size: 12px; color: var(--soft); }

.main-wrap {
  padding: 14px 16px 14px 4px;
  min-width: 0;
  height: 920px;
}
.workbench {
  width: 100%;
  height: 100%;
  background: var(--surface);
  border: 1px solid #DCE3EC;
  border-radius: 14px;
  display: flex;
  flex-direction: column;
  overflow: hidden;
  padding: 22px 28px 20px;
}
.page-head {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding-bottom: 15px;
  border-bottom: 1px solid var(--hairline);
  margin-bottom: 16px;
  gap: 16px;
}
.page-head h1 { font-size: 21px; font-weight: 800; letter-spacing: -0.025em; color: var(--ink); }
.page-desc { font-size: 13px; color: var(--muted); margin-top: 3px; }
.btn-primary {
  background: var(--cobalt); color: #FFFFFF;
  border: 1px solid var(--cobalt);
  border-radius: 9px; padding: 10px 18px;
  font-size: 13.5px; font-weight: 700;
  box-shadow: 0 2px 0 var(--cobalt-dark);
  white-space: nowrap;
}
.btn-secondary {
  background: var(--subtle); color: #334155;
  border: 1px solid var(--border);
  border-radius: 9px; padding: 9px 14px;
  font-size: 13px; font-weight: 700;
  white-space: nowrap;
}
.toggle {
  width: 44px; height: 24px; border-radius: 12px;
  background: var(--border); padding: 3px;
  display: inline-flex; align-items: center; flex-shrink: 0;
}
.toggle.on { background: var(--cobalt); justify-content: flex-end; }
.toggle.on-emerald { background: var(--emerald); justify-content: flex-end; }
.toggle-knob {
  width: 18px; height: 18px; border-radius: 50%; background: #FFFFFF;
  box-shadow: 0 1px 2px rgba(15,23,42,0.2);
}
.section-title { font-size: 14px; font-weight: 800; color: var(--ink); letter-spacing: -0.01em; }
.tag-cobalt {
  display: inline-flex; align-items: center; gap: 4px;
  padding: 2px 8px; border-radius: 6px;
  background: var(--cobalt-tint); color: var(--cobalt);
  border: 1px solid var(--cobalt-border); font-size: 12px; font-weight: 700;
}
.tag-emerald {
  display: inline-flex; align-items: center; gap: 4px;
  padding: 2px 8px; border-radius: 6px;
  background: var(--emerald-tint); color: var(--emerald);
  border: 1px solid var(--emerald-border); font-size: 12px; font-weight: 700;
}
.tag-amber {
  display: inline-flex; align-items: center; gap: 4px;
  padding: 2px 8px; border-radius: 6px;
  background: var(--amber-tint); color: #B45309;
  border: 1px solid var(--amber-border); font-size: 12px; font-weight: 700;
}
.tag-red {
  display: inline-flex; align-items: center; gap: 4px;
  padding: 2px 8px; border-radius: 6px;
  background: var(--red-tint); color: var(--red);
  border: 1px solid var(--red-border); font-size: 12px; font-weight: 700;
}
.tag-slate {
  display: inline-flex; align-items: center; gap: 4px;
  padding: 2px 8px; border-radius: 6px;
  background: var(--subtle); color: var(--muted);
  border: 1px solid var(--hairline); font-size: 12px; font-weight: 600;
}
"""


def wrap_shell(active_key: str, title: str, extra_css: str, content_html: str) -> str:
    items = [
        ("home", "홈 · 미션"),
        ("book", "교재 · AI"),
        ("review", "오답 복습장"),
        ("stats", "팩폭 통계"),
        ("settings", "설정 · Wi-Fi"),
    ]
    nav_html = "\n".join(
        f'<a class="nav-item{" active" if k == active_key else ""}" href="#">{ICONS[k]}<span>{lbl}</span></a>'
        for k, lbl in items
    )
    return f"""<!DOCTYPE html>
<html lang="ko">
<head>
<meta charset="UTF-8" />
<title>{title}</title>
<style>
{BASE_CSS}
{extra_css}
</style>
</head>
<body>
<div class="shell">
  <aside class="nav-rail">
    <div class="brand">
      <div class="brand-mark">H</div>
      <div>
        <div class="brand-title">Hard Study</div>
        <div class="brand-sub">Campus Physics Lab</div>
      </div>
    </div>
    <nav class="nav-list">
      {nav_html}
    </nav>
    <div class="rail-footer">
      <div class="sync-line"><span class="dot-emerald"></span><span>PC · 모바일 동기화됨</span></div>
      <div class="rail-sub">Home_5G 게이트 활성 · 44문항</div>
    </div>
  </aside>
  <div class="main-wrap">
    <main class="workbench">
      {content_html}
    </main>
  </div>
</div>
</body>
</html>"""


# ---------------------------------------------------------------------------
# SAMPLE 5: 교재 · AI 문제 생성 스튜디오
# ---------------------------------------------------------------------------
S5_CSS = """
.s5-grid {
  display: grid;
  grid-template-columns: 356px 1fr;
  gap: 20px;
  flex: 1;
  min-height: 0;
}
.lib-pane {
  display: flex;
  flex-direction: column;
  border-right: 1px solid var(--hairline);
  padding-right: 20px;
  min-height: 0;
}
.lib-head {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 12px;
}
.lib-count { font-size: 12.5px; color: var(--soft); font-weight: 600; }
.lib-list { display: flex; flex-direction: column; gap: 10px; }
.lib-card {
  padding: 13px 14px;
  border-radius: 10px;
  border: 1px solid var(--hairline);
  background: var(--subtle);
  display: flex;
  flex-direction: column;
  gap: 7px;
}
.lib-card.selected {
  background: var(--cobalt-tint);
  border: 1.5px solid var(--cobalt);
  box-shadow: 0 2px 0 rgba(29, 78, 216, 0.14);
}
.lib-title {
  font-size: 13.5px;
  font-weight: 800;
  color: var(--ink);
  line-height: 1.38;
  display: flex;
  align-items: flex-start;
  gap: 7px;
}
.lib-title svg { flex-shrink: 0; margin-top: 2px; color: var(--cobalt); }
.lib-card:not(.selected) .lib-title svg { color: var(--soft); }
.lib-meta {
  display: flex;
  align-items: center;
  justify-content: space-between;
  font-size: 12px;
  color: var(--muted);
  font-weight: 600;
}
.lib-summary {
  margin-top: auto;
  padding: 13px 14px;
  border-radius: 10px;
  background: var(--subtle);
  border: 1px solid var(--hairline);
  display: flex;
  flex-direction: column;
  gap: 6px;
}
.lib-sum-row {
  display: flex;
  justify-content: space-between;
  font-size: 12.5px;
  color: var(--muted);
  font-weight: 600;
}
.lib-sum-row strong { color: var(--ink); font-weight: 800; }

.gen-pane {
  display: flex;
  flex-direction: column;
  gap: 14px;
  min-width: 0;
}
.gen-header-card {
  background: var(--subtle);
  border: 1px solid var(--hairline);
  border-radius: 12px;
  padding: 14px 16px;
  display: flex;
  flex-direction: column;
  gap: 12px;
}
.gen-top-row {
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 10px;
}
.model-line {
  display: flex;
  align-items: center;
  gap: 8px;
  font-size: 13px;
  font-weight: 700;
  color: var(--ink);
}
.format-grid {
  display: grid;
  grid-template-columns: repeat(4, 1fr);
  gap: 8px;
}
.fmt-opt {
  padding: 10px 10px;
  border-radius: 9px;
  border: 1px solid var(--border);
  background: var(--surface);
  text-align: left;
  display: flex;
  flex-direction: column;
  gap: 3px;
}
.fmt-opt.active {
  background: var(--cobalt-tint);
  border: 1.5px solid var(--cobalt);
}
.fmt-name { font-size: 12.5px; font-weight: 800; color: var(--ink); line-height: 1.25; }
.fmt-opt.active .fmt-name { color: var(--cobalt-dark); }
.fmt-sub { font-size: 11.5px; color: var(--soft); }

.gen-controls {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  padding-top: 2px;
}
.ctrl-left {
  display: flex;
  align-items: center;
  gap: 16px;
  font-size: 12.5px;
  color: var(--muted);
  font-weight: 700;
}
.ctrl-item strong { color: var(--ink); }

.report-wrap {
  display: flex;
  flex-direction: column;
  gap: 11px;
  flex: 1;
  min-height: 0;
}
.report-summary {
  background: var(--emerald-tint);
  border: 1px solid var(--emerald-border);
  border-left: 4px solid var(--emerald);
  border-radius: 10px;
  padding: 11px 15px;
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 14px;
}
.rs-text { font-size: 13px; font-weight: 800; color: #065F46; line-height: 1.35; }
.rs-sub { font-size: 12px; color: #047857; font-weight: 600; margin-top: 2px; }
.rs-bar {
  width: 210px; height: 10px; border-radius: 5px;
  background: var(--red-border); overflow: hidden;
  display: flex; flex-shrink: 0;
}
.rs-pass { width: 83.3%; background: var(--emerald); }
.rs-fail { width: 16.7%; background: var(--red); }

.verify-table {
  display: flex;
  flex-direction: column;
  gap: 8px;
}
.v-row {
  display: grid;
  grid-template-columns: 74px 1fr 270px;
  align-items: center;
  gap: 12px;
  padding: 10px 14px;
  border-radius: 9px;
  border: 1px solid var(--hairline);
  background: var(--surface);
}
.v-row.rejected {
  background: var(--red-tint);
  border: 1px solid var(--red-border);
}
.v-status {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  gap: 4px;
  font-size: 12px;
  font-weight: 800;
  padding: 4px 6px;
  border-radius: 6px;
  background: var(--emerald-tint);
  color: var(--emerald);
  border: 1px solid var(--emerald-border);
}
.v-row.rejected .v-status {
  background: #FFFFFF;
  color: var(--red);
  border-color: var(--red-border);
}
.v-title { font-size: 13.5px; font-weight: 800; color: var(--ink); }
.v-row.rejected .v-title { color: #991B1B; text-decoration: line-through; text-decoration-color: rgba(153,27,27,0.45); }
.v-sub { font-size: 12px; color: var(--soft); margin-top: 2px; font-weight: 500; }
.v-row.rejected .v-sub { color: #B91C1C; font-weight: 700; }
.v-src { font-size: 12px; color: var(--muted); font-weight: 600; text-align: right; line-height: 1.35; }
.v-row.rejected .v-src { color: #991B1B; font-weight: 700; }
.v-src-count { color: var(--emerald); font-weight: 800; }

.bottom-note-bar {
  margin-top: auto;
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding-top: 10px;
  border-top: 1px solid var(--hairline);
  font-size: 12.5px;
  color: var(--soft);
}
"""

S5_HTML = f"""
<div class="page-head">
  <div>
    <h1>교재 · AI 문제 생성 스튜디오</h1>
    <div class="page-desc">내 학습 자료 청크를 로컬 LLM(Ollama)에 주입하고 독립 출처 교차 검증을 통과한 문제만 출제합니다</div>
  </div>
  <button class="btn-primary">+ 새 교재 업로드 (.md / .pdf)</button>
</div>

<div class="s5-grid">
  <section class="lib-pane">
    <div class="lib-head">
      <h2 class="section-title">등록된 학습 자료 라이브러리</h2>
      <span class="lib-count">4개 등록</span>
    </div>
    <div class="lib-list">
      <div class="lib-card selected">
        <div class="lib-title">{ICONS['file']}<span>양자컴퓨팅 노트 Ch.3 — 큐비트와 양자 게이트.md</span></div>
        <div class="lib-meta">
          <span class="tag-cobalt">물리·양자</span>
          <span>42청크 · 검증 18문항</span>
        </div>
      </div>
      <div class="lib-card">
        <div class="lib-title">{ICONS['file']}<span>운영체제 공룡책 Ch.9 — 가상 메모리와 페이지 폴트.pdf</span></div>
        <div class="lib-meta">
          <span class="tag-slate">컴퓨터공학</span>
          <span>68청크 · 검증 24문항</span>
        </div>
      </div>
      <div class="lib-card">
        <div class="lib-title">{ICONS['file']}<span>홀로라이브 실전 방송·굿즈 통판 표현집</span></div>
        <div class="lib-meta">
          <span class="tag-slate">일본어</span>
          <span>31청크 · 검증 16문항</span>
        </div>
      </div>
      <div class="lib-card">
        <div class="lib-title">{ICONS['file']}<span>전자기학 — 맥스웰 방정식 유도 노트</span></div>
        <div class="lib-meta">
          <span class="tag-slate">물리학</span>
          <span>27청크 · 검증 11문항</span>
        </div>
      </div>
    </div>

    <div class="lib-summary">
      <div class="lib-sum-row"><span>전체 추출 청크</span><strong>168개</strong></div>
      <div class="lib-sum-row"><span>교차 검증 통과 문제</span><strong>69문항</strong></div>
      <div class="lib-sum-row"><span>자동 폐기 누적</span><strong style="color:#DC2626;">9문항</strong></div>
      <div class="lib-sum-row"><span>로컬 인덱스 크기</span><strong>412 KB</strong></div>
    </div>
  </section>

  <section class="gen-pane">
    <div class="gen-header-card">
      <div class="gen-top-row">
        <div class="model-line">
          {ICONS['shield']}
          <span>Ollama (<code style="color:#1D4ED8;">gemma4:e4b</code>, <code style="color:#059669;">keep_alive=0</code>) + 복수 출처 교차 검증 생성기</span>
        </div>
        <span class="tag-emerald">VRAM 즉시 반환 활성</span>
      </div>

      <div class="format-grid">
        <div class="fmt-opt">
          <div class="fmt-name">코드 · 아키텍처<br/>다이어그램형</div>
          <div class="fmt-sub">CS · OS · 자료구조</div>
        </div>
        <div class="fmt-opt active">
          <div class="fmt-name">수식 · 양자회로<br/>유도형</div>
          <div class="fmt-sub">물리 · 양자컴퓨팅</div>
        </div>
        <div class="fmt-opt">
          <div class="fmt-name">오디오 파형 ·<br/>발화 채점형</div>
          <div class="fmt-sub">영어 4스킬</div>
        </div>
        <div class="fmt-opt">
          <div class="fmt-name">한자 루비<br/>블록 조립형</div>
          <div class="fmt-sub">일본어 회화·통판</div>
        </div>
      </div>

      <div class="gen-controls">
        <div class="ctrl-left">
          <span class="ctrl-item">대상 자료: <strong>양자컴퓨팅 노트 Ch.3</strong></span>
          <span class="ctrl-item">후보 수: <strong>6문항</strong></span>
          <span class="ctrl-item">차단 규칙: <strong>독립 출처 2곳+ 일치 강제</strong></span>
        </div>
        <button class="btn-primary">검증 생성 실행</button>
      </div>
    </div>

    <div class="report-wrap">
      <div class="report-summary">
        <div>
          <div class="rs-text">할루시네이션 차단 검증 결과: 후보 6문항 → 복수 출처(2곳+) 일치 통과 5문항 등록 · 출처 미확인 1문항 자동 폐기</div>
          <div class="rs-sub">검색 검증 소스: Qiskit Textbook · OpenStax · Wikipedia EN · Wikidata · 내 등록 교재</div>
        </div>
        <div class="rs-bar" title="통과 5 / 폐기 1">
          <div class="rs-pass"></div>
          <div class="rs-fail"></div>
        </div>
      </div>

      <div class="verify-table">
        <div class="v-row">
          <span class="v-status">✓ 통과</span>
          <div>
            <div class="v-title">Bell 상태 얽힘 회로 |Φ⁺⟩ 유도 및 측정 확률</div>
            <div class="v-sub">수식 유도 · 회로 다이어그램 포함 · |00⟩ 50% / |11⟩ 50% 수치 검증</div>
          </div>
          <div class="v-src">Qiskit Textbook · Wikipedia EN<br/>내 등록 교재 일치 · <span class="v-src-count">3곳 일치</span></div>
        </div>
        <div class="v-row">
          <span class="v-status">✓ 통과</span>
          <div>
            <div class="v-title">Hadamard 게이트 2회 연속 적용 항등성 (H² = I)</div>
            <div class="v-sub">행렬 곱셈 유도 · 1단계 힌트 스포일러 차단 검사 완료</div>
          </div>
          <div class="v-src">OpenStax · Wikipedia EN<br/>내 등록 교재 일치 · <span class="v-src-count">3곳 일치</span></div>
        </div>
        <div class="v-row">
          <span class="v-status">✓ 통과</span>
          <div>
            <div class="v-title">CNOT 제어 · 타깃 큐비트 진리표 매핑</div>
            <div class="v-sub">유니터리 행렬 표현 · 제어 큐비트 반전 조건 검증</div>
          </div>
          <div class="v-src">Qiskit Textbook · 내 등록 교재 일치<br/><span class="v-src-count">2곳 일치</span></div>
        </div>
        <div class="v-row">
          <span class="v-status">✓ 통과</span>
          <div>
            <div class="v-title">Bloch 구면 적도면(θ=π/2) 중첩 상태 위상 표기</div>
            <div class="v-sub">|+⟩, |−⟩ 상대 위상 차이 검증</div>
          </div>
          <div class="v-src">Wikipedia EN · Qiskit Textbook 일치<br/><span class="v-src-count">2곳 일치</span></div>
        </div>
        <div class="v-row">
          <span class="v-status">✓ 통과</span>
          <div>
            <div class="v-title">비복제 정리(No-cloning theorem) 직관 확인</div>
            <div class="v-sub">선형성 모순 증명 핵심 단계 검증</div>
          </div>
          <div class="v-src">OpenStax · Wikipedia EN · Wikidata<br/><span class="v-src-count">3곳 일치</span></div>
        </div>
        <div class="v-row rejected">
          <span class="v-status">✕ 폐기</span>
          <div>
            <div class="v-title">[후보 #6] 임의 비표준 양자 에러 임계값 수치 단정 문항</div>
            <div class="v-sub">자동 폐기됨 — 신뢰 가능한 독립 출처 1곳만 검색되어 출제 제외</div>
          </div>
          <div class="v-src">출처 미확인 (1 / 2곳)<br/>DB 등록 차단됨</div>
        </div>
      </div>

      <div class="bottom-note-bar">
        <span>검증 통과 5문항이 오프라인 문제 팩(<code>pack_v14.json</code>) 동기화 대기열에 추가되었습니다.</span>
        <span style="color:#1D4ED8; font-weight:700;">생성 소요 11.4초 · VRAM 0 MB 점유</span>
      </div>
    </div>
  </section>
</div>
"""


# ---------------------------------------------------------------------------
# SAMPLE 6: 오답 복습장 (SM-2)
# ---------------------------------------------------------------------------
S6_CSS = """
.sm2-bar {
  display: grid;
  grid-template-columns: repeat(3, 185px) 1fr;
  gap: 12px;
  align-items: center;
  margin-bottom: 16px;
}
.sm2-tile {
  padding: 11px 14px;
  border-radius: 10px;
  background: var(--subtle);
  border: 1px solid var(--hairline);
}
.sm2-tile.danger { background: var(--red-tint); border-color: var(--red-border); }
.sm2-tile.ok { background: var(--emerald-tint); border-color: var(--emerald-border); }
.sm2-num { font-size: 20px; font-weight: 800; color: var(--ink); line-height: 1.15; }
.sm2-tile.danger .sm2-num { color: var(--red); }
.sm2-tile.ok .sm2-num { color: var(--emerald); }
.sm2-lbl { font-size: 12px; font-weight: 600; color: var(--muted); margin-top: 2px; }

.filter-tabs {
  display: flex;
  justify-content: flex-end;
  gap: 7px;
  flex-wrap: wrap;
}
.f-tab {
  padding: 7px 13px;
  border-radius: 8px;
  border: 1px solid var(--border);
  background: var(--surface);
  font-size: 12.5px;
  font-weight: 700;
  color: var(--muted);
}
.f-tab.active {
  background: var(--cobalt-tint);
  border-color: var(--cobalt);
  color: var(--cobalt);
}

.s6-grid {
  display: grid;
  grid-template-columns: 372px 1fr;
  gap: 18px;
  flex: 1;
  min-height: 0;
}
.wrong-list {
  display: flex;
  flex-direction: column;
  gap: 10px;
  border-right: 1px solid var(--hairline);
  padding-right: 18px;
}
.w-card {
  padding: 14px;
  border-radius: 11px;
  border: 1px solid var(--hairline);
  background: var(--subtle);
  display: flex;
  flex-direction: column;
  gap: 7px;
}
.w-card.selected {
  background: var(--cobalt-tint);
  border: 1.5px solid var(--cobalt);
}
.w-top { display: flex; justify-content: space-between; align-items: center; }
.w-title { font-size: 14.5px; font-weight: 800; color: var(--ink); line-height: 1.35; }
.w-meta { font-size: 12px; color: var(--soft); font-weight: 600; }

.detail-pane {
  display: flex;
  flex-direction: column;
  gap: 13px;
  min-width: 0;
}
.det-head {
  display: flex;
  justify-content: space-between;
  align-items: flex-start;
  gap: 12px;
}
.det-title { font-size: 18px; font-weight: 800; color: var(--ink); letter-spacing: -0.02em; }
.det-sub { font-size: 12.5px; color: var(--muted); margin-top: 3px; font-weight: 600; }

.circuit-card {
  display: grid;
  grid-template-columns: 1.2fr 1fr;
  gap: 14px;
  align-items: center;
  background: var(--subtle);
  border: 1px solid var(--hairline);
  border-radius: 11px;
  padding: 12px 16px;
}
.eq-box {
  padding-left: 14px;
  border-left: 1px solid var(--hairline);
  display: flex;
  flex-direction: column;
  gap: 5px;
}
.eq-label { font-size: 12px; color: var(--soft); font-weight: 700; }
.eq-math {
  font-size: 19px;
  font-weight: 800;
  color: var(--ink);
  font-family: 'Cambria Math', 'Segoe UI', serif;
  display: flex;
  align-items: center;
  gap: 6px;
}
.frac { display: inline-flex; flex-direction: column; align-items: center; font-size: 0.78em; line-height: 1.05; vertical-align: middle; }
.frac .num { border-bottom: 1.5px solid var(--ink); padding: 0 4px 1px; }
.frac .den { padding: 1px 4px 0; }

.cmp-grid {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 12px;
}
.cmp-box {
  padding: 12px 14px;
  border-radius: 10px;
}
.cmp-wrong { background: var(--red-tint); border: 1px solid var(--red-border); border-left: 4px solid var(--red); }
.cmp-right { background: var(--emerald-tint); border: 1px solid var(--emerald-border); border-left: 4px solid var(--emerald); }
.cmp-lbl { font-size: 12px; font-weight: 800; margin-bottom: 5px; }
.cmp-wrong .cmp-lbl { color: var(--red); }
.cmp-right .cmp-lbl { color: var(--emerald); }
.cmp-val { font-size: 14px; font-weight: 800; color: var(--ink); }
.cmp-note { font-size: 12px; color: var(--muted); margin-top: 3px; font-weight: 600; }

.explain-box {
  padding: 11px 14px;
  border-radius: 10px;
  background: var(--subtle);
  border: 1px solid var(--hairline);
  font-size: 13px;
  line-height: 1.52;
  color: #1E293B;
}
.explain-box strong { color: var(--cobalt-dark); }

.timeline-card {
  padding: 11px 16px;
  border-radius: 10px;
  border: 1px solid var(--hairline);
  background: var(--surface);
}
.tl-row {
  display: grid;
  grid-template-columns: repeat(4, 1fr);
  position: relative;
  margin-top: 10px;
  gap: 8px;
}
.tl-line {
  position: absolute;
  top: 8px;
  left: 36px;
  right: 36px;
  height: 2px;
  background: var(--border);
  z-index: 0;
}
.tl-node {
  display: flex;
  flex-direction: column;
  align-items: center;
  text-align: center;
  position: relative;
  z-index: 1;
}
.tl-dot {
  width: 16px; height: 16px; border-radius: 50%;
  background: var(--red); border: 3px solid #FFFFFF;
  box-shadow: 0 0 0 1.5px var(--red);
  margin-bottom: 5px;
}
.tl-dot.amber { background: var(--amber); box-shadow: 0 0 0 1.5px var(--amber); }
.tl-dot.due { background: var(--cobalt); box-shadow: 0 0 0 1.5px var(--cobalt); }
.tl-date { font-size: 12px; font-weight: 800; color: var(--ink); }
.tl-desc { font-size: 11.5px; color: var(--muted); font-weight: 600; }

.src-card {
  border: 1px solid var(--emerald-border);
  background: var(--emerald-tint);
  border-radius: 10px;
  padding: 11px 14px;
  margin-top: auto;
}
.src-head {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 8px;
}
.src-head-title { font-size: 12.5px; font-weight: 800; color: #065F46; display: flex; align-items: center; gap: 6px; }
.src-grid { display: grid; grid-template-columns: repeat(3, 1fr); gap: 8px; }
.src-item {
  background: #FFFFFF;
  border: 1px solid var(--emerald-border);
  border-radius: 8px;
  padding: 8px 10px;
  display: flex;
  flex-direction: column;
  gap: 4px;
}
.src-item-top { display: flex; justify-content: space-between; align-items: center; gap: 4px; }
.src-name { font-size: 12px; font-weight: 800; color: var(--ink); }
.src-open {
  font-size: 11px; font-weight: 700; color: var(--cobalt);
  display: inline-flex; align-items: center; gap: 2px;
}
.src-snippet { font-size: 11.5px; color: var(--muted); line-height: 1.35; }
"""

BELL_CIRCUIT_SVG = """
<svg width="390" height="104" viewBox="0 0 390 104" xmlns="http://www.w3.org/2000/svg">
  <text x="6" y="34" font-size="13" font-weight="700" fill="#0F172A" font-family="Cambria Math, Segoe UI, serif">|q₀⟩ = |0⟩</text>
  <text x="6" y="79" font-size="13" font-weight="700" fill="#0F172A" font-family="Cambria Math, Segoe UI, serif">|q₁⟩ = |0⟩</text>
  <line x1="88" y1="30" x2="318" y2="30" stroke="#334155" stroke-width="2"/>
  <line x1="88" y1="75" x2="318" y2="75" stroke="#334155" stroke-width="2"/>
  <!-- Hadamard gate -->
  <rect x="122" y="10" width="40" height="40" rx="6" fill="#EFF6FF" stroke="#1D4ED8" stroke-width="2"/>
  <text x="142" y="35" text-anchor="middle" font-size="16" font-weight="800" fill="#1D4ED8">H</text>
  <!-- CNOT control & target -->
  <line x1="226" y1="30" x2="226" y2="89" stroke="#1D4ED8" stroke-width="2.2"/>
  <circle cx="226" cy="30" r="6" fill="#1D4ED8"/>
  <circle cx="226" cy="75" r="14" fill="#FFFFFF" stroke="#1D4ED8" stroke-width="2.2"/>
  <line x1="212" y1="75" x2="240" y2="75" stroke="#1D4ED8" stroke-width="2"/>
  <line x1="226" y1="61" x2="226" y2="89" stroke="#1D4ED8" stroke-width="2"/>
  <!-- Measurements -->
  <rect x="282" y="13" width="34" height="34" rx="5" fill="#FFFFFF" stroke="#0F172A" stroke-width="1.8"/>
  <path d="M289 37 A10 10 0 0 1 309 37" fill="none" stroke="#0F172A" stroke-width="1.6"/>
  <line x1="299" y1="37" x2="307" y2="21" stroke="#DC2626" stroke-width="1.8"/>
  <rect x="282" y="58" width="34" height="34" rx="5" fill="#FFFFFF" stroke="#0F172A" stroke-width="1.8"/>
  <path d="M289 82 A10 10 0 0 1 309 82" fill="none" stroke="#0F172A" stroke-width="1.6"/>
  <line x1="299" y1="82" x2="307" y2="66" stroke="#DC2626" stroke-width="1.8"/>
  <text x="326" y="34" font-size="11.5" font-weight="800" fill="#059669">50% |0⟩</text>
  <text x="326" y="79" font-size="11.5" font-weight="800" fill="#059669">50% |1⟩</text>
  <text x="226" y="101" text-anchor="middle" font-size="10.5" font-weight="700" fill="#475569">CNOT 얽힘 게이트</text>
</svg>
"""

S6_HTML = f"""
<div class="page-head">
  <div>
    <h1>오답 복습장</h1>
    <div class="page-desc">SM-2 망각곡선 간격 반복 스케줄러 · 틀린 이유와 검증된 복수 출처를 함께 대조합니다</div>
  </div>
  <button class="btn-primary">오답 복수전 바로 시작</button>
</div>

<div class="sm2-bar">
  <div class="sm2-tile">
    <div class="sm2-num">6문항</div>
    <div class="sm2-lbl">오늘 복습 대기</div>
  </div>
  <div class="sm2-tile danger">
    <div class="sm2-num">2문항</div>
    <div class="sm2-lbl">집중 관리 (3회+ 오답)</div>
  </div>
  <div class="sm2-tile ok">
    <div class="sm2-num">19문항</div>
    <div class="sm2-lbl">이번 주 졸업</div>
  </div>
  <div class="filter-tabs">
    <button class="f-tab active">전체 (6)</button>
    <button class="f-tab">컴퓨터공학</button>
    <button class="f-tab">물리·양자</button>
    <button class="f-tab">일본어</button>
    <button class="f-tab">영어</button>
  </div>
</div>

<div class="s6-grid">
  <section class="wrong-list">
    <div class="w-card selected">
      <div class="w-top">
        <span class="tag-cobalt">물리·양자</span>
        <span class="tag-red">3회 오답</span>
      </div>
      <div class="w-title">하다마드 + CNOT 벨 상태 측정 확률</div>
      <div class="w-meta">SM-2 EF 1.42 · 오늘 복습 도래</div>
    </div>

    <div class="w-card">
      <div class="w-top">
        <span class="tag-slate">컴퓨터공학</span>
        <span class="tag-amber">2회 오답</span>
      </div>
      <div class="w-title">B+Tree 리프 분할 시간 복잡도</div>
      <div class="w-meta">SM-2 EF 1.78 · 내일 복습 예정</div>
    </div>

    <div class="w-card">
      <div class="w-top">
        <span class="tag-slate">일본어</span>
        <span class="tag-amber">2회 오답</span>
      </div>
      <div class="w-title" lang="ja"><ruby>受注生産<rt>じゅちゅうせいさん</rt></ruby> vs <ruby>先着順<rt>せんちゃくじゅん</rt></ruby> 뉘앙스</div>
      <div class="w-meta">SM-2 EF 1.95 · 2일 후 예정</div>
    </div>

    <div class="w-card">
      <div class="w-top">
        <span class="tag-slate">영어</span>
        <span class="tag-slate">1회 오답</span>
      </div>
      <div class="w-title">repro steps / edge case 리스닝</div>
      <div class="w-meta">SM-2 EF 2.25 · 4일 후 예정</div>
    </div>
  </section>

  <section class="detail-pane">
    <div class="det-head">
      <div>
        <div class="det-title">하다마드(H) + CNOT 벨 상태 측정 확률</div>
        <div class="det-sub">물리·양자 · 3회 오답 집중 관리 · 출처 3곳 교차 검증됨</div>
      </div>
      <button class="btn-secondary">이 문항만 다시 풀기</button>
    </div>

    <div class="circuit-card">
      {BELL_CIRCUIT_SVG}
      <div class="eq-box">
        <div class="eq-label">상태 벡터 전개 (Bell State |Φ⁺⟩)</div>
        <div class="eq-math">
          <span>|Φ⁺⟩ =</span>
          <span class="frac"><span class="num">|00⟩ + |11⟩</span><span class="den">√2</span></span>
        </div>
        <div style="font-size:12px; color:#475569; font-weight:600;">P(00) = |1/√2|² = 50% · P(11) = 50%</div>
      </div>
    </div>

    <div class="cmp-grid">
      <div class="cmp-box cmp-wrong">
        <div class="cmp-lbl">내가 제출한 오답 (12/24)</div>
        <div class="cmp-val">|00⟩ 25% · |01⟩ 25% · |10⟩ 25% · |11⟩ 25%</div>
        <div class="cmp-note">CNOT 적용 후 두 큐비트가 여전히 독립 중첩이라 오해</div>
      </div>
      <div class="cmp-box cmp-right">
        <div class="cmp-lbl">검증된 정답</div>
        <div class="cmp-val">|00⟩ 50% · |11⟩ 50% (상반 상태 0%)</div>
        <div class="cmp-note">|10⟩이 CNOT을 거쳐 |11⟩로 변환되며 강한 얽힘 형성</div>
      </div>
    </div>

    <div class="explain-box">
      <strong>핵심 해설:</strong> 먼저 q₀에 H 게이트를 적용하면 (|00⟩ + |10⟩)/√2가 됩니다. 이후 q₀를 제어 비트로 CNOT을 통과시키면 두 번째 항의 타깃 비트 q₁이 반전되어 |11⟩이 되므로, 측정 결과는 반드시 <strong>|00⟩ 또는 |11⟩</strong> 중 하나로만 상관되어 나타납니다.
    </div>

    <div class="timeline-card">
      <div class="section-title" style="font-size:13px;">과거 풀이 이력 타임라인 (SM-2)</div>
      <div class="tl-row">
        <div class="tl-line"></div>
        <div class="tl-node">
          <span class="tl-dot"></span>
          <span class="tl-date">12/21 오답</span>
          <span class="tl-desc">CNOT 타깃 반전 누락</span>
        </div>
        <div class="tl-node">
          <span class="tl-dot"></span>
          <span class="tl-date">12/24 오답</span>
          <span class="tl-desc">4상태 균등 확률 선택</span>
        </div>
        <div class="tl-node">
          <span class="tl-dot amber"></span>
          <span class="tl-date">12/26 재오답</span>
          <span class="tl-desc">힌트 열람 후 혼동</span>
        </div>
        <div class="tl-node">
          <span class="tl-dot due"></span>
          <span class="tl-date">오늘 복습 도래</span>
          <span class="tl-desc">집중 관리 · 간격 1일</span>
        </div>
      </div>
    </div>

    <div class="src-card">
      <div class="src-head">
        <div class="src-head-title">{ICONS['shield']} 검증된 복수 출처 & 일치 근거 (3곳 일치)</div>
        <span class="tag-emerald">할루시네이션 차단 통과</span>
      </div>
      <div class="src-grid">
        <div class="src-item">
          <div class="src-item-top">
            <span class="src-name">OpenStax / Qiskit</span>
            <span class="src-open">원문 열기 {ICONS['external']}</span>
          </div>
          <div class="src-snippet">Bell state |Φ⁺⟩ yields 50% |00⟩ and 50% |11⟩ under Z-basis measurement.</div>
        </div>
        <div class="src-item">
          <div class="src-item-top">
            <span class="src-name">Wikipedia EN</span>
            <span class="src-open">원문 열기 {ICONS['external']}</span>
          </div>
          <div class="src-snippet">CNOT(H ⊗ I)|00⟩ = (|00⟩ + |11⟩)/√2 maximally entangled state.</div>
        </div>
        <div class="src-item">
          <div class="src-item-top">
            <span class="src-name">Wikidata</span>
            <span class="src-open">원문 열기 {ICONS['external']}</span>
          </div>
          <div class="src-snippet">Bell state (Q815741) · 양자 얽힘 2큐비트 기저 정의 일치.</div>
        </div>
      </div>
    </div>
  </section>
</div>
"""


# ---------------------------------------------------------------------------
# SAMPLE 7: 팩폭 통계
# ---------------------------------------------------------------------------
def build_stacked_chart_svg() -> str:
    days = ["월", "화", "수", "목", "금", "토", "일"]
    success = [4, 3, 2, 4, 3, 5, 3]  # sum = 24
    escape = [1, 0, 1, 1, 1, 1, 0]   # sum = 5
    bars = []
    for i, d in enumerate(days):
        x = 58 + i * 74
        sh = success[i] * 18
        eh = escape[i] * 18
        sy = 126 - sh
        ey = sy - eh
        bars.append(f'<rect x="{x}" y="{sy}" width="38" height="{sh}" rx="4" fill="#1D4ED8"/>')
        if eh > 0:
            bars.append(f'<rect x="{x}" y="{ey - 2}" width="38" height="{eh}" rx="4" fill="#D97706"/>')
            bars.append(f'<text x="{x+19}" y="{ey - 6}" text-anchor="middle" font-size="10.5" font-weight="800" fill="#B45309">-{escape[i]}</text>')
        bars.append(f'<text x="{x+19}" y="{sy + sh/2 + 4}" text-anchor="middle" font-size="11" font-weight="800" fill="#FFFFFF">{success[i]}</text>')
        bars.append(f'<text x="{x+19}" y="143" text-anchor="middle" font-size="11.5" font-weight="700" fill="#475569">{d}</text>')
    grid = "\n".join(
        f'<line x1="40" y1="{126 - k*36}" x2="575" y2="{126 - k*36}" stroke="#E2E8F0" stroke-dasharray="3,3"/>'
        f'<text x="32" y="{130 - k*36}" text-anchor="end" font-size="10.5" fill="#64748B">{k*2}</text>'
        for k in range(4)
    )
    return f"""
    <svg width="100%" height="142" viewBox="0 0 585 152" xmlns="http://www.w3.org/2000/svg">
      {grid}
      <line x1="40" y1="126" x2="575" y2="126" stroke="#94A3B8" stroke-width="1.2"/>
      {''.join(bars)}
    </svg>
    """


def build_heatmap_svg() -> str:
    # 7 rows (월..일) x 12 columns (2-hour blocks: 00, 02, ..., 22)
    data = [
        [2, 0, 0, 0, 0, 1, 0, 1, 1, 1, 2, 4],
        [1, 0, 0, 0, 0, 0, 1, 0, 1, 2, 2, 3],
        [3, 1, 0, 0, 0, 0, 0, 1, 0, 1, 3, 4],
        [2, 0, 0, 0, 0, 0, 1, 1, 1, 2, 3, 4],
        [3, 1, 0, 0, 0, 0, 0, 1, 2, 2, 4, 4],
        [4, 2, 0, 0, 0, 0, 1, 2, 1, 2, 4, 4],
        [2, 1, 0, 0, 0, 0, 1, 1, 1, 2, 3, 3],
    ]
    colors = ["#F1F5F9", "#DBEAFE", "#93C5FD", "#F59E0B", "#DC2626"]
    days = ["월", "화", "수", "목", "금", "토", "일"]
    cells = []
    for r, row in enumerate(data):
        y = 7 + r * 15
        cells.append(f'<text x="20" y="{y+10}" text-anchor="middle" font-size="10.5" font-weight="700" fill="#475569">{days[r]}</text>')
        for c, val in enumerate(row):
            x = 36 + c * 42
            cells.append(f'<rect x="{x}" y="{y}" width="37" height="11" rx="2.5" fill="{colors[val]}"/>')
    labels = ["00", "02", "04", "06", "08", "10", "12", "14", "16", "18", "20", "22"]
    xlabels = "".join(
        f'<text x="{36 + i*42 + 18.5}" y="124" text-anchor="middle" font-size="10" font-weight="700" fill="{"#DC2626" if i in (0,11) else "#64748B"}">{l}</text>'
        for i, l in enumerate(labels)
    )
    peak_box = '<rect x="496" y="4" width="44" height="108" rx="4" fill="none" stroke="#DC2626" stroke-width="1.4" stroke-dasharray="3,2"/>'
    return f"""
    <svg width="100%" height="122" viewBox="0 0 555 130" xmlns="http://www.w3.org/2000/svg">
      {''.join(cells)}
      {peak_box}
      {xlabels}
    </svg>
    """


S7_CSS = """
.period-seg {
  display: inline-flex;
  background: var(--bg);
  border: 1px solid var(--border);
  border-radius: 9px;
  padding: 3px;
  gap: 2px;
}
.p-btn { padding: 6px 14px; border-radius: 7px; font-size: 12.5px; font-weight: 700; color: var(--muted); }
.p-btn.active { background: var(--surface); color: var(--cobalt); box-shadow: 0 1px 2px rgba(15,23,42,0.08); }

.roast-banner {
  background: var(--amber-tint);
  border: 1px solid var(--amber-border);
  border-left: 5px solid var(--amber);
  border-radius: 11px;
  padding: 11px 16px;
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 18px;
  margin-bottom: 12px;
}
.roast-text { font-size: 14px; font-weight: 800; color: #78350F; line-height: 1.38; }
.roast-metric {
  text-align: right;
  flex-shrink: 0;
  padding-left: 16px;
  border-left: 1px solid var(--amber-border);
}
.rm-num { font-size: 22px; font-weight: 900; color: var(--emerald); line-height: 1.1; }
.rm-lbl { font-size: 11.5px; font-weight: 700; color: #92400E; margin-top: 2px; }

.s7-mid {
  display: grid;
  grid-template-columns: 1.28fr 1fr;
  gap: 14px;
  margin-bottom: 12px;
}
.chart-stack { display: flex; flex-direction: column; gap: 10px; }
.panel-box {
  background: var(--subtle);
  border: 1px solid var(--hairline);
  border-radius: 12px;
  padding: 11px 14px;
}
.pb-head {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 6px;
}
.legend { display: flex; gap: 12px; font-size: 12px; font-weight: 700; color: var(--muted); }
.lg-dot { display: inline-block; width: 9px; height: 9px; border-radius: 2px; margin-right: 4px; vertical-align: middle; }

.mastery-grid {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 10px;
  margin-top: 8px;
}
.m-card {
  background: var(--surface);
  border: 1px solid var(--hairline);
  border-radius: 10px;
  padding: 12px 13px;
  display: flex;
  flex-direction: column;
  gap: 7px;
}
.m-top { display: flex; justify-content: space-between; align-items: baseline; }
.m-name { font-size: 13.5px; font-weight: 800; color: var(--ink); }
.m-pct { font-size: 19px; font-weight: 900; color: var(--cobalt); }
.m-pct.warn { color: var(--amber); }
.m-pct.good { color: var(--emerald); }
.m-bar { width: 100%; height: 7px; background: var(--hairline); border-radius: 4px; overflow: hidden; }
.m-fill { height: 100%; border-radius: 4px; background: var(--cobalt); }
.m-fill.warn { background: var(--amber); }
.m-fill.good { background: var(--emerald); }
.m-weak { font-size: 11.5px; color: var(--soft); font-weight: 600; line-height: 1.35; }
.m-weak strong { color: #334155; }

.kpi-strip {
  display: grid;
  grid-template-columns: repeat(3, 1fr);
  gap: 8px;
  margin-top: 10px;
}
.kpi-mini {
  background: var(--surface);
  border: 1px solid var(--hairline);
  border-radius: 9px;
  padding: 9px 11px;
}
.kpi-num { font-size: 17px; font-weight: 800; color: var(--ink); }
.kpi-lbl { font-size: 11.5px; color: var(--soft); font-weight: 600; margin-top: 1px; }

.log-box {
  background: var(--surface);
  border: 1px solid var(--hairline);
  border-radius: 12px;
  overflow: hidden;
  margin-top: auto;
}
.log-head {
  padding: 10px 16px;
  background: var(--subtle);
  border-bottom: 1px solid var(--hairline);
  display: flex;
  justify-content: space-between;
  align-items: center;
}
table { width: 100%; border-collapse: collapse; font-size: 12.5px; }
th {
  text-align: left; padding: 7px 14px; font-weight: 700; color: var(--soft);
  border-bottom: 1px solid var(--hairline); background: #FFFFFF; font-size: 12px;
}
td { padding: 7.5px 14px; border-bottom: 1px solid #F1F5F9; font-weight: 600; color: var(--ink); }
tr:last-child td { border-bottom: none; }
.mono { font-family: 'Consolas', 'Segoe UI', monospace; font-size: 12.5px; }
"""

S7_HTML = f"""
<div class="page-head">
  <div>
    <h1>팩폭 통계</h1>
    <div class="page-desc">주간 방어 기록, 무시하기 도망 횟수, 시간대별 딴짓 집중 패턴을 가감 없이 집계합니다</div>
  </div>
  <div class="period-seg">
    <button class="p-btn active">이번 주</button>
    <button class="p-btn">최근 30일</button>
    <button class="p-btn">전체</button>
  </div>
</div>

<div class="roast-banner">
  <div class="roast-text">“이번 주 유튜브·라프텔 앞에서 5번 '무시하기'를 눌러 도망쳤습니다. 하지만 24번은 퀴즈를 통과해 정당하게 자유시간을 획득했네요!”</div>
  <div class="roast-metric">
    <div class="rm-num">82.8%</div>
    <div class="rm-lbl">정당 방어 성공률 (24/29)</div>
  </div>
</div>

<div class="s7-mid">
  <div class="chart-stack">
    <div class="panel-box">
      <div class="pb-head">
        <h2 class="section-title">주간 요일별 방어 성공 vs 무시하기 도망</h2>
        <div class="legend">
          <span><i class="lg-dot" style="background:#1D4ED8;"></i>방어 성공 (24)</span>
          <span><i class="lg-dot" style="background:#D97706;"></i>무시 도망 (5)</span>
        </div>
      </div>
      {build_stacked_chart_svg()}
    </div>
    <div class="panel-box">
      <div class="pb-head">
        <h2 class="section-title">시간대별 딴짓 집중 히트맵</h2>
        <span class="tag-red">피크: 22:00 ~ 01:00</span>
      </div>
      {build_heatmap_svg()}
    </div>
  </div>

  <div class="panel-box" style="display:flex; flex-direction:column;">
    <div class="pb-head">
      <h2 class="section-title">4대 과목 숙련도 & 약점 진단</h2>
      <span class="tag-cobalt">평균 77.8%</span>
    </div>
    <div class="mastery-grid">
      <div class="m-card">
        <div class="m-top"><span class="m-name">컴퓨터공학</span><span class="m-pct">82%</span></div>
        <div class="m-bar"><div class="m-fill" style="width:82%;"></div></div>
        <div class="m-weak">취약: <strong>페이지 교체 · B+Tree 분할</strong></div>
      </div>
      <div class="m-card">
        <div class="m-top"><span class="m-name">물리·양자컴퓨팅</span><span class="m-pct warn">68%</span></div>
        <div class="m-bar"><div class="m-fill warn" style="width:68%;"></div></div>
        <div class="m-weak">취약: <strong>벨 상태 얽힘 · 패러데이 부호</strong></div>
      </div>
      <div class="m-card">
        <div class="m-top"><span class="m-name">일본어</span><span class="m-pct good">86%</span></div>
        <div class="m-bar"><div class="m-fill good" style="width:86%;"></div></div>
        <div class="m-weak">취약: <strong>수주생산 통판어휘 · 경어</strong></div>
      </div>
      <div class="m-card">
        <div class="m-top"><span class="m-name">영어</span><span class="m-pct">75%</span></div>
        <div class="m-bar"><div class="m-fill" style="width:75%;"></div></div>
        <div class="m-weak">취약: <strong>PR 리뷰 숙어 · 약형 발음</strong></div>
      </div>
    </div>

    <div class="kpi-strip">
      <div class="kpi-mini">
        <div class="kpi-num">14일</div>
        <div class="kpi-lbl">최장 연속 유지</div>
      </div>
      <div class="kpi-mini">
        <div class="kpi-num">4시간 38분</div>
        <div class="kpi-lbl">이번 주 순공부</div>
      </div>
      <div class="kpi-mini">
        <div class="kpi-num">19문항</div>
        <div class="kpi-lbl">SM-2 졸업</div>
      </div>
    </div>

    <div style="margin-top:auto; padding:10px 12px; border-radius:9px; background:#EFF6FF; border:1px solid #BFDBFE; font-size:12px; color:#1E3A8A; font-weight:600; line-height:1.45;">
      <strong>다음 주 전략:</strong> 22:00 이후 유튜브·라프텔 방어 시 물리·양자(68%) 집중 출제 가중치를 1.4배로 상향합니다.
    </div>
  </div>
</div>

<div class="log-box">
  <div class="log-head">
    <h2 class="section-title">최근 게이트 방어 & 게임 실행 알림 로그</h2>
    <span style="font-size:12px; color:#64748B; font-weight:600;">최근 4건 표시</span>
  </div>
  <table>
    <thead>
      <tr>
        <th style="width:130px;">시각</th>
        <th style="width:200px;">대상 앱 / 도메인</th>
        <th style="width:160px;">게이트 경로</th>
        <th>결과</th>
        <th style="width:220px;">비고</th>
      </tr>
    </thead>
    <tbody>
      <tr>
        <td style="color:#475569;">오늘 23:14</td>
        <td class="mono">laftel.net</td>
        <td>Chrome 게이트</td>
        <td><span class="tag-emerald">2단계(2문제) 통과</span></td>
        <td style="color:#475569;">자유시간 30분 정당 획득</td>
      </tr>
      <tr>
        <td style="color:#475569;">오늘 22:41</td>
        <td class="mono">youtube.com</td>
        <td>Chrome 게이트</td>
        <td><span class="tag-amber">무시하기 도망</span></td>
        <td style="color:#B45309;">카운트 +1 (이번 주 5회)</td>
      </tr>
      <tr>
        <td style="color:#475569;">어제 23:05</td>
        <td class="mono">VALORANT.exe</td>
        <td>Windows 확인 알림</td>
        <td><span class="tag-cobalt">실행 취소 → 퀴즈 1세트 전환</span></td>
        <td style="color:#475569;">강제 종료 없음 · 연속 14일 유지</td>
      </tr>
      <tr>
        <td style="color:#475569;">어제 21:38</td>
        <td class="mono">chzzk.naver.com</td>
        <td>Chrome 게이트</td>
        <td><span class="tag-emerald">1단계(1문제) 통과</span></td>
        <td style="color:#475569;">자유시간 20분 정당 획득</td>
      </tr>
    </tbody>
  </table>
</div>
"""


# ---------------------------------------------------------------------------
# SAMPLE 8: 설정 · 집 Wi-Fi & 게이트키퍼
# ---------------------------------------------------------------------------
S8_CSS = """
.s8-grid {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 18px;
  flex: 1;
  min-height: 0;
}
.s8-col {
  display: flex;
  flex-direction: column;
  gap: 15px;
}
.ctrl-card {
  background: var(--subtle);
  border: 1px solid var(--hairline);
  border-radius: 12px;
  padding: 16px 18px;
  display: flex;
  flex-direction: column;
  gap: 12px;
}
.cc-head {
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 8px;
}
.cc-desc { font-size: 12.5px; color: var(--muted); line-height: 1.45; }

.domain-chips {
  display: flex;
  flex-wrap: nowrap;
  gap: 6px;
}
.d-chip {
  display: inline-flex;
  align-items: center;
  gap: 5px;
  padding: 6px 9px;
  border-radius: 8px;
  background: var(--surface);
  border: 1px solid var(--border);
  font-size: 12px;
  font-weight: 700;
  color: var(--ink);
  font-family: 'Consolas', 'Segoe UI', monospace;
  white-space: nowrap;
}
.d-x { color: var(--soft); font-size: 12px; font-weight: 800; }
.d-add {
  padding: 6px 10px;
  border-radius: 8px;
  border: 1.5px dashed var(--cobalt);
  background: var(--cobalt-tint);
  color: var(--cobalt);
  font-size: 12px;
  font-weight: 800;
  white-space: nowrap;
}

.esc-bar {
  display: grid;
  grid-template-columns: 1fr 22px 1fr 22px 1fr;
  align-items: center;
  gap: 4px;
  margin-top: 2px;
}
.esc-step {
  background: var(--surface);
  border: 1px solid var(--border);
  border-radius: 9px;
  padding: 11px 10px;
  text-align: center;
}
.esc-step.mid { border-color: var(--cobalt-border); background: var(--cobalt-tint); }
.esc-step.hi { border-color: var(--amber-border); background: var(--amber-tint); }
.esc-lvl { font-size: 11.5px; font-weight: 700; color: var(--soft); }
.esc-step.mid .esc-lvl { color: var(--cobalt); }
.esc-step.hi .esc-lvl { color: #B45309; }
.esc-val { font-size: 15px; font-weight: 800; color: var(--ink); margin-top: 2px; }
.esc-arrow { text-align: center; color: var(--soft); font-weight: 800; font-size: 14px; }

.exe-list { display: flex; flex-direction: column; gap: 8px; }
.exe-row {
  background: var(--surface);
  border: 1px solid var(--hairline);
  border-radius: 9px;
  padding: 10px 13px;
  display: flex;
  justify-content: space-between;
  align-items: center;
}
.exe-name { font-size: 13.5px; font-weight: 700; color: var(--ink); font-family: 'Consolas', 'Segoe UI', monospace; }
.exe-note { font-size: 11.5px; color: var(--soft); font-weight: 600; margin-top: 1px; }

.wifi-top-row {
  display: grid;
  grid-template-columns: 1fr 212px;
  gap: 14px;
  align-items: stretch;
}
.wifi-status-box {
  background: var(--emerald-tint);
  border: 1px solid var(--emerald-border);
  border-left: 4px solid var(--emerald);
  border-radius: 10px;
  padding: 12px 13px;
  display: flex;
  flex-direction: column;
  gap: 6px;
}
.ws-title {
  display: flex;
  align-items: center;
  gap: 7px;
  font-size: 14px;
  font-weight: 800;
  color: #065F46;
}
.ws-sub { font-size: 12px; color: #047857; font-weight: 600; line-height: 1.4; }
.perm-list { display: flex; flex-direction: column; gap: 6px; margin-top: 4px; }
.perm-item {
  display: flex;
  justify-content: space-between;
  align-items: center;
  font-size: 12px;
  font-weight: 700;
  color: #1E293B;
  background: #FFFFFF;
  border: 1px solid var(--hairline);
  border-radius: 7px;
  padding: 6px 10px;
}

.phone-inset {
  background: #0F172A;
  border-radius: 14px;
  padding: 9px;
  display: flex;
  flex-direction: column;
}
.phone-screen {
  background: #FFFFFF;
  border-radius: 9px;
  padding: 10px;
  flex: 1;
  display: flex;
  flex-direction: column;
  justify-content: space-between;
  gap: 7px;
}
.ph-bar {
  display: flex;
  justify-content: space-between;
  align-items: center;
  font-size: 10.5px;
  font-weight: 800;
  color: var(--emerald);
  padding-bottom: 5px;
  border-bottom: 1px solid var(--hairline);
}
.ph-title { font-size: 12px; font-weight: 800; color: var(--ink); line-height: 1.3; }
.ph-sub { font-size: 10.5px; color: var(--soft); font-weight: 600; }
.ph-btn-main {
  background: var(--cobalt);
  color: #FFFFFF;
  text-align: center;
  padding: 8px 0;
  border-radius: 7px;
  font-size: 11.5px;
  font-weight: 800;
}
.ph-btn-sub {
  background: var(--subtle);
  border: 1px solid var(--border);
  color: var(--muted);
  text-align: center;
  padding: 6px 0;
  border-radius: 7px;
  font-size: 11px;
  font-weight: 700;
}

.pack-meter-wrap { display: flex; flex-direction: column; gap: 7px; }
.pack-row { display: flex; justify-content: space-between; font-size: 12.5px; font-weight: 700; color: var(--ink); }
.pack-bar { width: 100%; height: 9px; border-radius: 5px; background: var(--hairline); overflow: hidden; }
.pack-fill { width: 6.4%; min-width: 14px; height: 100%; background: var(--emerald); border-radius: 5px; }

.policy-row {
  background: var(--surface);
  border: 1px solid var(--hairline);
  border-radius: 9px;
  padding: 11px 13px;
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 12px;
}
.pol-title { font-size: 13px; font-weight: 800; color: var(--ink); }
.pol-sub { font-size: 12px; color: var(--soft); margin-top: 2px; font-weight: 600; }
"""

S8_HTML = f"""
<div class="page-head">
  <div>
    <h1>설정 · 집 Wi-Fi & 게이트키퍼</h1>
    <div class="page-desc">PC·Chrome·Android 간 차단 규칙과 오프라인 초경량 문제 팩 동기화를 한 곳에서 관리합니다</div>
  </div>
  <span class="tag-emerald" style="padding:7px 12px; font-size:13px;"><span class="dot-emerald" style="margin-right:4px;"></span> 모든 기기 로컬 동기화 정상</span>
</div>

<div class="s8-grid">
  <div class="s8-col">
    <section class="ctrl-card">
      <div class="cc-head">
        <h2 class="section-title">Chrome 차단 도메인 & 에스컬레이션 규칙</h2>
        <span class="tag-cobalt">4개 도메인 감시</span>
      </div>
      <div class="cc-desc">방문 횟수가 누적될수록 요구 문제 수가 단계적으로 증가합니다. 자정에 자동으로 1차로 초기화됩니다.</div>
      <div class="domain-chips">
        <span class="d-chip">youtube.com <span class="d-x">×</span></span>
        <span class="d-chip">laftel.net <span class="d-x">×</span></span>
        <span class="d-chip">netflix.com <span class="d-x">×</span></span>
        <span class="d-chip">chzzk.naver.com <span class="d-x">×</span></span>
        <button class="d-add">+ 도메인 추가</button>
      </div>
      <div class="esc-bar">
        <div class="esc-step">
          <div class="esc-lvl">1차 방문</div>
          <div class="esc-val">1문제 통과</div>
        </div>
        <div class="esc-arrow">→</div>
        <div class="esc-step mid">
          <div class="esc-lvl">2차 방문</div>
          <div class="esc-val">2문제 통과</div>
        </div>
        <div class="esc-arrow">→</div>
        <div class="esc-step hi">
          <div class="esc-lvl">3차+ 방문</div>
          <div class="esc-val">3문제 통과</div>
        </div>
      </div>
    </section>

    <section class="ctrl-card" style="flex:1;">
      <div class="cc-head">
        <h2 class="section-title">Windows 게임 확인 알림 .exe 목록</h2>
        <span class="tag-emerald">{ICONS['shield']} 강제 종료 없음 · 확인 팝업 모드 활성</span>
      </div>
      <div class="cc-desc">게임을 강제로 끄지 않고, 실행 감지 시 퀴즈 1세트 전환을 권유하는 부드러운 확인 알림만 표시합니다.</div>
      <div class="exe-list">
        <div class="exe-row">
          <div>
            <div class="exe-name">VALORANT.exe</div>
            <div class="exe-note">최근 감지: 어제 23:05 (퀴즈 전환 완료)</div>
          </div>
          <span class="toggle on"><span class="toggle-knob"></span></span>
        </div>
        <div class="exe-row">
          <div>
            <div class="exe-name">LeagueClient.exe</div>
            <div class="exe-note">알림 유예: 1시간 무음 모드 연동</div>
          </div>
          <span class="toggle on"><span class="toggle-knob"></span></span>
        </div>
        <div class="exe-row">
          <div>
            <div class="exe-name">GenshinImpact.exe</div>
            <div class="exe-note">일시 비활성화됨</div>
          </div>
          <span class="toggle"><span class="toggle-knob"></span></span>
        </div>
      </div>
      <div style="margin-top:auto; display:flex; justify-content:space-between; align-items:center; padding-top:8px; border-top:1px solid var(--hairline);">
        <span style="font-size:12px; color:#64748B; font-weight:600;">무시하기 일일 경고 기준: 3회 이상</span>
        <button class="btn-secondary">+ .exe 프로세스 추가</button>
      </div>
    </section>
  </div>

  <div class="s8-col">
    <section class="ctrl-card">
      <div class="cc-head">
        <h2 class="section-title">Android 집 Wi-Fi 전용 게이트</h2>
        <span class="tag-emerald">활성 상태</span>
      </div>
      <div class="wifi-top-row">
        <div style="display:flex; flex-direction:column; gap:8px;">
          <div class="wifi-status-box">
            <div class="ws-title">{ICONS['wifi']} 현재 Wi-Fi: Home_5G ✓ 일치</div>
            <div class="ws-sub">모바일 게이트 활성 · 외출 시(다른 Wi-Fi / LTE·5G) 자동으로 비활성화됩니다.</div>
          </div>
          <div class="perm-list">
            <div class="perm-item"><span>위치 권한 (SSID 확인)</span><span style="color:#059669;">✓ 허용됨</span></div>
            <div class="perm-item"><span>앱 사용 접근 권한</span><span style="color:#059669;">✓ 허용됨</span></div>
            <div class="perm-item"><span>다른 앱 위에 표시</span><span style="color:#059669;">✓ 허용됨</span></div>
          </div>
        </div>
        <div class="phone-inset">
          <div class="phone-screen">
            <div>
              <div class="ph-bar"><span>● Home_5G</span><span>게이트 ON</span></div>
              <div style="margin-top:8px;">
                <div class="ph-title">YouTube 열기 전<br/>1문제만 풀어볼까요?</div>
                <div class="ph-sub" style="margin-top:4px;">외출 중엔 자동 해제됩니다</div>
              </div>
            </div>
            <div style="display:flex; flex-direction:column; gap:5px;">
              <div class="ph-btn-main">퀴즈 풀고 열기</div>
              <div class="ph-btn-sub">1시간 무음</div>
            </div>
          </div>
        </div>
      </div>
    </section>

    <section class="ctrl-card">
      <div class="cc-head">
        <h2 class="section-title">초경량 오프라인 문제 팩 동기화</h2>
        <button class="btn-secondary">지금 동기화</button>
      </div>
      <div class="pack-meter-wrap">
        <div class="pack-row">
          <span>65.3 KB / 1,024 KB <span style="color:#059669;">(1 MB 미만)</span></span>
          <span style="color:#475569;">검증 출처 포함 44문항 동기화됨</span>
        </div>
        <div class="pack-bar"><div class="pack-fill"></div></div>
        <div style="font-size:12px; color:#64748B; font-weight:600;">마지막 동기화: 2분 전 · Wi-Fi 로컬 LAN 직접 전송 (클라우드 비용 0원)</div>
      </div>
    </section>

    <section class="ctrl-card" style="flex:1;">
      <div class="cc-head">
        <h2 class="section-title">로컬 AI & 할루시네이션 차단 정책</h2>
        <span class="tag-emerald">보안 강제 ON</span>
      </div>
      <div class="policy-row">
        <div>
          <div class="pol-title">Ollama gemma4:e4b · keep_alive=0</div>
          <div class="pol-sub">문제 생성 직후 VRAM을 즉시 반환하여 게임·작업 성능 저하 방지</div>
        </div>
        <span class="toggle on-emerald"><span class="toggle-knob"></span></span>
      </div>
      <div class="policy-row">
        <div>
          <div class="pol-title">최소 2개 독립 출처 일치 강제</div>
          <div class="pol-sub">신뢰 출처 1곳 이하만 검색된 후보는 DB 저장 없이 자동 폐기</div>
        </div>
        <span class="toggle on-emerald"><span class="toggle-knob"></span></span>
      </div>
    </section>
  </div>
</div>
"""


SCREENS = [
    ("book", "sample_5_materials.html", "sample_5_materials.png", "교재 · AI 문제 생성 스튜디오", S5_CSS, S5_HTML),
    ("review", "sample_6_wrong_notes.html", "sample_6_wrong_notes.png", "오답 복습장 (SM-2)", S6_CSS, S6_HTML),
    ("stats", "sample_7_stats.html", "sample_7_stats.png", "팩폭 통계", S7_CSS, S7_HTML),
    ("settings", "sample_8_settings.html", "sample_8_settings.png", "설정 · 집 Wi-Fi & 게이트키퍼", S8_CSS, S8_HTML),
]


def main():
    for active, html_name, _png_name, title, css, body in SCREENS:
        p = OUT_DIR / html_name
        p.write_text(wrap_shell(active, title, css, body), encoding="utf-8")

    with sync_playwright() as p:
        browser = p.chromium.launch()
        page = browser.new_page(viewport={"width": 1520, "height": 920}, device_scale_factor=2)
        for _active, html_name, png_name, _title, _css, _body in SCREENS:
            html_path = OUT_DIR / html_name
            png_path = OUT_DIR / png_name
            page.goto(html_path.as_uri(), wait_until="load")
            page.wait_for_timeout(150)
            page.screenshot(path=str(png_path), full_page=False)
            shutil.copy2(png_path, COORD_BRAIN / png_name)
            print(f"Rendered: {png_path} ({png_path.stat().st_size} bytes)")
        browser.close()


if __name__ == "__main__":
    main()
