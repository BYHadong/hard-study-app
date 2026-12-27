import shutil
from pathlib import Path
from playwright.sync_api import sync_playwright

OUT_DIR = Path(r"d:\project\hard_study_working\docs\theme-samples\subjects")
COORD_BRAIN = Path(r"C:\Users\BYC-Laptop\.gemini\antigravity\brain\bfb87847-a5c5-4292-8284-fb57765b493b")
SELF_BRAIN = Path(r"C:\Users\BYC-Laptop\.gemini\antigravity\brain\91a1269c-7a66-485c-9ed4-ff9a98052129")

OUT_DIR.mkdir(parents=True, exist_ok=True)
COORD_BRAIN.mkdir(parents=True, exist_ok=True)
SELF_BRAIN.mkdir(parents=True, exist_ok=True)

ICONS = {
    "home": '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 10.5L12 3l9 7.5"/><path d="M5 10v10h14V10"/></svg>',
    "book": '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 19.5A2.5 2.5 0 0 1 6.5 17H20"/><path d="M6.5 2H20v20H6.5A2.5 2.5 0 0 1 4 19.5v-15A2.5 2.5 0 0 1 6.5 2z"/></svg>',
    "review": '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 12a9 9 0 1 1-2.64-6.36"/><polyline points="21 3 21 9 15 9"/></svg>',
    "stats": '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="6" y1="20" x2="6" y2="14"/><line x1="12" y1="20" x2="12" y2="6"/><line x1="18" y1="20" x2="18" y2="10"/></svg>',
    "settings": '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="3"/><path d="M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 1 1-2.83 2.83l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 1 1-4 0v-.09a1.65 1.65 0 0 0-1-1.51 1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 1 1-2.83-2.83l.06-.06a1.65 1.65 0 0 0 .33-1.82 1.65 1.65 0 0 0-1.51-1H3a2 2 0 1 1 0-4h.09a1.65 1.65 0 0 0 1.51-1 1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 1 1 2.83-2.83l.06.06a1.65 1.65 0 0 0 1.82.33H9a1.65 1.65 0 0 0 1-1.51V3a2 2 0 1 1 4 0v.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 1 1 2.83 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82V9c.26.6.85 1 1.51 1H21a2 2 0 1 1 0 4h-.09a1.65 1.65 0 0 0-1.51 1z"/></svg>',
    "check": '<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><polyline points="20 6 9 17 4 12"/></svg>',
    "bulb": '<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 18h6"/><path d="M10 22h4"/><path d="M12 2a7 7 0 0 0-4 12.7V17h8v-2.3A7 7 0 0 0 12 2z"/></svg>',
    "volume": '<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polygon points="11 5 6 9 2 9 2 15 6 15 11 19 11 5"/><path d="M15.54 8.46a5 5 0 0 1 0 7.07"/><path d="M19.07 4.93a10 10 0 0 1 0 14.14"/></svg>',
    "mic": '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 1a3 3 0 0 0-3 3v8a3 3 0 0 0 6 0V4a3 3 0 0 0-3-3z"/><path d="M19 10v2a7 7 0 0 1-14 0v-2"/><line x1="12" y1="19" x2="12" y2="23"/><line x1="8" y1="23" x2="16" y2="23"/></svg>',
}

