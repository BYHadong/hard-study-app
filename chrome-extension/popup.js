let currentTabDomain = "";
let unlockUntilMs = 0;
let silentUntilMs = 0;
let tickTimer = null;

function sendMessage(msg) {
  return new Promise((resolve) => {
    chrome.runtime.sendMessage(msg, (resp) => {
      if (chrome.runtime.lastError) {
        resolve({ ok: false, error: chrome.runtime.lastError.message });
      } else {
        resolve(resp);
      }
    });
  });
}

function formatDuration(sec) {
  const s = Math.max(0, Math.floor(sec));
  const m = Math.floor(s / 60);
  const r = s % 60;
  return `${String(m).padStart(2, "0")}:${String(r).padStart(2, "0")}`;
}

function extractDomain(url) {
  try {
    const u = new URL(url);
    if (!u.protocol.startsWith("http")) return "";
    return u.hostname.toLowerCase().replace(/^www\./, "");
  } catch {
    return "";
  }
}

function updateTimers() {
  const timerEl = document.getElementById("tab-timer");
  const statusPill = document.getElementById("tab-status-pill");
  if (unlockUntilMs > 0) {
    const rem = Math.ceil((unlockUntilMs - Date.now()) / 1000);
    if (rem > 0) {
      statusPill.textContent = "해제됨";
      statusPill.className = "pill unlocked";
      timerEl.textContent = `남은 이용 시간: ${formatDuration(rem)}`;
    } else {
      statusPill.textContent = "잠금 대기";
      statusPill.className = "pill locked";
      timerEl.textContent = "이용 시간이 만료되었습니다. 곧 퀴즈가 다시 나타납니다.";
      unlockUntilMs = 0;
    }
  }

  const silentSub = document.getElementById("silent-sub");
  const silentToggle = document.getElementById("silent-toggle");
  if (silentUntilMs > Date.now()) {
    const remMin = Math.max(1, Math.ceil((silentUntilMs - Date.now()) / 60000));
    silentSub.textContent = `무음 모드 활성 중 (${remMin}분 남음)`;
    silentToggle.checked = true;
  } else {
    silentSub.textContent = "1시간 무음 모드 (듣기/말하기 제외)";
    silentToggle.checked = false;
  }
}

function renderDomains(serverList = [], customList = []) {
  const customWrap = document.getElementById("custom-domains");
  const serverWrap = document.getElementById("server-domains");

  customWrap.innerHTML = "";
  if (customList.length === 0) {
    customWrap.innerHTML = `<span style="font-size:11px;color:#64748b;">추가한 커스텀 도메인이 없습니다.</span>`;
  } else {
    customList.forEach((d) => {
      const chip = document.createElement("span");
      chip.className = "chip";
      chip.textContent = d + " ";
      const btn = document.createElement("button");
      btn.type = "button";
      btn.className = "chip-x";
      btn.textContent = "×";
      btn.title = `${d} 삭제`;
      btn.addEventListener("click", async () => {
        await sendMessage({ type: "REMOVE_CUSTOM_DOMAIN", domain: d });
        await loadState();
      });
      chip.appendChild(btn);
      customWrap.appendChild(chip);
    });
  }

  serverWrap.innerHTML = "";
  serverList.forEach((d) => {
    const chip = document.createElement("span");
    chip.className = "chip";
    chip.textContent = d;
    serverWrap.appendChild(chip);
  });
}

function renderGateCategory(gatePref = {}) {
  const cat = gatePref.gate_category || "all";
  const subj = gatePref.gate_subject || "";
  const part = gatePref.gate_part || "";
  const catLabelMap = { all: "전체", language: "언어", major: "전공" };
  const pill = document.getElementById("cat-detail-pill");
  if (pill) {
    const parts = [catLabelMap[cat] || "전체"];
    if (subj) parts.push(subj);
    if (part) parts.push(part);
    pill.textContent = parts.join(" · ");
  }
  document.querySelectorAll(".cat-seg-btn").forEach((btn) => {
    btn.classList.toggle("active", btn.getAttribute("data-cat") === cat);
  });
}

