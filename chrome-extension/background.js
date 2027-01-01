const API_BASE = "http://127.0.0.1:8765";
const SYNC_ALARM_NAME = "study-gatekeeper-sync";
const DEFAULT_UNLOCK_MINUTES = 15;
const DEFAULT_SILENT_MINUTES = 60;

const DEFAULT_BLOCKED_DOMAINS = [
  "youtube.com",
  "laftel.net",
  "netflix.com",
  "tving.com",
  "wavve.com",
  "coupangplay.com",
  "disneyplus.com",
  "watcha.com",
  "chzzk.naver.com",
  "soop.co.kr",
  "twitch.tv",
  "kone.gg"
];

const FALLBACK_ROASTS = [
  "오늘 벌써 건너뛰기 누르셨네요. 이따가 2배로 갚을 준비 하세요!",
  "도망친 곳에 낙원은 없고, 밀린 복습만 있습니다.",
  "15분 뒤에 더 매운 문제로 돌아옵니다. 즐길 수 있을 때 즐기세요.",
  "방금 그 클릭, 기록에 영구 박제되었습니다."
];

const BUILTIN_FALLBACK_PACK = [
  {
    id: 900101,
    subject_code: "Japanese",
    subject_name: "일본어",
    question_type: "mcq",
    prompt: "방송 키리누키에서 「切り抜き」의 올바른 뜻은?",
    furigana_prompt: "きりぬき",
    tts_text: "切り抜き",
    tts_lang: "ja-JP",
    choices: ["방송 하이라이트 클립", "신규 굿즈 통판", "멤버십 한정 공지", "생방송 지각 사과"],
    word_blocks: null,
    answer: "방송 하이라이트 클립",
    explanation: "切り抜き(きりぬき)는 긴 방송에서 재미있는 장면만 잘라 만든 클립 영상을 뜻합니다.",
    hint: "긴 방송에서 재미있는 장면만 '잘라내어 뽑은' 영상을 떠올려 보세요.",
    word_block_readings: null,
    language_part: "vocab",
    references: [
      {
        provider: "Jisho (JMdict)",
        title: "切り抜き - Jisho.org",
        url: "https://jisho.org/word/%E5%88%87%E3%82%8A%E6%8A%9C%E3%81%8D",
        snippet: "切り抜き (きりぬき): clipping, cutout; excerpt video clip from a longer livestream."
      },
      {
        provider: "Wikipedia (JA)",
        title: "切り抜き動画 - Wikipedia",
        url: "https://ja.wikipedia.org/wiki/%E5%88%87%E3%82%8A%E6%8A%9C%E3%81%8D%E5%8B%95%E7%94%BB",
        snippet: "生配信や長時間動画の見どころを切り出して編集した短い動画を指す。"
      },
      {
        provider: "Tatoeba",
        title: "切り抜き - Tatoeba Japanese Sentences",
        url: "https://tatoeba.org/en/sentences/search?from=jpn&query=%E5%88%87%E3%82%8A%E6%8A%9C%E3%81%8D",
        snippet: "切り抜き動画を見て配信の雰囲気を知る用例。"
      }
    ],
    consensus_note: "Jisho·일본어 위키백과·Tatoeba 3개 독립 출처 모두 切り抜き를 긴 영상/방송의 하이라이트 클립으로 정의합니다.",
    verification_status: "verified",
    difficulty: 1,
    tags: ["vtuber", "fallback"],
    is_self_graded: false,
    self_grade_solution: null
  },
  {
    id: 900102,
    subject_code: "Japanese",
    subject_name: "일본어",
    question_type: "word_blocks",
    prompt: "다음 뜻에 맞게 일본어 문장을 조립하세요: 「오늘 밤 방송 기대돼!」",
    furigana_prompt: null,
    tts_text: "今夜のライブ楽しみ！",
    tts_lang: "ja-JP",
    choices: null,
    word_blocks: ["今夜の", "ライブ", "楽しみ！", "昨日", "寝る"],
    word_block_readings: {
      "今夜の": "こんやの",
      "楽しみ！": "たのしみ！",
      "昨日": "きのう",
      "寝る": "ねる"
    },
    answer: "今夜のライブ楽しみ！",
    explanation: "「今夜(こんや)のライブ楽しみ！」는 자연스러운 일본어 구어체 응원 표현입니다.",
    hint: "시간을 나타내는 블록으로 시작해서 '라이브', 그리고 기대감을 뜻하는 표현으로 마무리하세요.",
    language_part: "conversation",
    references: [
      {
        provider: "Jisho (JMdict)",
        title: "今夜 / 楽しみ - Jisho.org",
        url: "https://jisho.org/word/%E6%A5%BD%E3%81%97%E3%81%BF",
        snippet: "今夜 (こんや): tonight / 楽しみ (たのしみ): looking forward to."
      },
      {
        provider: "Wiktionary (JA)",
        title: "楽しみ - ウィクショナリー",
        url: "https://ja.wiktionary.org/wiki/%E6%A5%BD%E3%81%97%E3%81%BF",
        snippet: "将来の出来事を待ち望む気持ちを表す語。"
      },
      {
        provider: "Tatoeba",
        title: "楽しみ - Tatoeba Japanese Examples",
        url: "https://tatoeba.org/en/sentences/search?from=jpn&query=%E6%A5%BD%E3%81%97%E3%81%BF",
        snippet: "今夜のライブが楽しみだ 등 자연스러운 회화 용례."
      }
    ],
    consensus_note: "Jisho·Wiktionary·Tatoeba 3개 독립 출처에서 今夜(오늘 밤)와 楽しみ(기대됨)의 의미와 읽기가 일치합니다.",
    verification_status: "verified",
    difficulty: 1,
    tags: ["vtuber", "fallback"],
    is_self_graded: false,
    self_grade_solution: null
  },
  {
    id: 900103,
    subject_code: "English",
    subject_name: "영어",
    question_type: "mcq",
    prompt: "굿즈 해외배송 안내에서 'Pre-order items ship in Q3'의 뜻으로 가장 적절한 것은?",
    furigana_prompt: null,
    tts_text: "Pre-order items ship in Q3",
    tts_lang: "en-US",
    choices: ["예약 구매 상품은 3분기에 발송된다", "재고가 소진되어 취소되었다", "배송비가 3배 인상된다", "즉시 당일 발송된다"],
    word_blocks: null,
    answer: "예약 구매 상품은 3분기에 발송된다",
    explanation: "Pre-order는 예약 판매/수주생산을, Q3는 3분기(7~9월)를 의미합니다.",
    hint: "pre-(사전) + order(주문), 그리고 1년을 4등분한 Q3의 의미를 조합해 보세요.",
    word_block_readings: null,
    language_part: "vocab",
    references: [
      {
        provider: "Wikipedia (EN)",
        title: "Pre-order - Wikipedia",
        url: "https://en.wikipedia.org/wiki/Pre-order",
        snippet: "A pre-order is an order placed for an item that has not yet been released."
      },
      {
        provider: "Wiktionary (EN)",
        title: "Q3 - Wiktionary",
        url: "https://en.wiktionary.org/wiki/Q3",
        snippet: "Abbreviation of quarter 3 (the third quarter of a calendar or fiscal year, July–September)."
      },
      {
        provider: "Free Dictionary",
        title: "pre-order - DictionaryAPI",
        url: "https://api.dictionaryapi.dev/api/v2/entries/en/preorder",
        snippet: "To order an item in advance before it is generally available or released."
      }
    ],
    consensus_note: "위키백과·위키낱말사전·Free Dictionary 3개 독립 출처 모두 Pre-order를 출시 전 예약 주문으로 정의합니다.",
    verification_status: "verified",
    difficulty: 1,
    tags: ["goods", "fallback"],
    is_self_graded: false,
    self_grade_solution: null
  },
  {
    id: 900104,
    subject_code: "CS",
    subject_name: "컴퓨터공학",
    question_type: "mcq",
    prompt: "TCP 3-way handshake의 올바른 순서는?",
    furigana_prompt: null,
    tts_text: null,
    tts_lang: null,
    choices: ["SYN → SYN-ACK → ACK", "ACK → SYN → FIN", "SYN → ACK → FIN", "FIN → SYN-ACK → ACK"],
    word_blocks: null,
    answer: "SYN → SYN-ACK → ACK",
    explanation: "클라이언트가 SYN을 보내고, 서버가 SYN-ACK로 응답한 뒤 클라이언트가 ACK를 보내 연결을 수립합니다.",
    hint: "연결 요청(SYN) → 요청 확인 및 수락 → 최종 응답 순서로 생각하세요.",
    word_block_readings: null,
    references: [
      {
        provider: "MDN Web Docs",
        title: "TCP - Glossary",
        url: "https://developer.mozilla.org/en-US/docs/Glossary/TCP",
        snippet: "TCP establishes connections using a three-way handshake: SYN, SYN-ACK, and ACK."
      },
      {
        provider: "IETF RFC 9293",
        title: "Transmission Control Protocol (TCP)",
        url: "https://datatracker.ietf.org/doc/html/rfc9293",
        snippet: "Section 3.5 defines the three-way handshake sequence (SYN -> SYN-ACK -> ACK)."
      },
      {
        provider: "Wikipedia (EN)",
        title: "Transmission Control Protocol - Wikipedia",
        url: "https://en.wikipedia.org/wiki/Transmission_Control_Protocol",
        snippet: "TCP uses a three-way handshake (SYN, SYN-ACK, ACK) to establish a connection."
      }
    ],
    consensus_note: "MDN·IETF RFC 9293·Wikipedia 3개 독립 출처 모두 TCP 연결 수립을 SYN → SYN-ACK → ACK로 규정합니다.",
    verification_status: "verified",
    difficulty: 1,
    tags: ["network", "fallback"],
    is_self_graded: false,
    self_grade_solution: null
  },
  {
    id: 900105,
    subject_code: "Quantum",
    subject_name: "양자컴퓨터",
    question_type: "mcq",
    prompt: "그로버(Grover) 양자 탐색 알고리즘이 비정렬 N개 데이터에서 목표를 찾는 시간 복잡도는?",
    furigana_prompt: null,
    tts_text: null,
    tts_lang: null,
    choices: ["O(√N)", "O(N)", "O(log N)", "O(N²)"],
    word_blocks: null,
    answer: "O(√N)",
    explanation: "그로버 알고리즘은 진폭 증폭을 통해 고전 탐색 O(N) 대비 이차 속도 향상인 O(√N)으로 목표를 찾습니다.",
    hint: "고전 선형 탐색 O(N)의 제곱근 수준으로 줄어드는 이차(quadratic) 속도 향상을 떠올려 보세요.",
    word_block_readings: null,
    language_part: null,
    references: [
      {
        provider: "IBM Quantum Learning",
        title: "Grover's algorithm",
        url: "https://learning.quantum.ibm.com/course/fundamentals-of-quantum-algorithms/grovers-algorithm",
        snippet: "Grover's algorithm searches an unstructured database of N items in O(√N) queries."
      },
      {
        provider: "Wikipedia (EN)",
        title: "Grover's algorithm - Wikipedia",
        url: "https://en.wikipedia.org/wiki/Grover%27s_algorithm",
        snippet: "Provides a quadratic speedup over classical search, finding a marked item in O(√N) evaluations."
      },
      {
        provider: "arXiv",
        title: "A fast quantum mechanical algorithm for database search",
        url: "https://arxiv.org/abs/quant-ph/9605043",
        snippet: "Lov K. Grover (1996): finds a desired record among N records in O(√N) steps."
      }
    ],
    consensus_note: "IBM Quantum·Wikipedia·arXiv 3개 독립 출처 모두 그로버 탐색 복잡도를 O(√N)으로 제시합니다.",
    verification_status: "verified",
    difficulty: 2,
    tags: ["quantum", "fallback"],
    is_self_graded: false,
    self_grade_solution: null
  }
];