BASE_CSS = """
* { box-sizing: border-box; margin: 0; padding: 0; }
html, body {
  width: 1520px;
  height: 920px;
  overflow: hidden;
  background: #EEF2F6;
  color: #0F172A;
  font-family: 'Malgun Gothic', 'Yu Gothic UI', 'Meiryo', 'Segoe UI', sans-serif;
  -webkit-font-smoothing: antialiased;
  font-variant-numeric: tabular-nums;
}
[lang="ja"] { font-family: 'Yu Gothic UI', 'Meiryo', 'Malgun Gothic', sans-serif; }
code, pre, .mono { font-family: 'Consolas', 'Courier New', monospace; }
ruby { ruby-position: over; ruby-align: center; }
rt { font-size: 0.56em; font-weight: 700; line-height: 1.05; color: #1D4ED8; }
button { font-family: inherit; cursor: pointer; background: none; border: none; color: inherit; }
a { text-decoration: none; color: inherit; }

.app-shell {
  width: 1520px;
  height: 920px;
  display: grid;
  grid-template-columns: 222px 1fr 358px;
}

/* LEFT NAV RAIL */
.nav-rail {
  padding: 24px 14px 20px 18px;
  display: flex;
  flex-direction: column;
}
.nordic-brand {
  display: flex;
  align-items: center;
  gap: 10px;
  margin-bottom: 26px;
}
.lab-mark {
  width: 34px; height: 34px; border-radius: 9px;
  background: #1D4ED8; color: #FFFFFF;
  display: inline-flex; align-items: center; justify-content: center;
  font-size: 18px; font-weight: 800;
}
.brand-name { font-size: 16.5px; font-weight: 800; letter-spacing: -0.02em; line-height: 1.1; }
.brand-sub { font-size: 12px; color: #475569; font-weight: 600; }
.nav-list { display: flex; flex-direction: column; gap: 5px; }
.nav-item {
  display: flex; align-items: center; gap: 10px;
  padding: 10px 12px; border-radius: 10px;
  font-size: 14px; font-weight: 600; color: #475569;
}
.nav-item.active {
  background: #FFFFFF; color: #1D4ED8;
  box-shadow: 0 1px 2px rgba(15,23,42,0.06);
  border: 1px solid #DCE3EC;
}
.rail-footer {
  margin-top: auto;
  padding-top: 14px;
  border-top: 1px solid #D5DEE8;
  display: flex; flex-direction: column; gap: 5px;
}
.device-sync { display: flex; align-items: center; gap: 7px; font-size: 12px; font-weight: 700; color: #334155; }
.sync-dot { width: 7px; height: 7px; border-radius: 50%; background: #059669; }
.rail-note { font-size: 11.5px; color: #64748B; }

/* MAIN WORKBENCH */
.workbench {
  background: #FFFFFF;
  margin: 14px 10px;
  border-radius: 14px;
  border: 1px solid #DCE3EC;
  padding: 20px 26px 18px;
  display: flex;
  flex-direction: column;
  min-width: 0;
  background-image: radial-gradient(#E2E8F0 0.9px, transparent 0.9px);
  background-size: 24px 24px;
}
.wb-surface { background: rgba(255,255,255,0.96); border-radius: 8px; }
.wb-header {
  display: flex; align-items: center; justify-content: space-between;
  gap: 12px; margin-bottom: 10px;
  background: rgba(255,255,255,0.96); padding-bottom: 6px;
}
.wb-h-left { display: flex; align-items: center; gap: 10px; min-width: 0; }
.wb-h-left h1 { font-size: 17px; font-weight: 800; letter-spacing: -0.02em; color: #0F172A; white-space: nowrap; }
.verify-chip {
  display: inline-flex; align-items: center; gap: 5px;
  padding: 4px 9px; border-radius: 7px;
  background: #ECFDF5; border: 1px solid #A7F3D0;
  color: #047857; font-size: 11.5px; font-weight: 700; white-space: nowrap;
}
.wb-progress-text { font-size: 13px; font-weight: 700; color: #1D4ED8; white-space: nowrap; }
.wb-progress-track { width: 100%; height: 5px; background: #E2E8F0; border-radius: 4px; overflow: hidden; margin-bottom: 14px; }
.wb-progress-fill { height: 100%; background: #1D4ED8; border-radius: 4px; }

.prompt-ko {
  font-size: 19px; font-weight: 800; line-height: 1.4;
  letter-spacing: -0.02em; color: #0F172A;
  margin-bottom: 12px;
  background: rgba(255,255,255,0.96);
}

.hint-box {
  background: #FFFBEB;
  border: 1px solid #FDE68A;
  border-left: 4px solid #D97706;
  border-radius: 10px;
  padding: 11px 15px;
}
.hint-head { display: flex; align-items: center; gap: 6px; color: #B45309; font-size: 13px; font-weight: 800; margin-bottom: 3px; }
.hint-body { font-size: 13px; line-height: 1.5; color: #1E293B; font-weight: 500; }

.action-row {
  display: flex; justify-content: space-between; align-items: center;
  margin-top: auto; padding-top: 12px;
  border-top: 1px solid #E2E8F0;
  background: rgba(255,255,255,0.96);
}
.action-left { display: flex; gap: 8px; }
.btn-secondary {
  padding: 9px 15px; border-radius: 9px;
  background: #F8FAFC; border: 1px solid #CBD5E1;
  color: #334155; font-size: 13px; font-weight: 700;
}
.btn-primary {
  padding: 10px 22px; border-radius: 9px;
  background: #1D4ED8; border: 1px solid #1D4ED8;
  color: #FFFFFF; font-size: 13.5px; font-weight: 800;
  box-shadow: 0 2px 0 #1E40AF;
}
.btn-emerald {
  padding: 9px 15px; border-radius: 9px;
  background: #ECFDF5; border: 1px solid #A7F3D0;
  color: #047857; font-size: 13px; font-weight: 700;
}
.btn-amber {
  padding: 9px 15px; border-radius: 9px;
  background: #FFFBEB; border: 1px solid #FDE68A;
  color: #B45309; font-size: 13px; font-weight: 700;
}
.btn-danger {
  padding: 9px 15px; border-radius: 9px;
  background: #FEF2F2; border: 1px solid #FECACA;
  color: #B91C1C; font-size: 13px; font-weight: 700;
}

/* RIGHT CONTEXT PANEL */
.context-panel {
  background: #FFFFFF;
  margin: 14px 14px 14px 4px;
  border-radius: 14px;
  border: 1px solid #DCE3EC;
  padding: 20px 20px 18px;
  display: flex;
  flex-direction: column;
  gap: 16px;
}
.ctx-heading {
  font-size: 13.5px; font-weight: 800; color: #0F172A;
  margin-bottom: 9px; letter-spacing: -0.01em;
  display: flex; justify-content: space-between; align-items: center;
}
.stats-grid { display: grid; grid-template-columns: 1fr 1fr; gap: 8px; }
.stat-cell {
  background: #F8FAFC; border: 1px solid #E2E8F0; border-radius: 9px;
  padding: 10px 11px; display: flex; flex-direction: column; gap: 2px;
}
.stat-num { font-size: 18px; font-weight: 800; color: #0F172A; }
.stat-lbl { font-size: 11.5px; font-weight: 600; color: #475569; }

.mastery-list { display: flex; flex-direction: column; gap: 9px; }
.m-row { display: flex; justify-content: space-between; font-size: 12.5px; font-weight: 700; margin-bottom: 4px; color: #0F172A; }
.m-pct { color: #1D4ED8; }
.m-bar { width: 100%; height: 6px; background: #E2E8F0; border-radius: 4px; overflow: hidden; }
.m-fill { height: 100%; background: #059669; border-radius: 4px; }
.m-fill.cobalt { background: #1D4ED8; }
.m-fill.amber { background: #D97706; }

.queue-list { display: flex; flex-direction: column; gap: 8px; }
.queue-item { background: #F8FAFC; border: 1px solid #E2E8F0; border-radius: 9px; padding: 9px 11px; }
.q-title { font-size: 12.5px; font-weight: 700; color: #0F172A; margin-bottom: 2px; }
.q-meta { font-size: 11.5px; color: #64748B; }

.mute-section { margin-top: auto; padding-top: 12px; border-top: 1px solid #E2E8F0; }
.mute-row { display: flex; justify-content: space-between; align-items: center; gap: 10px; }
.mute-title { font-size: 13px; font-weight: 800; color: #0F172A; }
.mute-desc { font-size: 11.5px; color: #64748B; }
.toggle-switch {
  width: 44px; height: 24px; border-radius: 12px; padding: 3px;
  background: #CBD5E1; display: flex; align-items: center; flex-shrink: 0;
}
.toggle-switch.on { background: #1D4ED8; justify-content: flex-end; }
.toggle-knob { width: 18px; height: 18px; border-radius: 50%; background: #FFFFFF; box-shadow: 0 1px 2px rgba(15,23,42,0.2); }

/* SUBJECT 1: CS */
.cs-stage-grid { display: grid; grid-template-columns: 1.05fr 0.95fr; gap: 12px; margin-bottom: 12px; }
.code-card {
  background: #0F172A; border: 1px solid #1E293B; border-radius: 11px; overflow: hidden;
}
.code-top {
  background: #1E293B; padding: 7px 12px;
  display: flex; justify-content: space-between; align-items: center;
  font-size: 11.5px; color: #CBD5E1; font-weight: 600;
}
.code-body {
  padding: 11px 12px; font-family: 'Consolas', 'Courier New', monospace;
  font-size: 12px; line-height: 1.58; color: #E2E8F0;
}
.code-line { display: flex; gap: 10px; }
.ln { color: #64748B; width: 18px; text-align: right; user-select: none; flex-shrink: 0; }
.kw { color: #60A5FA; font-weight: 700; }
.fn { color: #34D399; }
.cm { color: #94A3B8; font-style: italic; }
.num { color: #FBBF24; }
.ty { color: #7DD3FC; }

.diagram-card {
  background: #F8FAFC; border: 1px solid #CBD5E1; border-radius: 11px;
  padding: 10px 12px; display: flex; flex-direction: column; justify-content: space-between;
}
.diag-title { font-size: 12px; font-weight: 800; color: #334155; margin-bottom: 4px; }

.mcq-grid { display: grid; grid-template-columns: 1fr 1fr; gap: 10px; margin-bottom: 12px; }
.mcq-card {
  display: flex; align-items: center; gap: 11px;
  padding: 12px 14px; border-radius: 11px;
  background: #FFFFFF; border: 1.5px solid #CBD5E1;
  text-align: left;
}
.mcq-card.selected {
  background: #EFF6FF; border-color: #1D4ED8;
  box-shadow: 0 2px 0 #1D4ED8;
}
.mcq-key {
  width: 28px; height: 28px; border-radius: 7px;
  background: #F1F5F9; border: 1px solid #CBD5E1;
  display: inline-flex; align-items: center; justify-content: center;
  font-size: 13px; font-weight: 800; color: #334155; flex-shrink: 0;
}
.mcq-card.selected .mcq-key { background: #1D4ED8; border-color: #1D4ED8; color: #FFFFFF; }
.mcq-main { font-size: 14px; font-weight: 800; color: #0F172A; line-height: 1.25; }
.mcq-sub { font-size: 11.5px; color: #475569; margin-top: 2px; }

/* SUBJECT 2: PHYSICS & QUANTUM */
.q-stage-grid { display: grid; grid-template-columns: 1.06fr 0.94fr; gap: 12px; margin-bottom: 11px; }
.q-panel {
  background: #F8FAFC; border: 1px solid #CBD5E1; border-radius: 11px;
  padding: 11px 13px;
}
.q-panel-title { font-size: 12px; font-weight: 800; color: #334155; margin-bottom: 7px; display: flex; justify-content: space-between; }
.math-card {
  background: #FFFFFF; border: 1px solid #DCE3EC; border-radius: 9px;
  padding: 10px 12px; margin-bottom: 8px;
}
.math-eq {
  display: flex; align-items: center; justify-content: center; gap: 6px;
  font-size: 17px; font-weight: 700; color: #0F172A;
  font-family: 'Cambria Math', 'Georgia', 'Malgun Gothic', serif;
}
.frac { display: inline-flex; flex-direction: column; align-items: center; vertical-align: middle; font-size: 0.85em; line-height: 1.08; }
.frac .num-p { border-bottom: 1.5px solid #0F172A; padding: 0 3px; }
.frac .den-p { padding: 0 3px; }
.mat {
  display: inline-grid; grid-template-columns: auto auto; column-gap: 9px; row-gap: 2px;
  border-left: 2px solid #0F172A; border-right: 2px solid #0F172A;
  border-radius: 4px; padding: 2px 7px; font-size: 13.5px; font-weight: 700;
}
.palette-row {
  display: flex; align-items: center; gap: 7px; margin-bottom: 11px; flex-wrap: nowrap;
  background: rgba(255,255,255,0.96);
}
.sym-btn {
  padding: 6px 11px; border-radius: 7px;
  background: #F8FAFC; border: 1px solid #CBD5E1;
  font-size: 13.5px; font-weight: 700; color: #0F172A;
  font-family: 'Cambria Math', 'Georgia', 'Malgun Gothic', serif;
  box-shadow: 0 1px 0 #CBD5E1;
}
.ans-input-box {
  flex: 1; padding: 8px 13px; border-radius: 8px;
  background: #EFF6FF; border: 1.5px solid #1D4ED8;
  font-size: 14px; font-weight: 700; color: #1E3A8A;
}
.ref-formula {
  background: #F8FAFC; border: 1px solid #E2E8F0; border-radius: 9px;
  padding: 9px 11px; margin-bottom: 8px;
}
.ref-label { font-size: 11.5px; font-weight: 800; color: #475569; margin-bottom: 5px; }

/* SUBJECT 3: ENGLISH */
.dialogue-card {
  background: #F8FAFC; border: 1px solid #CBD5E1; border-radius: 11px;
  padding: 13px 15px; margin-bottom: 12px; display: flex; flex-direction: column; gap: 9px;
}
.dlg-row { display: flex; gap: 10px; align-items: flex-start; }
.dlg-avatar {
  width: 32px; height: 32px; border-radius: 8px;
  display: inline-flex; align-items: center; justify-content: center;
  font-size: 12px; font-weight: 800; flex-shrink: 0;
}
.dlg-avatar.a { background: #E2E8F0; color: #1E293B; }
.dlg-avatar.b { background: #1D4ED8; color: #FFFFFF; }
.dlg-bubble {
  flex: 1; background: #FFFFFF; border: 1px solid #DCE3EC; border-radius: 9px;
  padding: 8px 12px;
}
.dlg-bubble.target { background: #EFF6FF; border-color: #BFDBFE; }
.dlg-speaker { font-size: 11.5px; font-weight: 800; color: #475569; margin-bottom: 2px; }
.dlg-text { font-size: 14px; font-weight: 600; color: #0F172A; line-height: 1.4; }

.wave-card {
  background: #FFFFFF; border: 1.5px solid #CBD5E1; border-radius: 11px;
  padding: 12px 15px; margin-bottom: 12px;
}
.wave-top { display: flex; justify-content: space-between; align-items: center; margin-bottom: 8px; }
.wave-controls { display: flex; align-items: center; gap: 9px; }
.play-btn {
  width: 34px; height: 34px; border-radius: 50%;
  background: #1D4ED8; color: #FFFFFF;
  display: inline-flex; align-items: center; justify-content: center;
}
.speed-group { display: flex; gap: 4px; }
.spd {
  padding: 4px 8px; border-radius: 6px; font-size: 11.5px; font-weight: 700;
  border: 1px solid #CBD5E1; color: #475569; background: #F8FAFC;
}
.spd.active { background: #1D4ED8; border-color: #1D4ED8; color: #FFFFFF; }

.diff-card {
  background: #F8FAFC; border: 1px solid #CBD5E1; border-radius: 11px;
  padding: 12px 15px; margin-bottom: 12px;
}
.diff-head { display: flex; justify-content: space-between; align-items: center; margin-bottom: 8px; }
.diff-score { font-size: 13px; font-weight: 800; color: #047857; }
.diff-words { display: flex; flex-wrap: wrap; gap: 6px; margin-bottom: 9px; }
.w-ok {
  padding: 4px 8px; border-radius: 6px;
  background: #ECFDF5; border: 1px solid #A7F3D0;
  color: #065F46; font-size: 13px; font-weight: 700;
}
.w-fix {
  padding: 4px 9px; border-radius: 6px;
  background: #FFFBEB; border: 1.5px solid #D97706;
  color: #92400E; font-size: 13px; font-weight: 800;
}
.ipa-bar {
  display: flex; align-items: center; justify-content: space-between;
  background: #FFFFFF; border: 1px solid #FDE68A; border-radius: 8px;
  padding: 7px 11px; font-size: 12.5px;
}
.silent-pill {
  display: inline-flex; align-items: center; gap: 8px;
  padding: 7px 12px; border-radius: 9px;
  background: #F1F5F9; border: 1px solid #CBD5E1;
  font-size: 12px; font-weight: 700; color: #334155;
}
.mobile-mini-card {
  background: #EEF2F6; border: 1px solid #CBD5E1; border-radius: 11px;
  padding: 10px 12px;
}
.mini-btn-row { display: grid; grid-template-columns: 1fr 1fr; gap: 7px; margin-top: 7px; }
.mini-btn {
  text-align: center; padding: 9px 6px; border-radius: 8px;
  font-size: 12px; font-weight: 800;
}

/* SUBJECT 4: JAPANESE */
.jp-controls-row {
  display: flex; justify-content: space-between; align-items: center;
  margin-bottom: 10px; background: rgba(255,255,255,0.96);
}
.jp-toggle-grp { display: flex; align-items: center; gap: 8px; }
.jp-chip-btn {
  display: inline-flex; align-items: center; gap: 6px;
  padding: 6px 12px; border-radius: 8px;
  background: #EFF6FF; border: 1px solid #BFDBFE;
  color: #1D4ED8; font-size: 12.5px; font-weight: 800;
}
.jp-chip-btn.neutral { background: #F8FAFC; border-color: #CBD5E1; color: #334155; }
.answer-tray {
  min-height: 86px; padding: 13px 15px;
  background: #F8FAFC; border: 1.5px solid #CBD5E1; border-radius: 12px;
  display: flex; flex-wrap: wrap; align-items: center; gap: 10px;
  margin-bottom: 14px;
}
.slot-empty {
  width: 96px; height: 54px; border-radius: 9px;
  background: #FFFFFF; border: 1.5px dashed #CBD5E1;
}
.word-bank {
  display: flex; flex-wrap: wrap; gap: 11px; margin-bottom: 16px;
}
.word-block {
  font-size: 19px; font-weight: 700;
  padding: 15px 18px 10px; line-height: 1.45;
  display: inline-flex; align-items: flex-end; justify-content: center;
  min-height: 58px;
  background: #FFFFFF; border: 1.5px solid #CBD5E1;
  border-radius: 10px; color: #0F172A;
  box-shadow: 0 2px 0 #CBD5E1;
}
.word-block.placed {
  background: #EFF6FF; border-color: #1D4ED8;
  color: #1E3A8A; box-shadow: 0 2px 0 #1D4ED8;
}
.word-block.distractor { background: #F8FAFC; color: #334155; }
.zone-header { display: flex; justify-content: space-between; align-items: center; margin-bottom: 7px; }
.zone-title { font-size: 13px; font-weight: 800; color: #0F172A; }
.zone-sub { font-size: 12px; color: #64748B; }

.kanji-card {
  background: #F8FAFC; border: 1px solid #E2E8F0; border-radius: 10px;
  padding: 10px 12px; display: flex; gap: 12px; align-items: center;
}
.kanji-glyph {
  width: 48px; height: 48px; border-radius: 9px;
  background: #FFFFFF; border: 1.5px solid #1D4ED8;
  color: #0F172A; font-size: 26px; font-weight: 800;
  display: inline-flex; align-items: center; justify-content: center;
  flex-shrink: 0; font-family: 'Yu Gothic UI', 'Meiryo', sans-serif;
}
.kanji-meta { min-width: 0; }
.kanji-top { display: flex; align-items: center; gap: 6px; margin-bottom: 2px; }
.kanji-meaning { font-size: 13px; font-weight: 800; color: #0F172A; }
.jlpt-tag {
  font-size: 11px; font-weight: 800; padding: 1px 6px; border-radius: 4px;
  background: #EFF6FF; color: #1D4ED8; border: 1px solid #BFDBFE;
}
.kanji-read { font-size: 11.5px; color: #475569; line-height: 1.35; }
.ex-card {
  background: #FFFFFF; border: 1px solid #DCE3EC; border-radius: 9px;
  padding: 9px 11px;
}
.ex-jp { font-size: 15px; font-weight: 700; color: #0F172A; margin-bottom: 2px; }
.ex-ko { font-size: 12px; color: #475569; }
"""