async function loadState() {
  const [tab] = await chrome.tabs.query({ active: true, currentWindow: true });
  currentTabDomain = extractDomain(tab?.url || "");

  const state = await sendMessage({
    type: "GET_POPUP_STATE",
    domain: currentTabDomain
  });

  const connBadge = document.getElementById("conn-badge");
  const isOnline = Boolean(state?.stats?.online ?? state?.health?.online);
  connBadge.textContent = isOnline ? "백엔드 온라인" : "오프라인(캐시)";
  connBadge.className = `conn-badge ${isOnline ? "online" : "offline"}`;

  // Current tab status
  const domainEl = document.getElementById("tab-domain");
  const statusPill = document.getElementById("tab-status-pill");
  const timerEl = document.getElementById("tab-timer");
  if (!currentTabDomain) {
    domainEl.textContent = "일반 페이지";
    statusPill.textContent = "대상 아님";
    statusPill.className = "pill neutral";
    timerEl.textContent = "브라우저 내부 페이지입니다.";
    unlockUntilMs = 0;
  } else {
    domainEl.textContent = currentTabDomain;
    const gate = state?.gate;
    if (!gate || !gate.is_blocked_target) {
      statusPill.textContent = "안전 사이트";
      statusPill.className = "pill neutral";
      timerEl.textContent = "차단 목록에 없는 사이트입니다.";
      unlockUntilMs = 0;
    } else if (gate.unlocked && gate.remaining_seconds > 0) {
      unlockUntilMs = Date.now() + gate.remaining_seconds * 1000;
    } else {
      unlockUntilMs = 0;
      statusPill.textContent = "잠금됨";
      statusPill.className = "pill locked";
      const req = gate.required_questions || 1;
      const lvl = gate.escalation_level || 1;
      timerEl.textContent = `통행세 ${lvl}단계: ${req}문제 통과 필요`;
    }
  }

  // Stats
  const stats = state?.stats || {};
  document.getElementById("stat-solved").textContent = String(stats.today_solved ?? 0);
  document.getElementById("stat-correct").textContent = String(stats.today_correct ?? 0);
  document.getElementById("stat-skip").textContent = String(stats.today_skip_count ?? 0);
  const acc = stats.today_solved > 0
    ? `${Math.round(((stats.today_correct || 0) / stats.today_solved) * 100)}%`
    : "-";
  document.getElementById("accuracy-pill").textContent = `오늘 정답률 ${acc}`;
  document.getElementById("roast-box").textContent = stats.roast_message || "오늘도 집중해서 통행세를 방어해 봅시다!";

  // Silent mode
  silentUntilMs = Number(state?.silent_mode?.until || 0);
  updateTimers();

  // Default gate category
  renderGateCategory(state?.gate_category_pref || {});

  // Domains
  renderDomains(
    state?.domainInfo?.serverList || [],
    state?.domainInfo?.customList || []
  );

  // Footer info
  const qCount = state?.health?.question_count;
  document.getElementById("pack-info").textContent = isOnline && qCount
    ? `로컬 백엔드 연결됨 · 문제 ${qCount}개`
    : "로컬 백엔드: http://127.0.0.1:8765";

  if (tickTimer) clearInterval(tickTimer);
  tickTimer = setInterval(updateTimers, 1000);
}

document.querySelectorAll(".cat-seg-btn").forEach((btn) => {
  btn.addEventListener("click", async () => {
    const nextCat = btn.getAttribute("data-cat") || "all";
    const saved = await sendMessage({
      type: "SAVE_GATE_CATEGORY",
      gate_category: nextCat,
      gate_subject: "",
      gate_part: ""
    });
    renderGateCategory(saved || { gate_category: nextCat, gate_subject: "", gate_part: "" });
  });
});

document.getElementById("silent-toggle").addEventListener("change", async (e) => {
  const res = await sendMessage({
    type: "SET_SILENT_MODE",
    enabled: e.target.checked,
    duration_minutes: 60
  });
  silentUntilMs = Number(res?.until || 0);
  updateTimers();
});

document.getElementById("sync-btn").addEventListener("click", async () => {
  const btn = document.getElementById("sync-btn");
  btn.textContent = "동기화 중...";
  await sendMessage({ type: "SYNC_NOW" });
  btn.textContent = "동기화";
  await loadState();
});

document.getElementById("add-domain-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  const input = document.getElementById("domain-input");
  const errEl = document.getElementById("domain-error");
  errEl.classList.add("hidden");

  const res = await sendMessage({
    type: "ADD_CUSTOM_DOMAIN",
    domain: input.value
  });
  if (!res || !res.ok) {
    errEl.textContent = res?.error || "도메인을 추가하지 못했습니다.";
    errEl.classList.remove("hidden");
    return;
  }
  input.value = "";
  await loadState();
});

loadState();