function normalizeDomain(input) {
  if (!input || typeof input !== "string") return "";
  let s = input.trim().toLowerCase();
  if (!s) return "";
  try {
    if (s.includes("://")) {
      s = new URL(s).hostname.toLowerCase();
    } else {
      s = s.split("/")[0].split("?")[0].split("#")[0].split(":")[0];
    }
  } catch {
    s = s.replace(/^https?:\/\//, "").split("/")[0].split(":")[0];
  }
  s = s.replace(/^www\./, "").replace(/\.$/, "");
  if (!s || s === "localhost" || s === "127.0.0.1") return "";
  return s;
}

function domainMatches(hostname, blockedList) {
  const host = normalizeDomain(hostname);
  if (!host) return { matched: false, canonical: "" };
  for (const raw of blockedList || []) {
    const target = normalizeDomain(raw);
    if (!target) continue;
    if (host === target || host.endsWith("." + target)) {
      return { matched: true, canonical: target };
    }
  }
  return { matched: false, canonical: host };
}

function katakanaToHiragana(text) {
  return (text || "").replace(/[\u30a1-\u30f6]/g, (ch) =>
    String.fromCharCode(ch.charCodeAt(0) - 0x60)
  );
}

function normalizeAnswerText(text) {
  return katakanaToHiragana(String(text || "").toLowerCase())
    .replace(/[\s\u3000.,!?。、！？「」『』()（）'"\-~〜:：;；/／]/g, "");
}

function levenshteinSimilarity(a, b) {
  if (!a && !b) return 1.0;
  if (!a || !b) return 0.0;
  if (a === b) return 1.0;
  const m = a.length;
  const n = b.length;
  const dp = Array.from({ length: m + 1 }, () => new Array(n + 1).fill(0));
  for (let i = 0; i <= m; i++) dp[i][0] = i;
  for (let j = 0; j <= n; j++) dp[0][j] = j;
  for (let i = 1; i <= m; i++) {
    for (let j = 1; j <= n; j++) {
      const cost = a[i - 1] === b[j - 1] ? 0 : 1;
      dp[i][j] = Math.min(
        dp[i - 1][j] + 1,
        dp[i][j - 1] + 1,
        dp[i - 1][j - 1] + cost
      );
    }
  }
  return Math.max(0, 1 - dp[m][n] / Math.max(m, n));
}

async function fetchJsonWithTimeout(path, options = {}, timeoutMs = 4000) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), timeoutMs);
  try {
    const resp = await fetch(`${API_BASE}${path}`, {
      ...options,
      headers: {
        "Content-Type": "application/json",
        ...(options.headers || {})
      },
      signal: controller.signal
    });
    clearTimeout(timer);
    if (!resp.ok) {
      const errText = await resp.text().catch(() => "");
      throw new Error(`HTTP ${resp.status}: ${errText}`);
    }
    return await resp.json();
  } catch (err) {
    clearTimeout(timer);
    throw err;
  }
}