def nav_rail(footer_note: str) -> str:
    items = [
        ("home", "홈 · 미션", True),
        ("book", "교재 · AI", False),
        ("review", "오답 복습장", False),
        ("stats", "팩폭 통계", False),
        ("settings", "설정 · Wi-Fi", False),
    ]
    links = "\n".join(
        f'<a class="nav-item{" active" if act else ""}" href="#">{ICONS[k]}<span>{lbl}</span></a>'
        for k, lbl, act in items
    )
    return f"""
    <aside class="nav-rail">
      <div class="nordic-brand">
        <span class="lab-mark">H</span>
        <div>
          <div class="brand-name">Hard Study</div>
          <div class="brand-sub">Physics Lab UI</div>
        </div>
      </div>
      <nav class="nav-list">{links}</nav>
      <div class="rail-footer">
        <div class="device-sync"><span class="sync-dot"></span><span>PC · 모바일 로컬 동기화됨</span></div>
        <div class="rail-note">{footer_note}</div>
      </div>
    </aside>
    """


def mute_block(desc: str = "PC 알림 · 퀴즈 잠금 일시 정지") -> str:
    return f"""
    <section class="mute-section">
      <div class="mute-row">
        <div>
          <div class="mute-title">1시간 무음 모드</div>
          <div class="mute-desc">{desc}</div>
        </div>
        <div class="toggle-switch"><span class="toggle-knob"></span></div>
      </div>
    </section>
    """


def build_cs() -> str:
    return f"""
    <div class="app-shell">
      {nav_rail("CS 특화 · 코드 & 아키텍처")}
      <main class="workbench">
        <header class="wb-header">
          <div class="wb-h-left">
            <h1>컴퓨터공학 · 운영체제 메모리</h1>
            <span class="verify-chip">{ICONS["check"]} 교차 검증 · 출처 3곳 (Wikipedia EN · KO · Wikidata)</span>
          </div>
          <span class="wb-progress-text">오늘 미션 3 / 10</span>
        </header>
        <div class="wb-progress-track"><div class="wb-progress-fill" style="width:30%;"></div></div>

        <h2 class="prompt-ko">아래 TLB 조회 코드에서 TLB 히트율 α = 90%, TLB 접근 10 ns, 메인 메모리 접근 100 ns일 때 유효 접근 시간(EAT)과 미스 시 메모리 접근 횟수는?</h2>

        <div class="cs-stage-grid">
          <div class="code-card">
            <div class="code-top">
              <span>mmu_translate.c — Virtual Address Lookup</span>
              <span style="color:#60A5FA;">C11</span>
            </div>
            <div class="code-body">
              <div class="code-line"><span class="ln">1</span><span><span class="ty">uint32_t</span> <span class="fn">translate_addr</span>(<span class="ty">uint32_t</span> vaddr) {{</span></div>
              <div class="code-line"><span class="ln">2</span><span>  <span class="ty">uint32_t</span> vpn = vaddr &gt;&gt; <span class="num">12</span>; <span class="cm">// 4KB page</span></span></div>
              <div class="code-line"><span class="ln">3</span><span>  <span class="ty">uint32_t</span> off = vaddr &amp; <span class="num">0xFFF</span>;</span></div>
              <div class="code-line"><span class="ln">4</span><span>  <span class="kw">if</span> (<span class="fn">tlb_lookup</span>(vpn, &amp;pfn)) <span class="cm">// 10 ns</span></span></div>
              <div class="code-line"><span class="ln">5</span><span>    <span class="kw">return</span> (pfn &lt;&lt; <span class="num">12</span>) | off; <span class="cm">// Hit: 1x mem</span></span></div>
              <div class="code-line"><span class="ln">6</span><span>  pfn = <span class="fn">page_table_read</span>(vpn); <span class="cm">// +100 ns</span></span></div>
              <div class="code-line"><span class="ln">7</span><span>  <span class="fn">tlb_insert</span>(vpn, pfn);</span></div>
              <div class="code-line"><span class="ln">8</span><span>  <span class="kw">return</span> (pfn &lt;&lt; <span class="num">12</span>) | off; <span class="cm">// Miss: 2x mem</span></span></div>
              <div class="code-line"><span class="ln">9</span><span>}}</span></div>
            </div>
          </div>

          <div class="diagram-card">
            <div class="diag-title">주소 변환 경로 &amp; 메모리 접근 다이어그램</div>
            <svg width="100%" height="188" viewBox="0 0 380 188" xmlns="http://www.w3.org/2000/svg">
              <defs>
                <marker id="arrB" markerWidth="7" markerHeight="7" refX="6" refY="3.5" orient="auto"><path d="M0,0 L7,3.5 L0,7 z" fill="#1D4ED8"/></marker>
                <marker id="arrG" markerWidth="7" markerHeight="7" refX="6" refY="3.5" orient="auto"><path d="M0,0 L7,3.5 L0,7 z" fill="#059669"/></marker>
                <marker id="arrA" markerWidth="7" markerHeight="7" refX="6" refY="3.5" orient="auto"><path d="M0,0 L7,3.5 L0,7 z" fill="#D97706"/></marker>
              </defs>
              <!-- Virtual Address -->
              <rect x="8" y="66" width="84" height="44" rx="7" fill="#FFFFFF" stroke="#0F172A" stroke-width="1.5"/>
              <text x="50" y="84" text-anchor="middle" font-size="11" font-weight="700" fill="#0F172A">가상 주소</text>
              <text x="50" y="100" text-anchor="middle" font-size="10" fill="#475569">VPN | Offset</text>
              <!-- TLB -->
              <rect x="120" y="62" width="76" height="52" rx="7" fill="#EFF6FF" stroke="#1D4ED8" stroke-width="1.8"/>
              <text x="158" y="83" text-anchor="middle" font-size="12" font-weight="800" fill="#1D4ED8">TLB</text>
              <text x="158" y="100" text-anchor="middle" font-size="10" fill="#1E3A8A">조회 10 ns</text>
              <line x1="92" y1="88" x2="118" y2="88" stroke="#1D4ED8" stroke-width="1.8" marker-end="url(#arrB)"/>
              <!-- HIT path -->
              <path d="M196 76 L246 40 L264 40" fill="none" stroke="#059669" stroke-width="1.8" marker-end="url(#arrG)"/>
              <text x="220" y="42" text-anchor="middle" font-size="10" font-weight="800" fill="#047857">HIT 90%</text>
              <rect x="266" y="16" width="106" height="48" rx="7" fill="#ECFDF5" stroke="#059669" stroke-width="1.5"/>
              <text x="319" y="36" text-anchor="middle" font-size="11" font-weight="800" fill="#065F46">물리 프레임</text>
              <text x="319" y="52" text-anchor="middle" font-size="10" fill="#047857">10 + 100 = 110 ns</text>
              <!-- MISS path -->
              <path d="M196 100 L246 136 L264 136" fill="none" stroke="#D97706" stroke-width="1.8" marker-end="url(#arrA)"/>
              <text x="220" y="139" text-anchor="middle" font-size="10" font-weight="800" fill="#B45309">MISS 10%</text>
              <rect x="266" y="112" width="106" height="52" rx="7" fill="#FFFBEB" stroke="#D97706" stroke-width="1.5"/>
              <text x="319" y="132" text-anchor="middle" font-size="11" font-weight="800" fill="#92400E">페이지 테이블</text>
              <text x="319" y="147" text-anchor="middle" font-size="10" fill="#B45309">+ 실제 메모리</text>
              <text x="319" y="159" text-anchor="middle" font-size="9.5" fill="#92400E">총 210 ns (2회)</text>
              <!-- Complexity footer -->
              <rect x="8" y="154" width="188" height="24" rx="5" fill="#FFFFFF" stroke="#E2E8F0"/>
              <text x="102" y="170" text-anchor="middle" font-size="10.5" font-weight="700" fill="#334155">평균 조회 시간: O(1) · α=0.90</text>
            </svg>
          </div>
        </div>

        <div class="mcq-grid">
          <button class="mcq-card">
            <span class="mcq-key">1</span>
            <div>
              <div class="mcq-main">110 ns · 미스 시 1회 접근</div>
              <div class="mcq-sub">TLB 미스 패널티 미반영 추정</div>
            </div>
          </button>
          <button class="mcq-card selected">
            <span class="mcq-key">2</span>
            <div>
              <div class="mcq-main">120 ns · 미스 시 2회 접근</div>
              <div class="mcq-sub">0.9×110 + 0.1×210 = 120 ns</div>
            </div>
          </button>
          <button class="mcq-card">
            <span class="mcq-key">3</span>
            <div>
              <div class="mcq-main">130 ns · 미스 시 3회 접근</div>
              <div class="mcq-sub">2단계 페이지 테이블 가정 시</div>
            </div>
          </button>
          <button class="mcq-card">
            <span class="mcq-key">4</span>
            <div>
              <div class="mcq-main">200 ns · 미스 시 2회 접근</div>
              <div class="mcq-sub">히트율 α=0% 최악 케이스</div>
            </div>
          </button>
        </div>

        <section class="hint-box">
          <div class="hint-head">{ICONS["bulb"]} 힌트</div>
          <p class="hint-body">EAT = α(t_TLB + t_mem) + (1 − α)(t_TLB + 2·t_mem) 공식을 떠올려 보세요. TLB 미스 시 페이지 테이블 조회 후 실제 프레임 접근이 한 번 더 필요합니다.</p>
        </section>

        <div class="action-row">
          <div class="action-left">
            <button class="btn-secondary">힌트 접기</button>
            <button class="btn-secondary">건너뛰기</button>
          </div>
          <button class="btn-primary">정답 확인하기 (Enter)</button>
        </div>
      </main>

      <aside class="context-panel">
        <section>
          <h3 class="ctx-heading">오늘 학습 현황</h3>
          <div class="stats-grid">
            <div class="stat-cell"><span class="stat-num">14일</span><span class="stat-lbl">연속 학습</span></div>
            <div class="stat-cell"><span class="stat-num">28문제</span><span class="stat-lbl">오늘 완료</span></div>
            <div class="stat-cell"><span class="stat-num">86%</span><span class="stat-lbl">CS 정답률</span></div>
            <div class="stat-cell"><span class="stat-num">42분</span><span class="stat-lbl">집중 시간</span></div>
          </div>
        </section>
        <section>
          <h3 class="ctx-heading">CS 핵심 영역 숙련도</h3>
          <div class="mastery-list">
            <div><div class="m-row"><span>운영체제 (OS)</span><span class="m-pct">78%</span></div><div class="m-bar"><div class="m-fill cobalt" style="width:78%;"></div></div></div>
            <div><div class="m-row"><span>알고리즘 · 복잡도</span><span class="m-pct">84%</span></div><div class="m-bar"><div class="m-fill" style="width:84%;"></div></div></div>
            <div><div class="m-row"><span>네트워크 (TCP/HTTP)</span><span class="m-pct">71%</span></div><div class="m-bar"><div class="m-fill cobalt" style="width:71%;"></div></div></div>
            <div><div class="m-row"><span>데이터베이스</span><span class="m-pct">80%</span></div><div class="m-bar"><div class="m-fill" style="width:80%;"></div></div></div>
          </div>
        </section>
        <section>
          <h3 class="ctx-heading">다음 CS 오답 복습 대기열</h3>
          <div class="queue-list">
            <div class="queue-item"><div class="q-title">B+Tree 리프 분할 시간 복잡도</div><div class="q-meta">데이터베이스 · 2회 오답</div></div>
            <div class="queue-item"><div class="q-title">TCP 3-Way Handshake SYN/ACK</div><div class="q-meta">네트워크 · 오늘 복습 예정</div></div>
            <div class="queue-item"><div class="q-title">멀티코어 캐시 MESI 상태 전이</div><div class="q-meta">컴퓨터구조 · 12분 전 오답</div></div>
          </div>
        </section>
        {mute_block()}
      </aside>
    </div>
    """