async function getStorage(keys) {
  return await chrome.storage.local.get(keys);
}

async function setStorage(obj) {
  await chrome.storage.local.set(obj);
}

async function getMergedBlockedDomains() {
  const data = await getStorage(["settings", "custom_blocked_domains"]);
  const serverList = Array.isArray(data.settings?.blocked_domains)
    ? data.settings.blocked_domains
    : DEFAULT_BLOCKED_DOMAINS;
  const customList = Array.isArray(data.custom_blocked_domains)
    ? data.custom_blocked_domains
    : [];
  const serverMerged = new Set();
  for (const d of [...DEFAULT_BLOCKED_DOMAINS, ...serverList]) {
    const n = normalizeDomain(d);
    if (n) serverMerged.add(n);
  }
  const merged = new Set(serverMerged);
  for (const d of customList) {
    const n = normalizeDomain(d);
    if (n) merged.add(n);
  }
  return {
    merged: Array.from(merged),
    serverList: Array.from(serverMerged),
    customList: customList.map(normalizeDomain).filter(Boolean),
    settings: data.settings || null
  };
}

async function getSilentModeState() {
  const data = await getStorage(["silent_mode_until"]);
  const until = Number(data.silent_mode_until || 0);
  const active = until > Date.now();
  return {
    active,
    until: active ? until : 0,
    remaining_seconds: active ? Math.ceil((until - Date.now()) / 1000) : 0
  };
}