def build_physics_quantum() -> str:
    return f"""
    <div class="app-shell">
      {nav_rail("물리 · 양자회로 유도 워크벤치")}
      <main class="workbench">
        <header class="wb-header">
          <div class="wb-h-left">
            <h1>물리학 · 양자컴퓨팅 (벨 상태)</h1>
            <span class="verify-chip">{ICONS["check"]} 교차 검증 · 출처 3곳 (Qiskit · OpenStax · Wiki EN)</span>
          </div>
          <span class="wb-progress-text">오늘 미션 2 / 8</span>
        </header>
        <div class="wb-progress-track"><div class="wb-progress-fill" style="width:25%;"></div></div>

        <h2 class="prompt-ko">초기 상태 |00⟩에 하다마드(H)와 CNOT 게이트를 순서대로 적용한 뒤 두 큐비트를 측정할 때, 최종 얽힘 상태벡터와 |10⟩ 관측 확률은?</h2>

        <div class="q-stage-grid">
          <div class="q-panel">
            <div class="q-panel-title">
              <span>양자 회로도 (Bell State Circuit)</span>
              <span style="color:#1D4ED8;">2-Qubit Entanglement</span>
            </div>
            <svg width="100%" height="118" viewBox="0 0 410 118" xmlns="http://www.w3.org/2000/svg">
              <!-- wires -->
              <line x1="68" y1="36" x2="365" y2="36" stroke="#334155" stroke-width="2"/>
              <line x1="68" y1="84" x2="365" y2="84" stroke="#334155" stroke-width="2"/>
              <!-- labels -->
              <text x="12" y="41" font-size="13" font-weight="700" fill="#0F172A">q₀: |0⟩</text>
              <text x="12" y="89" font-size="13" font-weight="700" fill="#0F172A">q₁: |0⟩</text>
              <!-- H gate -->
              <rect x="118" y="16" width="44" height="40" rx="7" fill="#EFF6FF" stroke="#1D4ED8" stroke-width="2"/>
              <text x="140" y="42" text-anchor="middle" font-size="17" font-weight="800" fill="#1D4ED8">H</text>
              <!-- CNOT -->
              <line x1="230" y1="36" x2="230" y2="98" stroke="#0F172A" stroke-width="2.2"/>
              <circle cx="230" cy="36" r="6" fill="#0F172A"/>
              <circle cx="230" cy="84" r="14" fill="#FFFFFF" stroke="#0F172A" stroke-width="2"/>
              <line x1="216" y1="84" x2="244" y2="84" stroke="#0F172A" stroke-width="2"/>
              <!-- Measure boxes -->
              <rect x="304" y="16" width="48" height="40" rx="6" fill="#ECFDF5" stroke="#059669" stroke-width="1.8"/>
              <path d="M314 44 A14 14 0 0 1 342 44" fill="none" stroke="#047857" stroke-width="1.8"/>
              <line x1="328" y1="44" x2="338" y2="27" stroke="#047857" stroke-width="1.8"/>
              <rect x="304" y="64" width="48" height="40" rx="6" fill="#ECFDF5" stroke="#059669" stroke-width="1.8"/>
              <path d="M314 92 A14 14 0 0 1 342 92" fill="none" stroke="#047857" stroke-width="1.8"/>
              <line x1="328" y1="92" x2="338" y2="75" stroke="#047857" stroke-width="1.8"/>
            </svg>

            <div class="q-panel-title" style="margin-top:6px;">
              <span>측정 확률 분포 (1,024 Shots 이론값)</span>
              <span style="color:#059669;">ΣP = 100%</span>
            </div>
            <svg width="100%" height="96" viewBox="0 0 410 96" xmlns="http://www.w3.org/2000/svg">
              <line x1="24" y1="70" x2="394" y2="70" stroke="#CBD5E1" stroke-width="1.5"/>
              <!-- 00 -->
              <rect x="46" y="18" width="54" height="52" rx="4" fill="#1D4ED8"/>
              <text x="73" y="13" text-anchor="middle" font-size="11.5" font-weight="800" fill="#1D4ED8">50%</text>
              <text x="73" y="88" text-anchor="middle" font-size="12" font-weight="700" fill="#0F172A">|00⟩</text>
              <!-- 01 -->
              <rect x="136" y="68" width="54" height="2" fill="#CBD5E1"/>
              <text x="163" y="61" text-anchor="middle" font-size="11" font-weight="700" fill="#64748B">0%</text>
              <text x="163" y="88" text-anchor="middle" font-size="12" font-weight="700" fill="#64748B">|01⟩</text>
              <!-- 10 -->
              <rect x="226" y="68" width="54" height="2" fill="#CBD5E1"/>
              <text x="253" y="61" text-anchor="middle" font-size="11" font-weight="700" fill="#64748B">0%</text>
              <text x="253" y="88" text-anchor="middle" font-size="12" font-weight="700" fill="#64748B">|10⟩</text>
              <!-- 11 -->
              <rect x="316" y="18" width="54" height="52" rx="4" fill="#1D4ED8"/>
              <text x="343" y="13" text-anchor="middle" font-size="11.5" font-weight="800" fill="#1D4ED8">50%</text>
              <text x="343" y="88" text-anchor="middle" font-size="12" font-weight="700" fill="#0F172A">|11⟩</text>
            </svg>
          </div>

          <div class="q-panel" style="display:flex; flex-direction:column; justify-content:space-between;">
            <div>
              <div class="q-panel-title"><span>유니터리 전개 &amp; 디랙 표기</span><span>Dirac</span></div>
              <div class="math-card">
                <div class="math-eq" style="font-size:15.5px;">
                  <span>|Φ⁺⟩ = U<sub>CNOT</sub>(H ⊗ I)|00⟩ =</span>
                  <span class="frac"><span class="num-p">|00⟩ + |11⟩</span><span class="den-p">√2</span></span>
                </div>
              </div>
              <div class="math-card" style="display:flex; align-items:center; justify-content:space-between; gap:8px;">
                <div style="font-size:13.5px; font-weight:700; color:#0F172A;">
                  <span>H = </span>
                  <span class="frac"><span class="num-p">1</span><span class="den-p">√2</span></span>
                  <span class="mat"><span>1</span><span>1</span><span>1</span><span>−1</span></span>
                </div>
                <svg width="92" height="92" viewBox="0 0 92 92" xmlns="http://www.w3.org/2000/svg">
                  <circle cx="46" cy="46" r="34" fill="#F8FAFC" stroke="#94A3B8" stroke-width="1.3"/>
                  <ellipse cx="46" cy="46" rx="34" ry="10" fill="none" stroke="#94A3B8" stroke-dasharray="3,2"/>
                  <line x1="46" y1="8" x2="46" y2="84" stroke="#CBD5E1" stroke-width="1"/>
                  <line x1="46" y1="46" x2="72" y2="52" stroke="#1D4ED8" stroke-width="2.2"/>
                  <circle cx="72" cy="52" r="3.5" fill="#1D4ED8"/>
                  <text x="46" y="7" text-anchor="middle" font-size="9" font-weight="700" fill="#475569">|0⟩</text>
                  <text x="46" y="90" text-anchor="middle" font-size="9" font-weight="700" fill="#475569">|1⟩</text>
                  <text x="79" y="55" font-size="9.5" font-weight="800" fill="#1D4ED8">|+⟩</text>
                </svg>
              </div>
            </div>
            <div style="font-size:11.5px; color:#475569; line-height:1.4; background:#FFFFFF; border:1px solid #E2E8F0; border-radius:8px; padding:7px 10px;">
              <strong>미니 블로흐 구 (q₀):</strong> H 게이트 직후 |+⟩ 중첩 상태에 도달하며, CNOT 이후 q₀·q₁은 분리 불가능한 최대 얽힘 상태가 됩니다.
            </div>
          </div>
        </div>

        <div class="palette-row">
          <button class="sym-btn">|0⟩</button>
          <button class="sym-btn">|1⟩</button>
          <button class="sym-btn">|ψ⟩</button>
          <button class="sym-btn">⊗</button>
          <button class="sym-btn">1/√2</button>
          <button class="sym-btn">ħ</button>
          <div class="ans-input-box">내 유도식: |Φ⁺⟩ = (|00⟩ + |11⟩) / √2 ,  P(|10⟩) = 0%</div>
        </div>

        <section class="hint-box" style="margin-bottom:10px;">
          <div class="hint-head">{ICONS["bulb"]} 1단계 유도 힌트</div>
          <p class="hint-body">먼저 q₀에 H 게이트를 적용해 (|00⟩ + |10⟩) / √2 중첩 상태를 만든 뒤, 제어 비트 q₀ = 1일 때만 타깃 q₁을 반전시키는 CNOT을 적용하세요.</p>
        </section>

        <div class="action-row">
          <div class="action-left">
            <button class="btn-secondary">손풀이 대조용 유도 과정 펼치기</button>
          </div>
          <div style="display:flex; gap:8px;">
            <button class="btn-danger">틀림</button>
            <button class="btn-amber">애매함</button>
            <button class="btn-emerald">맞음</button>
          </div>
        </div>
      </main>

      <aside class="context-panel">
        <section>
          <h3 class="ctx-heading">물리 · 양자 공식 레퍼런스 시트</h3>
          <div class="ref-formula">
            <div class="ref-label">하다마드 (H) &amp; 파울리-X 게이트</div>
            <div style="display:flex; justify-content:space-between; align-items:center; font-size:13px; font-weight:700;">
              <span>H=<span class="frac"><span class="num-p">1</span><span class="den-p">√2</span></span><span class="mat"><span>1</span><span>1</span><span>1</span><span>−1</span></span></span>
              <span>X=<span class="mat"><span>0</span><span>1</span><span>1</span><span>0</span></span></span>
            </div>
          </div>
          <div class="ref-formula">
            <div class="ref-label">파울리-Z &amp; 환산 플랑크 상수</div>
            <div style="display:flex; justify-content:space-between; align-items:center; font-size:13px; font-weight:700;">
              <span>Z=<span class="mat"><span>1</span><span>0</span><span>0</span><span>−1</span></span></span>
              <span>ħ ≈ 1.055×10⁻³⁴ J·s</span>
            </div>
          </div>
          <div class="ref-formula">
            <div class="ref-label">CNOT 진리표 (|control, target⟩)</div>
            <div style="font-size:12px; color:#334155; display:grid; grid-template-columns:1fr 1fr; gap:3px; font-weight:600;">
              <span>|00⟩ → |00⟩</span><span>|10⟩ → |11⟩</span>
              <span>|01⟩ → |01⟩</span><span>|11⟩ → |10⟩</span>
            </div>
          </div>
        </section>
        <section>
          <h3 class="ctx-heading">다음 양자 · 물리 복습 대기열</h3>
          <div class="queue-list">
            <div class="queue-item"><div class="q-title">위상 킥백 (Phase Kickback)</div><div class="q-meta">양자 알고리즘 · 2회 오답</div></div>
            <div class="queue-item"><div class="q-title">맥스웰 패러데이 법칙 부호</div><div class="q-meta">전자기학 · 어제 복습 지연</div></div>
            <div class="queue-item"><div class="q-title">시간 의존 슈뢰딩거 방정식</div><div class="q-meta">양자역학 · 내일 예정</div></div>
          </div>
        </section>
        <section style="margin-top:auto;">
          <div style="font-size:11.5px; color:#047857; background:#ECFDF5; border:1px solid #A7F3D0; border-radius:9px; padding:8px 10px; font-weight:700;">
            검증 출처: Qiskit Textbook · OpenStax · Wikipedia EN
          </div>
        </section>
      </aside>
    </div>
    """


def build_english() -> str:
    # Build crisp SVG waveform bars
    heights = [12, 22, 34, 18, 40, 28, 16, 44, 38, 24, 32, 46, 20, 14, 36, 42, 28, 18, 30, 38, 22, 16, 40, 34, 20, 12, 28, 36, 24, 16, 30, 22, 14, 26, 18, 12]
    bars = []
    for i, h in enumerate(heights):
        x = 12 + i * 19
        y = 30 - h / 2
        color = "#1D4ED8" if i < 21 else "#CBD5E1"
        bars.append(f'<rect x="{x}" y="{y:.1f}" width="10" height="{h}" rx="3" fill="{color}"/>')
    bars_svg = "\n".join(bars)

    return f"""
    <div class="app-shell">
      {nav_rail("영어 4스킬 · 듣기 & 스피킹")}
      <main class="workbench">
        <header class="wb-header">
          <div class="wb-h-left">
            <h1>영어 · 듣기 &amp; 섀도잉 스피킹</h1>
            <span class="verify-chip">{ICONS["check"]} 교차 검증 · 출처 3곳 (Free Dictionary · Wiktionary · Tatoeba)</span>
          </div>
          <span class="wb-progress-text">오늘 미션 5 / 12</span>
        </header>
        <div class="wb-progress-track"><div class="wb-progress-fill" style="width:42%;"></div></div>

        <h2 class="prompt-ko">GitHub 오픈소스 PR 리뷰 클립을 듣고, 아래 답변 문장을 자연스러운 강세로 따라 말해 보세요.</h2>

        <div class="dialogue-card">
          <div class="dlg-row">
            <span class="dlg-avatar a">MN</span>
            <div class="dlg-bubble">
              <div class="dlg-speaker">Mina · Maintainer (실전 PR 리뷰 상황)</div>
              <div class="dlg-text">“Could you drop the <strong>repro steps</strong> in the PR description before we <strong>ship it</strong>?”</div>
            </div>
          </div>
          <div class="dlg-row">
            <span class="dlg-avatar b">ME</span>
            <div class="dlg-bubble target">
              <div class="dlg-speaker" style="color:#1D4ED8;">내 발화 문장 (Shadowing Target)</div>
              <div class="dlg-text">“Sure, I will also check the stream <strong>archive</strong> for that <strong>edge case</strong> tonight.”</div>
            </div>
          </div>
        </div>

        <div class="wave-card">
          <div class="wave-top">
            <div class="wave-controls">
              <button class="play-btn" aria-label="재생">{ICONS["volume"]}</button>
              <div>
                <div style="font-size:13px; font-weight:800; color:#0F172A;">원어민 클립 파형 (00:02.4 / 00:04.1)</div>
                <div style="font-size:11.5px; color:#64748B;">강세 구간: <strong>archive</strong> · <strong>edge case</strong></div>
              </div>
            </div>
            <div class="speed-group">
              <span class="spd">0.8x</span>
              <span class="spd active">1.0x</span>
              <span class="spd">1.2x</span>
              <span class="spd">구간 반복</span>
            </div>
          </div>
          <svg width="100%" height="60" viewBox="0 0 700 60" xmlns="http://www.w3.org/2000/svg">
            {bars_svg}
            <line x1="406" y1="2" x2="406" y2="58" stroke="#0F172A" stroke-width="2"/>
            <circle cx="406" cy="4" r="3.5" fill="#0F172A"/>
          </svg>
        </div>

        <div class="diff-card">
          <div class="diff-head">
            <span style="font-size:13px; font-weight:800; color:#0F172A;">실시간 발음 · 단어 대조 결과 (Word-by-Word Diff)</span>
            <span class="diff-score">발음 유사도 92% · 우수</span>
          </div>
          <div class="diff-words">
            <span class="w-ok">Sure,</span>
            <span class="w-ok">I</span>
            <span class="w-ok">will</span>
            <span class="w-ok">also</span>
            <span class="w-ok">check</span>
            <span class="w-ok">the</span>
            <span class="w-ok">stream</span>
            <span class="w-fix">archive</span>
            <span class="w-ok">for</span>
            <span class="w-ok">that</span>
            <span class="w-ok">edge</span>
            <span class="w-ok">case</span>
            <span class="w-ok">tonight.</span>
          </div>
          <div class="ipa-bar">
            <span>강세 교정 필요: <strong style="color:#B45309;">archive</strong></span>
            <span>표준 발음 <strong style="color:#047857;">/ˈɑːr.kaɪv/</strong> · 내 발음 <strong style="color:#B45309;">/əˈkaɪv/</strong> (첫 음절 강세)</span>
          </div>
        </div>

        <section class="hint-box">
          <div class="hint-head">{ICONS["bulb"]} 힌트</div>
          <p class="hint-body">‘archive’는 명사로 쓰일 때 첫 음절 /ˈɑːr/에 강세를 둡니다. ‘edge case’는 경계 조건에서 발생하는 예외 버그를 뜻합니다.</p>
        </section>

        <div class="action-row">
          <div class="silent-pill">
            <span>지금은 말 못 해 (1시간 무음)</span>
            <span class="toggle-switch" style="width:36px; height:20px;"><span class="toggle-knob" style="width:14px; height:14px;"></span></span>
          </div>
          <div style="display:flex; gap:8px;">
            <button class="btn-secondary">다시 녹음</button>
            <button class="btn-primary">다음 클립으로</button>
          </div>
        </div>
      </main>

      <aside class="context-panel">
        <section>
          <h3 class="ctx-heading">핵심 숙어 · 콜로케이션 해부</h3>
          <div class="queue-list">
            <div class="queue-item"><div class="q-title">repro steps</div><div class="q-meta">버그 재현 단계 (reproduction steps)</div></div>
            <div class="queue-item"><div class="q-title">ship it</div><div class="q-meta">기능·PR을 배포·머지하다</div></div>
            <div class="queue-item"><div class="q-title">edge case</div><div class="q-meta">극단·경계 입력값 상황</div></div>
          </div>
        </section>
        <section>
          <h3 class="ctx-heading">영어 4스킬 밸런스</h3>
          <div class="mastery-list">
            <div><div class="m-row"><span>Listening (듣기)</span><span class="m-pct">82%</span></div><div class="m-bar"><div class="m-fill cobalt" style="width:82%;"></div></div></div>
            <div><div class="m-row"><span>Speaking (발화)</span><span class="m-pct" style="color:#D97706;">74%</span></div><div class="m-bar"><div class="m-fill amber" style="width:74%;"></div></div></div>
            <div><div class="m-row"><span>Reading (독해)</span><span class="m-pct">86%</span></div><div class="m-bar"><div class="m-fill" style="width:86%;"></div></div></div>
            <div><div class="m-row"><span>Writing (작문)</span><span class="m-pct">69%</span></div><div class="m-bar"><div class="m-fill cobalt" style="width:69%;"></div></div></div>
          </div>
        </section>
        <section style="margin-top:auto;">
          <h3 class="ctx-heading">모바일 대형 버튼 미리보기</h3>
          <div class="mobile-mini-card">
            <div style="font-size:12px; font-weight:800; color:#0F172A;">“check the stream archive”</div>
            <div style="font-size:11px; color:#475569; margin-top:2px;">큰 엄지 버튼으로 이동 중에도 듣기/녹음</div>
            <div class="mini-btn-row">
              <div class="mini-btn" style="background:#FFFFFF; border:1px solid #CBD5E1; color:#0F172A;">🔊 다시 듣기</div>
              <div class="mini-btn" style="background:#1D4ED8; color:#FFFFFF;">🎤 발음 녹음</div>
            </div>
          </div>
        </section>
      </aside>
    </div>
    """