async function syncFromBackend() {
  const result = { online: false, settings_synced: false, pack_count: 0 };
  try {
    const health = await fetchJsonWithTimeout("/api/health", {}, 2500);
    result.online = health?.status === "ok";
    await setStorage({
      last_health: {
        online: result.online,
        question_count: health?.question_count ?? 0,
        ollama_available: Boolean(health?.ollama_available),
        ollama_model: health?.ollama_model || "",
        checked_at: Date.now()
      }
    });
  } catch {
    await setStorage({
      last_health: {
        online: false,
        checked_at: Date.now()
      }
    });
    return result;
  }

  try {
    const settings = await fetchJsonWithTimeout("/api/settings", {}, 3000);
    if (settings && typeof settings === "object") {
      await setStorage({ settings });
      result.settings_synced = true;
    }
  } catch {
    // Keep previous cached settings
  }

  try {
    const pack = await fetchJsonWithTimeout("/api/sync/pack?limit=150", {}, 5000);
    const items = Array.isArray(pack?.questions)
      ? pack.questions
      : Array.isArray(pack?.items)
        ? pack.items
        : Array.isArray(pack)
          ? pack
          : [];
    if (items.length > 0) {
      await setStorage({
        cached_quiz_pack: items,
        cached_quiz_pack_at: Date.now()
      });
      result.pack_count = items.length;
    }
  } catch {
    // Keep existing cache or built-in pack
  }

  return result;
}

function canonicalSourceFamily(url, provider = "") {
  const p = String(provider || "").toLowerCase();
  if (p.includes("내 등록 교재") || String(url || "").startsWith("material://")) {
    return "user_material";
  }
  try {
    const host = new URL(String(url || "")).hostname.toLowerCase().replace(/^www\./, "");
    if (host.endsWith(".wikipedia.org") || host === "wikipedia.org" || host.endsWith(".wikidata.org") || host === "wikidata.org") return "wikipedia";
    if (host.endsWith(".wiktionary.org") || host === "wiktionary.org") return "wiktionary";
    return host || p;
  } catch {
    return p || "unknown";
  }
}

function sanitizeQuestionForSolving(q) {
  const refs = Array.isArray(q.references) ? q.references : [];
  const providersFromRefs = refs
    .map((r) => (r && typeof r.provider === "string" ? r.provider.trim() : ""))
    .filter(Boolean);
  const families = new Set(
    refs
      .map((r) => canonicalSourceFamily(r?.url, r?.provider))
      .filter(Boolean)
  );
  const sourceProviders = Array.isArray(q.source_providers) && q.source_providers.length > 0
    ? q.source_providers
    : providersFromRefs;
  const sourceCount = typeof q.source_count === "number"
    ? q.source_count
    : refs.length > 0
      ? refs.length
      : sourceProviders.length;
  const independentSourceCount = typeof q.independent_source_count === "number"
    ? q.independent_source_count
    : families.size > 0
      ? families.size
      : sourceCount;

  return {
    id: q.id,
    subject_code: q.subject_code,
    subject_name: q.subject_name || q.subject_code,
    question_type: q.question_type,
    language_part: q.language_part || null,
    prompt: q.prompt,
    furigana_prompt: q.furigana_prompt || null,
    tts_text: q.tts_text || null,
    tts_lang: q.tts_lang || null,
    choices: Array.isArray(q.choices) ? q.choices : null,
    word_blocks: Array.isArray(q.word_blocks) ? q.word_blocks : null,
    word_block_readings: q.word_block_readings && typeof q.word_block_readings === "object"
      ? q.word_block_readings
      : null,
    hint: typeof q.hint === "string" && q.hint.trim() ? q.hint.trim() : null,
    verification_status: q.verification_status || (independentSourceCount >= 3 ? "verified" : "unverified"),
    source_count: sourceCount,
    independent_source_count: independentSourceCount,
    source_providers: sourceProviders,
    difficulty: q.difficulty || 1,
    tags: Array.isArray(q.tags) ? q.tags : [],
    is_self_graded: Boolean(q.is_self_graded || q.question_type === "self_grade"),
    self_grade_solution: q.self_grade_solution || null
  };
}

const LANGUAGE_SUBJECTS = new Set(["Japanese", "English"]);
const MAJOR_SUBJECTS = new Set(["CS", "Physics", "Quantum"]);

function matchesCategoryFilter(q, { category = "all", subject = "", part = "" }) {
  const subj = q.subject_code || "";
  if (subject && subj !== subject) return false;
  if (!subject) {
    if (category === "language" && !LANGUAGE_SUBJECTS.has(subj)) return false;
    if (category === "major" && !MAJOR_SUBJECTS.has(subj)) return false;
  }
  if (part && LANGUAGE_SUBJECTS.has(subj)) {
    if ((q.language_part || "") !== part) return false;
  }
  return true;
}

function stratifiedRoundRobin(items) {
  const buckets = new Map();
  for (const item of items) {
    const key = `${item.subject_code || ""}|${item.language_part || "core"}`;
    if (!buckets.has(key)) buckets.set(key, []);
    buckets.get(key).push(item);
  }
  const bucketList = Array.from(buckets.values()).map((arr) =>
    [...arr].sort(() => Math.random() - 0.5)
  ).sort(() => Math.random() - 0.5);

  const out = [];
  let added = true;
  while (added) {
    added = false;
    for (const bucket of bucketList) {
      if (bucket.length > 0) {
        out.push(bucket.shift());
        added = true;
      }
    }
  }
  return out;
}

async function getGateCategoryPref() {
  const data = await getStorage(["gate_category_pref"]);
  const pref = data.gate_category_pref || {};
  const category = ["all", "language", "major"].includes(pref.gate_category)
    ? pref.gate_category
    : "all";
  return {
    gate_category: category,
    gate_subject: typeof pref.gate_subject === "string" ? pref.gate_subject : "",
    gate_part: typeof pref.gate_part === "string" ? pref.gate_part : ""
  };
}