def build_japanese() -> str:
    return f"""
    <div class="app-shell">
      {nav_rail("일본어 · 루비 & 한자 해부")}
      <main class="workbench">
        <header class="wb-header">
          <div class="wb-h-left">
            <h1>일본어 · 문장 조립 &amp; 한자 해부</h1>
            <span class="verify-chip">{ICONS["check"]} 교차 검증 · 출처 3곳 (Jisho · Wiktionary JA · Tatoeba)</span>
          </div>
          <span class="wb-progress-text">오늘 미션 4 / 12</span>
        </header>
        <div class="wb-progress-track"><div class="wb-progress-fill" style="width:34%;"></div></div>

        <div class="jp-controls-row">
          <span style="font-size:13px; font-weight:600; color:#475569;">다음 한국어 문장을 자연스러운 일본어 구어체로 조립하세요</span>
          <div class="jp-toggle-grp">
            <button class="jp-chip-btn">한자 후리가나 ON</button>
            <button class="jp-chip-btn neutral">{ICONS["volume"]} 음성 듣기</button>
          </div>
        </div>

        <h2 class="prompt-ko" style="font-size:27px; margin-bottom:16px;">“수주생산 아크릴 스탠드 예약 마감이 내일까지야!”</h2>

        <div class="zone-header">
          <span class="zone-title">조립 영역</span>
          <span class="zone-sub">3 / 5 블록 배치됨</span>
        </div>
        <div class="answer-tray">
          <button class="word-block placed" lang="ja"><ruby>受注<rt>じゅちゅう</rt></ruby><ruby>生産<rt>せいさん</rt></ruby>の</button>
          <button class="word-block placed" lang="ja">アクリルスタンド</button>
          <button class="word-block placed" lang="ja"><ruby>予約<rt>よやく</rt></ruby><ruby>締切<rt>しめきり</rt></ruby>が</button>
          <div class="slot-empty"></div>
          <div class="slot-empty"></div>
        </div>

        <div class="zone-header">
          <span class="zone-title">단어 블록</span>
          <span class="zone-sub">클릭하거나 숫자키 1–4로 배치 · 오답 블록 2개 포함</span>
        </div>
        <div class="word-bank">
          <button class="word-block" lang="ja"><ruby>明日<rt>あした</rt></ruby>まで</button>
          <button class="word-block" lang="ja">だよ！</button>
          <button class="word-block distractor" lang="ja"><ruby>先着<rt>せんちゃく</rt></ruby><ruby>順<rt>じゅん</rt></ruby></button>
          <button class="word-block distractor" lang="ja"><ruby>配信<rt>はいしん</rt></ruby></button>
        </div>

        <section class="hint-box" style="margin-bottom:14px;">
          <div class="hint-head">{ICONS["bulb"]} 힌트</div>
          <p class="hint-body">기한 ‘~까지’를 뜻하는 「まで」 뒤에 친근한 구어 종결 「だよ！」를 붙여 보세요. ‘주문 제작(受注生産)’과 ‘선착순(先着順)’을 혼동하지 않도록 주의하세요.</p>
        </section>

        <div class="action-row">
          <div class="action-left">
            <button class="btn-secondary">블록 초기화</button>
            <button class="btn-secondary">건너뛰기</button>
          </div>
          <button class="btn-primary">정답 확인하기</button>
        </div>
      </main>

      <aside class="context-panel">
        <section>
          <h3 class="ctx-heading">한자 해부 인스펙터</h3>
          <div class="queue-list">
            <div class="kanji-card">
              <span class="kanji-glyph">受</span>
              <div class="kanji-meta">
                <div class="kanji-top"><span class="kanji-meaning">받을 수</span><span class="jlpt-tag">N3</span></div>
                <div class="kanji-read">음독: ジュ · 훈독: う.ける<br/>주문이나 요청을 접수하다</div>
              </div>
            </div>
            <div class="kanji-card">
              <span class="kanji-glyph">注</span>
              <div class="kanji-meta">
                <div class="kanji-top"><span class="kanji-meaning">부을 주</span><span class="jlpt-tag">N3</span></div>
                <div class="kanji-read">음독: チュウ · 훈독: そそ.ぐ<br/>주문(注文), 주의(注意)에 자주 쓰임</div>
              </div>
            </div>
            <div class="kanji-card">
              <span class="kanji-glyph">締</span>
              <div class="kanji-meta">
                <div class="kanji-top"><span class="kanji-meaning">맺을 체</span><span class="jlpt-tag">N2</span></div>
                <div class="kanji-read">음독: テイ · 훈독: し.める<br/>기한을 조여 마감하다 (締切)</div>
              </div>
            </div>
          </div>
        </section>
        <section>
          <h3 class="ctx-heading">관련 실전 서브컬처 예문</h3>
          <div class="queue-list">
            <div class="ex-card">
              <div class="ex-jp" lang="ja"><ruby>通販<rt>つうはん</rt></ruby>の<ruby>締切<rt>しめきり</rt></ruby></div>
              <div class="ex-ko">굿즈 통판 예약 마감</div>
            </div>
            <div class="ex-card">
              <div class="ex-jp" lang="ja"><ruby>切<rt>き</rt></ruby>り<ruby>抜<rt>ぬ</rt></ruby>き<ruby>配信<rt>はいしん</rt></ruby></div>
              <div class="ex-ko">키리누키 방송 클립</div>
            </div>
          </div>
        </section>
        {mute_block()}
      </aside>
    </div>
    """