function pickLocalQuestions({ count = 1, category = "all", subject = "", part = "", silent_mode = false }, cachedPack) {
  const poolSource = Array.isArray(cachedPack) && cachedPack.length > 0
    ? cachedPack
    : BUILTIN_FALLBACK_PACK;

  let pool = poolSource.filter((q) => {
    if (!matchesCategoryFilter(q, { category, subject, part })) return false;
    if (silent_mode && (q.question_type === "listening" || q.question_type === "speaking")) {
      return false;
    }
    return true;
  });

  if (pool.length === 0 && (part || subject)) {
    pool = poolSource.filter((q) => {
      if (!matchesCategoryFilter(q, { category, subject: "", part: "" })) return false;
      if (silent_mode && (q.question_type === "listening" || q.question_type === "speaking")) {
        return false;
      }
      return true;
    });
  }

  if (pool.length === 0) {
    pool = BUILTIN_FALLBACK_PACK.filter((q) =>
      silent_mode ? q.question_type !== "listening" && q.question_type !== "speaking" : true
    );
  }

  const ordered = stratifiedRoundRobin(pool);
  return ordered.slice(0, Math.max(1, Number(count) || 1)).map(sanitizeQuestionForSolving);
}

async function getTodayLocalStats() {
  const data = await getStorage(["local_attempts", "local_skips"]);
  const todayStr = new Date().toISOString().slice(0, 10);
  const attempts = (data.local_attempts || []).filter((a) =>
    String(a.created_at || "").startsWith(todayStr)
  );
  const skips = (data.local_skips || []).filter((s) =>
    String(s.created_at || "").startsWith(todayStr)
  );
  const correct = attempts.filter((a) => a.is_correct).length;
  return {
    solved_count: attempts.length,
    correct_count: correct,
    skip_count: skips.length
  };
}

async function handleCheckGate(rawDomain) {
  const { merged, settings } = await getMergedBlockedDomains();
  const match = domainMatches(rawDomain, merged);
  const target = match.canonical || normalizeDomain(rawDomain);
  const unlockMinutes = Number(settings?.unlock_minutes || DEFAULT_UNLOCK_MINUTES);

  if (!match.matched) {
    return {
      target,
      target_type: "web",
      is_blocked_target: false,
      unlocked: true,
      unlocked_until: null,
      remaining_seconds: 0,
      escalation_level: 1,
      required_questions: 1,
      unlock_duration_minutes: unlockMinutes,
      online: true
    };
  }

  try {
    const res = await fetchJsonWithTimeout(
      `/api/gate/check?target=${encodeURIComponent(target)}&target_type=web`,
      {},
      3000
    );
    const localData = await getStorage(["local_unlocks"]);
    const localUnlocks = localData.local_unlocks || {};
    localUnlocks[target] = {
      unlocked_until: res.unlocked && res.unlocked_until ? new Date(res.unlocked_until).getTime() : 0,
      escalation_level: res.escalation_level || 1
    };
    await setStorage({ local_unlocks: localUnlocks });
    return {
      ...res,
      is_blocked_target: true,
      online: true
    };
  } catch {
    const localData = await getStorage(["local_unlocks"]);
    const entry = (localData.local_unlocks || {})[target] || {};
    const untilMs = Number(entry.unlocked_until || 0);
    const now = Date.now();
    const unlocked = untilMs > now;
    let level = Number(entry.escalation_level || 1);
    if (!unlocked && untilMs > 0 && now - untilMs > 2 * 60 * 60 * 1000) {
      level = 1;
    }
    const required = Math.min(3, Math.max(1, level));
    const todaySummary = await getTodayLocalStats();
    return {
      target,
      target_type: "web",
      is_blocked_target: true,
      unlocked,
      unlocked_until: unlocked ? new Date(untilMs).toISOString() : null,
      remaining_seconds: unlocked ? Math.ceil((untilMs - now) / 1000) : 0,
      escalation_level: level,
      required_questions: required,
      unlock_duration_minutes: unlockMinutes,
      today_summary: todaySummary,
      online: false
    };
  }
}

async function handleGetQuiz({ count = 1, category = null, subject = null, part = null, silent_mode = null }) {
  const silentState = await getSilentModeState();
  const effectiveSilent = silent_mode !== null ? Boolean(silent_mode) : silentState.active;
  const savedPref = await getGateCategoryPref();

  const effCategory = category !== null ? (category || "all") : savedPref.gate_category;
  const effSubject = subject !== null ? (subject || "") : savedPref.gate_subject;
  const effPart = part !== null ? (part || "") : savedPref.gate_part;

  const params = new URLSearchParams();
  params.set("count", String(Math.max(1, Number(count) || 1)));
  params.set("silent_mode", effectiveSilent ? "true" : "false");
  if (effCategory && effCategory !== "all") params.set("category", effCategory);
  if (effSubject) params.set("subject", effSubject);
  if (effPart) params.set("part", effPart);

  try {
    const res = await fetchJsonWithTimeout(`/api/quiz/next?${params.toString()}`, {}, 4000);
    const questions = Array.isArray(res?.questions) ? res.questions : [];
    if (questions.length > 0) {
      return {
        questions: questions.map(sanitizeQuestionForSolving),
        offline: false,
        silent_mode: effectiveSilent
      };
    }
  } catch {
    // Fall through to cached offline pack
  }

  const data = await getStorage(["cached_quiz_pack"]);
  return {
    questions: pickLocalQuestions(
      { count, category: effCategory, subject: effSubject, part: effPart, silent_mode: effectiveSilent },
      data.cached_quiz_pack
    ),
    offline: true,
    silent_mode: effectiveSilent
  };
}

async function handleSubmitQuiz(payload) {
  try {
    const res = await fetchJsonWithTimeout(
      "/api/quiz/submit",
      {
        method: "POST",
        body: JSON.stringify({
          question_id: payload.question_id,
          user_answer: payload.user_answer ?? null,
          self_grade: payload.self_grade ?? null,
          spoken_transcript: payload.spoken_transcript ?? null,
          dont_know: Boolean(payload.dont_know),
          elapsed_ms: Number(payload.elapsed_ms || 0)
        })
      },
      4500
    );
    return { ...res, offline: false };
  } catch {
    const data = await getStorage(["cached_quiz_pack", "local_attempts"]);
    const all = [
      ...(Array.isArray(data.cached_quiz_pack) ? data.cached_quiz_pack : []),
      ...BUILTIN_FALLBACK_PACK
    ];
    const q = all.find((item) => item.id === payload.question_id) || BUILTIN_FALLBACK_PACK[0];
    const attempts = Array.isArray(data.local_attempts) ? data.local_attempts : [];
    const prior = attempts.filter((a) => a.question_id === payload.question_id);
    const prevWrong = prior.filter((a) => !a.is_correct).length;
    const lastAttempt = prior.length > 0 ? prior[prior.length - 1].created_at : null;

    let isCorrect = false;
    let isDontKnow = Boolean(payload.dont_know);
    let similarity = 0.0;
    const answerStr = String(q.answer || q.self_grade_solution || "");
    if (isDontKnow) {
      isCorrect = false;
      similarity = 0.0;
    } else if (payload.self_grade) {
      isCorrect = payload.self_grade === "good" || payload.self_grade === "hard";
      similarity = payload.self_grade === "good" ? 1.0 : payload.self_grade === "hard" ? 0.7 : 0.0;
    } else {
      const submitted = payload.spoken_transcript || payload.user_answer || "";
      const normSub = normalizeAnswerText(submitted);
      const normAns = normalizeAnswerText(answerStr);
      const normFuri = normalizeAnswerText(q.furigana_prompt || "");
      const simAns = levenshteinSimilarity(normSub, normAns);
      const simFuri = normFuri ? levenshteinSimilarity(normSub, normFuri) : 0;
      similarity = Math.max(simAns, simFuri);
      isCorrect = q.question_type === "mcq"
        ? submitted.trim() === answerStr.trim()
        : similarity >= 0.82;
    }

    const message = prior.length === 0
      ? "처음 풀어본 문제입니다. (오프라인 채점)"
      : prevWrong > 0
        ? `이전에 총 ${prior.length}번 풀었고, 그중 ${prevWrong}번 틀렸던 문제입니다! (오프라인)`
        : `이전에 ${prior.length}번 풀어 모두 맞혔던 문제입니다! (오프라인)`;

    attempts.push({
      question_id: payload.question_id,
      is_correct: isCorrect,
      created_at: new Date().toISOString()
    });
    await setStorage({ local_attempts: attempts.slice(-300) });

    return {
      question_id: payload.question_id,
      is_correct: isCorrect,
      is_dont_know: isDontKnow,
      similarity_score: Number(similarity.toFixed(2)),
      correct_answer: answerStr,
      explanation: q.explanation || "오프라인 캐시 해설입니다. 서버 연결 시 상세 기록이 동기화됩니다.",
      references: Array.isArray(q.references) ? q.references : [],
      consensus_note: typeof q.consensus_note === "string" ? q.consensus_note : "",
      history_reminder: {
        previous_attempts: prior.length,
        previous_wrong_count: prevWrong,
        last_attempted_at: lastAttempt,
        days_since_last: lastAttempt
          ? Math.max(0, Math.floor((Date.now() - new Date(lastAttempt).getTime()) / 86400000))
          : null,
        message
      },
      next_review_at: new Date(Date.now() + (isCorrect ? 86400000 : 3600000)).toISOString(),
      offline: true
    };
  }
}

async function handleUnlockGate({ domain, solved_question_ids = [], duration_minutes = DEFAULT_UNLOCK_MINUTES }) {
  const target = normalizeDomain(domain);
  const mins = Number(duration_minutes || DEFAULT_UNLOCK_MINUTES);
  try {
    const res = await fetchJsonWithTimeout(
      "/api/gate/unlock",
      {
        method: "POST",
        body: JSON.stringify({
          target,
          target_type: "web",
          solved_question_ids,
          duration_minutes: mins
        })
      },
      4000
    );
    const localData = await getStorage(["local_unlocks"]);
    const localUnlocks = localData.local_unlocks || {};
    localUnlocks[target] = {
      unlocked_until: res.unlocked_until ? new Date(res.unlocked_until).getTime() : Date.now() + mins * 60000,
      escalation_level: res.escalation_level || 2
    };
    await setStorage({ local_unlocks: localUnlocks });
    return { ...res, offline: false };
  } catch {
    const localData = await getStorage(["local_unlocks"]);
    const localUnlocks = localData.local_unlocks || {};
    const prevLevel = Number(localUnlocks[target]?.escalation_level || 1);
    const untilMs = Date.now() + mins * 60000;
    localUnlocks[target] = {
      unlocked_until: untilMs,
      escalation_level: Math.min(3, prevLevel + 1)
    };
    await setStorage({ local_unlocks: localUnlocks });
    return {
      target,
      target_type: "web",
      is_blocked_target: true,
      unlocked: true,
      unlocked_until: new Date(untilMs).toISOString(),
      remaining_seconds: mins * 60,
      escalation_level: localUnlocks[target].escalation_level,
      required_questions: Math.min(3, localUnlocks[target].escalation_level),
      unlock_duration_minutes: mins,
      offline: true
    };
  }
}