PAGES = [
    ("sample_1_cs", "01 · 컴퓨터공학 (CS) 특화 문제 UI", build_cs),
    ("sample_2_physics_quantum", "02 · 물리학 · 양자컴퓨팅 특화 문제 UI", build_physics_quantum),
    ("sample_3_english", "03 · 영어 4스킬 듣기·스피킹 특화 UI", build_english),
    ("sample_4_japanese", "04 · 일본어 한자 루비·문장 조립 특화 UI", build_japanese),
]


def main():
    for name, title, builder in PAGES:
        html = f"""<!DOCTYPE html>
<html lang="ko">
<head>
<meta charset="UTF-8" />
<title>{title}</title>
<style>{BASE_CSS}</style>
</head>
<body>
{builder()}
</body>
</html>
"""
        (OUT_DIR / f"{name}.html").write_text(html, encoding="utf-8")

    with sync_playwright() as p:
        browser = p.chromium.launch()
        page = browser.new_page(viewport={"width": 1520, "height": 920}, device_scale_factor=2)
        for name, _, _ in PAGES:
            html_path = OUT_DIR / f"{name}.html"
            png_path = OUT_DIR / f"{name}.png"
            page.goto(html_path.as_uri(), wait_until="load")
            page.wait_for_timeout(150)
            page.screenshot(path=str(png_path), full_page=False)
            shutil.copy2(png_path, COORD_BRAIN / f"{name}.png")
            shutil.copy2(png_path, SELF_BRAIN / f"{name}.png")
            print(f"Rendered: {png_path} ({png_path.stat().st_size} bytes)")
        browser.close()


if __name__ == "__main__":
    main()