async function handleSkipGate({ domain, reason = "user_skip" }) {
  const target = normalizeDomain(domain);
  try {
    const res = await fetchJsonWithTimeout(
      "/api/gate/skip",
      {
        method: "POST",
        body: JSON.stringify({
          target,
          target_type: "web",
          reason
        })
      },
      4000
    );
    const localData = await getStorage(["local_unlocks"]);
    const localUnlocks = localData.local_unlocks || {};
    localUnlocks[target] = {
      unlocked_until: res.unlocked_until ? new Date(res.unlocked_until).getTime() : Date.now() + DEFAULT_UNLOCK_MINUTES * 60000,
      escalation_level: Math.min(3, (localUnlocks[target]?.escalation_level || 1) + 1)
    };
    await setStorage({ local_unlocks: localUnlocks });
    return { ...res, offline: false };
  } catch {
    const localData = await getStorage(["local_unlocks", "local_skips"]);
    const localUnlocks = localData.local_unlocks || {};
    const localSkips = Array.isArray(localData.local_skips) ? localData.local_skips : [];
    const untilMs = Date.now() + DEFAULT_UNLOCK_MINUTES * 60000;
    localUnlocks[target] = {
      unlocked_until: untilMs,
      escalation_level: Math.min(3, (localUnlocks[target]?.escalation_level || 1) + 1)
    };
    localSkips.push({ target, reason, created_at: new Date().toISOString() });
    await setStorage({ local_unlocks: localUnlocks, local_skips: localSkips.slice(-200) });
    const todayStr = new Date().toISOString().slice(0, 10);
    const todaySkipCount = localSkips.filter((s) => String(s.created_at).startsWith(todayStr)).length;
    const roast = FALLBACK_ROASTS[todaySkipCount % FALLBACK_ROASTS.length];
    return {
      target,
      unlocked: true,
      unlocked_until: new Date(untilMs).toISOString(),
      remaining_seconds: DEFAULT_UNLOCK_MINUTES * 60,
      today_skip_count: todaySkipCount,
      week_skip_count: localSkips.length,
      roast_message: roast,
      offline: true
    };
  }
}

async function handleFetchTts({ text, lang = "ja-JP", rate = 1.0 }) {
  if (!text) return { ok: false, fallback: true };
  const clampedRate = Math.min(1.5, Math.max(0.6, Number(rate) || 1.0));
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), 8000);
  try {
    const url = `${API_BASE}/api/tts?text=${encodeURIComponent(text)}&lang=${encodeURIComponent(lang)}&rate=${encodeURIComponent(clampedRate.toFixed(2))}&format=mp3`;
    const resp = await fetch(url, { signal: controller.signal });
    clearTimeout(timer);
    if (!resp.ok) {
      return { ok: false, fallback: true, status: resp.status };
    }
    const contentType = resp.headers.get("content-type") || "audio/mpeg";
    const buf = await resp.arrayBuffer();
    const bytes = new Uint8Array(buf);
    let binary = "";
    const chunk = 0x8000;
    for (let i = 0; i < bytes.length; i += chunk) {
      binary += String.fromCharCode(...bytes.subarray(i, i + chunk));
    }
    const base64 = btoa(binary);
    return {
      ok: true,
      dataUrl: `data:${contentType};base64,${base64}`
    };
  } catch {
    clearTimeout(timer);
    return { ok: false, fallback: true };
  }
}

async function handleTranscribeStt({ audio_base64, filename = "mic.webm", lang = "ja-JP" }) {
  if (!audio_base64) return { ok: false, fallback: true, error: "empty audio" };
  try {
    const res = await fetchJsonWithTimeout(
      "/api/stt/transcribe",
      {
        method: "POST",
        body: JSON.stringify({
          audio_base64,
          filename: filename || "mic.webm",
          lang
        })
      },
      20000
    );
    return {
      ok: Boolean(res?.ok),
      transcript: String(res?.transcript || ""),
      lang: res?.lang || lang,
      engine: res?.engine || "faster-whisper-small",
      duration_sec: res?.duration_sec ?? null,
      mic_level: res?.mic_level ?? null,
      low_volume_warning: Boolean(res?.low_volume_warning),
      fallback: false
    };
  } catch (err) {
    return {
      ok: false,
      fallback: true,
      error: String(err?.message || err)
    };
  }
}

async function handleGetStats() {
  try {
    const stats = await fetchJsonWithTimeout("/api/stats/summary", {}, 3000);
    return { ...stats, online: true };
  } catch {
    const today = await getTodayLocalStats();
    return {
      today_solved: today.solved_count,
      today_correct: today.correct_count,
      week_solved: today.solved_count,
      week_accuracy: today.solved_count > 0 ? Math.round((today.correct_count / today.solved_count) * 100) : 0,
      defended_count: today.solved_count,
      today_skip_count: today.skip_count,
      week_skip_count: today.skip_count,
      total_skip_count: today.skip_count,
      today_game_proceeded: 0,
      today_game_cancelled: 0,
      by_subject: {},
      roast_level: today.skip_count > 0 ? 1 : 0,
      roast_message: today.skip_count > 0
        ? FALLBACK_ROASTS[today.skip_count % FALLBACK_ROASTS.length]
        : "오프라인 캐시 모드입니다. 백엔드 실행 시 실시간 통계가 표시됩니다.",
      online: false
    };
  }
}

async function handleAddCustomDomain(rawDomain) {
  const domain = normalizeDomain(rawDomain);
  if (!domain) return { ok: false, error: "유효한 도메인을 입력하세요 (예: instagram.com)" };
  const data = await getStorage(["custom_blocked_domains", "settings"]);
  const custom = new Set((data.custom_blocked_domains || []).map(normalizeDomain).filter(Boolean));
  custom.add(domain);
  const nextCustom = Array.from(custom);
  await setStorage({ custom_blocked_domains: nextCustom });

  // Best-effort persist to backend settings as well
  try {
    const merged = await getMergedBlockedDomains();
    await fetchJsonWithTimeout(
      "/api/settings",
      {
        method: "PUT",
        body: JSON.stringify({
          ...(data.settings || {}),
          blocked_domains: merged.merged
        })
      },
      2500
    );
  } catch {
    // Local custom list still works immediately
  }

  return { ok: true, domain, custom_blocked_domains: nextCustom };
}

async function handleRemoveCustomDomain(rawDomain) {
  const domain = normalizeDomain(rawDomain);
  const data = await getStorage(["custom_blocked_domains"]);
  const nextCustom = (data.custom_blocked_domains || [])
    .map(normalizeDomain)
    .filter((d) => d && d !== domain);
  await setStorage({ custom_blocked_domains: nextCustom });
  return { ok: true, domain, custom_blocked_domains: nextCustom };
}

async function handleSetSilentMode({ enabled, duration_minutes = DEFAULT_SILENT_MINUTES }) {
  const until = enabled ? Date.now() + Number(duration_minutes || DEFAULT_SILENT_MINUTES) * 60000 : 0;
  await setStorage({ silent_mode_until: until });
  const state = await getSilentModeState();
  // Broadcast to active tabs so open modals update immediately
  try {
    const tabs = await chrome.tabs.query({});
    for (const tab of tabs) {
      if (tab.id) {
        chrome.tabs.sendMessage(tab.id, { type: "SILENT_MODE_UPDATED", silent_mode: state }).catch(() => {});
      }
    }
  } catch {
    // Ignore tabs without content script
  }
  return state;
}

chrome.runtime.onInstalled.addListener(async () => {
  const data = await getStorage(["settings"]);
  if (data.settings && typeof data.settings === "object") {
    const existing = Array.isArray(data.settings.blocked_domains)
      ? data.settings.blocked_domains
      : [];
    const mergedDefaults = Array.from(
      new Set([...existing, ...DEFAULT_BLOCKED_DOMAINS].map(normalizeDomain).filter(Boolean))
    );
    await setStorage({
      settings: {
        ...data.settings,
        blocked_domains: mergedDefaults
      }
    });
  }
  chrome.alarms.create(SYNC_ALARM_NAME, { periodInMinutes: 10 });
  syncFromBackend();
});

chrome.runtime.onStartup.addListener(() => {
  chrome.alarms.create(SYNC_ALARM_NAME, { periodInMinutes: 10 });
  syncFromBackend();
});

chrome.alarms.onAlarm.addListener((alarm) => {
  if (alarm.name === SYNC_ALARM_NAME) {
    syncFromBackend();
  }
});

chrome.runtime.onMessage.addListener((msg, _sender, sendResponse) => {
  const action = msg?.type;
  (async () => {
    switch (action) {
      case "CHECK_GATE":
        return await handleCheckGate(msg.domain);
      case "GET_QUIZ":
        return await handleGetQuiz(msg);
      case "SUBMIT_QUIZ":
        return await handleSubmitQuiz(msg.payload || {});
      case "UNLOCK_GATE":
        return await handleUnlockGate(msg);
      case "SKIP_GATE":
        return await handleSkipGate(msg);
      case "FETCH_TTS":
      case "FETCH_TTS_AUDIO":
        return await handleFetchTts(msg);
      case "TRANSCRIBE_STT":
        return await handleTranscribeStt(msg);
      case "GET_SETTINGS": {
        const [domainInfo, silent, gateCategoryPref] = await Promise.all([
          getMergedBlockedDomains(),
          getSilentModeState(),
          getGateCategoryPref()
        ]);
        const { last_health } = await getStorage(["last_health"]);
        return {
          ...domainInfo,
          silent_mode: silent,
          gate_category_pref: gateCategoryPref,
          health: last_health || { online: false }
        };
      }
      case "SAVE_GATE_CATEGORY": {
        const nextPref = {
          gate_category: ["all", "language", "major"].includes(msg.gate_category) ? msg.gate_category : "all",
          gate_subject: typeof msg.gate_subject === "string" ? msg.gate_subject : "",
          gate_part: typeof msg.gate_part === "string" ? msg.gate_part : ""
        };
        await setStorage({ gate_category_pref: nextPref });
        return nextPref;
      }
      case "SYNC_NOW": {
        const sync = await syncFromBackend();
        const domainInfo = await getMergedBlockedDomains();
        return { sync, ...domainInfo };
      }
      case "ADD_CUSTOM_DOMAIN":
        return await handleAddCustomDomain(msg.domain);
      case "REMOVE_CUSTOM_DOMAIN":
        return await handleRemoveCustomDomain(msg.domain);
      case "SET_SILENT_MODE":
        return await handleSetSilentMode(msg);
      case "GET_STATS":
        return await handleGetStats();
      case "GET_POPUP_STATE": {
        const [domainInfo, silent, stats, gate, gateCategoryPref] = await Promise.all([
          getMergedBlockedDomains(),
          getSilentModeState(),
          handleGetStats(),
          msg.domain ? handleCheckGate(msg.domain) : Promise.resolve(null),
          getGateCategoryPref()
        ]);
        const { last_health } = await getStorage(["last_health"]);
        return {
          domainInfo,
          silent_mode: silent,
          stats,
          gate,
          gate_category_pref: gateCategoryPref,
          health: last_health || { online: stats.online }
        };
      }
      default:
        return { ok: false, error: `Unknown message type: ${action}` };
    }
  })()
    .then((res) => sendResponse(res))
    .catch((err) => sendResponse({ ok: false, error: String(err?.message || err) }));
  return true;
});
