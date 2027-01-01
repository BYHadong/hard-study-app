(() => {
  if (window.self !== window.top) return;
  if (window.__studyGatekeeperInjected) return;
  window.__studyGatekeeperInjected = true;

  const RECHECK_INTERVAL_MS = 15000;
  const MEDIA_PAUSE_INTERVAL_MS = 1000;
  const ttsCache = new Map();

  const QUESTION_TYPE_LABELS = {
    mcq: "객관식",
    word_blocks: "단어 블록 조립",
    short_answer: "단답형",
    listening: "듣기 (Listening)",
    speaking: "말하기 (Speaking)",
    self_grade: "자가 채점"
  };

  const state = {
    domain: normalizeHost(window.location.hostname),
    gate: null,
    silentMode: false,
    gateCategory: "all", // all | language | major
    gateSubject: "",     // "" | Japanese | English | CS | Physics | Quantum
    gatePart: "",        // "" | vocab | idiom | proverb | grammar | particle | conversation
    showFurigana: true,
    showHint: false,
    overlayHost: null,
    shadow: null,
    cssText: null,
    prevOverflow: null,
    mediaPauseTimer: null,
    recheckTimer: null,
    isModalOpen: false,
    isLoading: false,
    questions: [],
    currentIndex: 0,
    solvedIds: [],
    phase: "solving", // solving | result | roast | loading
    submitResult: null,
    roastInfo: null,
    questionStartedAt: 0,
    // Interactive question states
    selectedWordIndices: [],
    wordBankOrder: [],
    choiceOrder: [],
    textDraft: "",
    recognizedText: "",
    isRecording: false,
    isTranscribing: false,
    recognition: null,
    mediaRecorder: null,
    mediaStream: null,
    audioChunks: [],
    vadTimer: null,
    audioCtx: null,
    audioEl: null,
    audioStatus: "",
    ttsPhase: "idle", // idle | loading | playing
    solutionRevealed: false,
    errorMsg: "",
    lastUrl: window.location.href
  };

  function normalizeHost(hostname) {
    return String(hostname || "").toLowerCase().replace(/^www\./, "").replace(/\.$/, "");
  }

  function sendMessage(msg) {
    return new Promise((resolve) => {
      try {
        chrome.runtime.sendMessage(msg, (resp) => {
          if (chrome.runtime.lastError) {
            resolve({ ok: false, error: chrome.runtime.lastError.message });
          } else {
            resolve(resp);
          }
        });
      } catch (err) {
        resolve({ ok: false, error: String(err?.message || err) });
      }
    });
  }

  function escapeHtml(str) {
    return String(str ?? "")
      .replace(/&/g, "&amp;")
      .replace(/</g, "&lt;")
      .replace(/>/g, "&gt;")
      .replace(/"/g, "&quot;")
      .replace(/'/g, "&#39;");
  }

  function renderPromptWithCode(promptText) {
    const raw = String(promptText ?? "");
    const fenceRe = /```[a-zA-Z0-9_+-]*\n?([\s\S]*?)```/g;
    let out = "";
    let lastIndex = 0;
    let m;
    while ((m = fenceRe.exec(raw)) !== null) {
      const before = raw.slice(lastIndex, m.index);
      if (before) {
        out += escapeHtml(before).replace(/\n/g, "<br/>");
      }
      out += `<pre class="sg-code-block"><code>${escapeHtml(m[1].replace(/\n$/, ""))}</code></pre>`;
      lastIndex = fenceRe.lastIndex;
    }
    const tail = raw.slice(lastIndex);
    if (tail) {
      out += escapeHtml(tail).replace(/\n/g, "<br/>");
    }
    return out;
  }

  function safeHttpUrl(raw) {
    try {
      const u = new URL(String(raw || ""));
      if (u.protocol === "https:" || u.protocol === "http:") {
        return u.href;
      }
      return "";
    } catch {
      return "";
    }
  }

  function escalationLabel(level, required) {
    if (level >= 3) return `${level}단계 집중 단속: ${required}문제`;
    if (level === 2) return `2단계 연속 연장: ${required}문제`;
    return `1단계 통행세: ${required}문제`;
  }

  function pauseAllMedia() {
    const mediaNodes = document.querySelectorAll("video, audio");
    mediaNodes.forEach((el) => {
      try {
        if (!el.paused && !el.ended) {
          el.pause();
        }
      } catch {
        // Ignore cross-origin or detached media errors
      }
    });
  }

  function getStrictTargetLang(q) {
    return q?.subject_code === "English" ? "en-US" : "ja-JP";
  }

  function sanitizeTranscriptForLang(text, targetLang) {
    const raw = String(text || "").trim();
    if (!raw) return "";
    if (String(targetLang).toLowerCase().startsWith("en")) {
      // Strictly strip accidental Japanese kana / CJK characters in English mode
      return raw.replace(/[\u3040-\u30ff\u3400-\u4dbf\u4e00-\u9fff\uff66-\uff9f]/g, "").replace(/\s+/g, " ").trim();
    }
    return raw;
  }

  function blobToBase64(blob) {
    return new Promise((resolve, reject) => {
      const reader = new FileReader();
      reader.onloadend = () => {
        const result = String(reader.result || "");
        const comma = result.indexOf(",");
        resolve(comma >= 0 ? result.slice(comma + 1) : result);
      };
      reader.onerror = () => reject(reader.error || new Error("base64 conversion failed"));
      reader.readAsDataURL(blob);
    });
  }

  function cleanupVad() {
    if (state.vadTimer) {
      clearInterval(state.vadTimer);
      state.vadTimer = null;
    }
    if (state.audioCtx) {
      try {
        if (state.audioCtx.state !== "closed") {
          state.audioCtx.close().catch(() => {});
        }
      } catch {
        // Ignore
      }
      state.audioCtx = null;
    }
  }

  function stopPlaybackAndMic() {
    cleanupVad();
    if (state.audioEl) {
      const oldAudio = state.audioEl;
      state.audioEl = null;
      try {
        oldAudio.onplay = null;
        oldAudio.onended = null;
        oldAudio.onerror = null;
        oldAudio.pause();
        oldAudio.currentTime = 0;
        oldAudio.src = "";
      } catch {
        // Ignore
      }
    }
    try {
      if (window.speechSynthesis) {
        window.speechSynthesis.cancel();
      }
    } catch {
      // Ignore
    }
    if (state.mediaRecorder) {
      try {
        if (state.mediaRecorder.state !== "inactive") {
          state.mediaRecorder.onstop = null;
          state.mediaRecorder.stop();
        }
      } catch {
        // Ignore
      }
      state.mediaRecorder = null;
    }
    if (state.mediaStream) {
      try {
        state.mediaStream.getTracks().forEach((t) => t.stop());
      } catch {
        // Ignore
      }
      state.mediaStream = null;
    }
    state.audioChunks = [];
    if (state.recognition) {
      try {
        state.recognition.stop();
      } catch {
        // Ignore
      }
      state.recognition = null;
    }
    state.isRecording = false;
    state.isTranscribing = false;
    state.ttsPhase = "idle";
  }

  async function ensureShadowRoot() {
    if (state.overlayHost && document.documentElement.contains(state.overlayHost)) {
      return state.shadow;
    }

    if (state.cssText === null) {
      try {
        const res = await fetch(chrome.runtime.getURL("overlay.css"));
        state.cssText = await res.text();
      } catch {
        state.cssText = ":host{position:fixed;inset:0;z-index:2147483647;background:#0f172a;color:#fff;}";
      }
    }

    const host = document.createElement("div");
    host.id = "study-gatekeeper-root";
    const shadow = host.attachShadow({ mode: "open" });
    const styleEl = document.createElement("style");
    styleEl.textContent = state.cssText;
    const mountEl = document.createElement("div");
    mountEl.id = "sg-mount";
    shadow.appendChild(styleEl);
    shadow.appendChild(mountEl);

    (document.documentElement || document.body).appendChild(host);
    state.overlayHost = host;
    state.shadow = shadow;
    return shadow;
  }

  function openModalShell() {
    if (!state.isModalOpen) {
      state.prevOverflow = document.documentElement.style.overflow;
      document.documentElement.style.overflow = "hidden";
      state.isModalOpen = true;
    }
    pauseAllMedia();
    if (state.mediaPauseTimer) clearInterval(state.mediaPauseTimer);
    state.mediaPauseTimer = setInterval(pauseAllMedia, MEDIA_PAUSE_INTERVAL_MS);
  }

  function closeModalShell() {
    stopPlaybackAndMic();
    if (state.mediaPauseTimer) {
      clearInterval(state.mediaPauseTimer);
      state.mediaPauseTimer = null;
    }
    if (state.overlayHost && state.overlayHost.parentNode) {
      state.overlayHost.parentNode.removeChild(state.overlayHost);
    }
    state.overlayHost = null;
    state.shadow = null;
    if (state.isModalOpen) {
      document.documentElement.style.overflow = state.prevOverflow ?? "";
      state.prevOverflow = null;
      state.isModalOpen = false;
    }
  }

  function currentQuestion() {
    return state.questions[state.currentIndex] || null;
  }

  function shuffleIndices(length) {
    const n = Math.max(0, Number(length) || 0);
    const arr = Array.from({ length: n }, (_, i) => i);
    if (n < 2) return arr;
    for (let attempt = 0; attempt < 20; attempt++) {
      for (let i = n - 1; i > 0; i--) {
        const j = Math.floor(Math.random() * (i + 1));
        const tmp = arr[i];
        arr[i] = arr[j];
        arr[j] = tmp;
      }
      const isIdentity = arr.every((val, idx) => val === idx);
      if (!isIdentity) return arr;
    }
    // Guaranteed non-identity fallback
    const tmp = arr[0];
    arr[0] = arr[1];
    arr[1] = tmp;
    return arr;
  }

  function resetQuestionInputs(q) {
    stopPlaybackAndMic();
    state.selectedWordIndices = [];
    state.textDraft = "";
    state.recognizedText = "";
    state.audioStatus = "";
    state.ttsPhase = "idle";
    state.solutionRevealed = false;
    state.showHint = false;
    state.errorMsg = "";
    state.questionStartedAt = Date.now();
    state.wordBankOrder = Array.isArray(q?.word_blocks) && q.word_blocks.length > 0
      ? shuffleIndices(q.word_blocks.length)
      : [];
    state.choiceOrder = Array.isArray(q?.choices) && q.choices.length > 0
      ? shuffleIndices(q.choices.length)
      : [];
    prefetchQuestionTts(q);
  }

  function makeTtsCacheKey(text, lang, rate) {
    const r = Math.min(1.5, Math.max(0.6, Number(rate) || 1.0)).toFixed(2);
    return `${lang}|${r}|${text}`;
  }

  function sanitizeTtsTextForLang(rawText, lang) {
    let text = String(rawText || "")
      .replace(/[\u0000-\u001f\u007f]+/g, " ")
      .replace(/\s+/g, " ")
      .trim();
    if (!text) return "";

    const normLang = String(lang || "").toLowerCase();
    const hasHangul = /[\uac00-\ud7af\u1100-\u11ff\u3130-\u318f]/.test(text);

    if (normLang.startsWith("ja")) {
      // Remove redundant inline pure-hiragana furigana immediately after kanji
      text = text.replace(/([\u4e00-\u9fff々〆ヵヶ]+)\s*[(\uff08][\u3040-\u309f\u30fc\s]+[)\uff09]/g, "$1");
      if (hasHangul) {
        const quoted = Array.from(
          text.matchAll(/[「『"']([^」』"']*[ぁ-んァ-ヶ一-龯][^」』"']*)[」』"']/g)
        ).map((m) => m[1].trim()).filter(Boolean);
        if (quoted.length > 0) {
          text = quoted.join(" ");
        } else {
          text = text.replace(/[\uac00-\ud7af\u1100-\u11ff\u3130-\u318f]+/g, " ").replace(/\s+/g, " ").trim();
        }
      }
      return text;
    }

    if (normLang.startsWith("en")) {
      if (hasHangul) {
        const quoted = Array.from(
          text.matchAll(/["'「『]([^"'」』]*[A-Za-z]{2,}[^"'」』]*)["'」』]/g)
        ).map((m) => m[1].trim()).filter(Boolean);
        if (quoted.length > 0) {
          text = quoted.join(" ");
        } else {
          text = text.replace(/[\uac00-\ud7af\u1100-\u11ff\u3130-\u318f]+/g, " ").replace(/\s+/g, " ").trim();
        }
      }
      return text;
    }

    return text;
  }

  function fetchTtsDataUrlCached(text, lang, rate = 1.0) {
    const cleanText = sanitizeTtsTextForLang(text, lang);
    if (!cleanText) return Promise.resolve(null);
    const key = makeTtsCacheKey(cleanText, lang, rate);
    if (ttsCache.has(key)) {
      return ttsCache.get(key);
    }
    const promise = sendMessage({ type: "FETCH_TTS_AUDIO", text: cleanText, lang, rate })
      .then((res) => {
        if (res && res.ok && res.dataUrl) {
          return res.dataUrl;
        }
        ttsCache.delete(key);
        return null;
      })
      .catch(() => {
        ttsCache.delete(key);
        return null;
      });
    ttsCache.set(key, promise);
    return promise;
  }

  function prefetchQuestionTts(q) {
    if (!q) return;
    const isAudioType = q.question_type === "listening" || q.question_type === "speaking";
    if (!isAudioType && !q.tts_text) return;
    const lang = q.tts_lang || getStrictTargetLang(q);
    const rawText = q.tts_text || (isAudioType ? q.prompt : "");
    const text = sanitizeTtsTextForLang(rawText, lang);
    if (!text) return;
    fetchTtsDataUrlCached(text, lang, 1.0);
    if (q.question_type === "listening") {
      fetchTtsDataUrlCached(text, lang, 0.8);
    }
  }

  function joinWordBlocks(tokens) {
    const cleaned = (tokens || []).map((t) => String(t ?? "").trim()).filter(Boolean);
    if (cleaned.length === 0) return "";
    const joined = cleaned.join(" ");
    if (/[\uac00-\ud7af]/.test(joined)) {
      return joined.replace(/\s+/g, " ").trim();
    }
    const hasJapaneseOrCjk = /[\u3040-\u30ff\u3400-\u9faf]/.test(joined);
    return hasJapaneseOrCjk ? cleaned.join("") : joined.replace(/\s+/g, " ").trim();
  }

  function eqBarsHtml(phase) {
    const isHidden = phase === "idle";
    const modeClass = phase === "loading" ? "loading" : "";
    return `<span class="sg-eq-bars ${modeClass} ${isHidden ? "hidden" : ""}" id="sg-eq-indicator" aria-hidden="true"><span></span><span></span><span></span><span></span></span>`;
  }

  function updateTtsUi() {
    const statusTextEl = state.shadow?.querySelector("#sg-audio-status-text");
    if (statusTextEl) {
      statusTextEl.textContent = state.audioStatus || "버튼을 눌러 음성을 재생하세요";
    }
    const eqEl = state.shadow?.querySelector("#sg-eq-indicator");
    if (eqEl) {
      eqEl.classList.toggle("hidden", state.ttsPhase === "idle");
      eqEl.classList.toggle("loading", state.ttsPhase === "loading");
    }
    const playBtn = state.shadow?.querySelector("#sg-play-btn");
    if (playBtn) {
      const q = currentQuestion();
      if (state.ttsPhase === "loading") {
        playBtn.textContent = "⏳ 음성 준비 중...";
      } else if (state.ttsPhase === "playing") {
        playBtn.textContent = "⏹ 중지";
      } else {
        playBtn.textContent = q?.question_type === "speaking" ? "🔊 원어민 발음 듣기" : "🔊 듣기 / 다시 듣기";
      }
    }
  }

  function updateAudioStatusEl() {
    updateTtsUi();
  }

  async function playQuestionTts(q, rate = 1.0) {
    if (!q) return;
    if (state.ttsPhase === "playing") {
      stopPlaybackAndMic();
      state.audioStatus = "재생 완료 · 다시 듣기 가능";
      updateTtsUi();
      return;
    }

    const rawText = q.tts_text || q.prompt;
    const lang = q.tts_lang || getStrictTargetLang(q);
    const text = sanitizeTtsTextForLang(rawText, lang);
    if (!text) return;

    stopPlaybackAndMic();
    state.ttsPhase = "loading";
    state.audioStatus = "음성 준비 중... 잠시만 기다려 주세요";
    updateTtsUi();

    const dataUrl = await fetchTtsDataUrlCached(text, lang, rate);
    if (state.ttsPhase !== "loading") {
      // Cancelled while loading
      return;
    }

    if (dataUrl) {
      try {
        const audio = new Audio(dataUrl);
        audio.currentTime = 0;
        state.audioEl = audio;
        audio.onplay = () => {
          if (state.audioEl !== audio) return;
          state.ttsPhase = "playing";
          state.audioStatus = "음성 재생 중... (다시 누르면 중지)";
          updateTtsUi();
        };
        audio.onended = () => {
          if (state.audioEl !== audio) return;
          state.ttsPhase = "idle";
          state.audioStatus = "재생 완료 · 다시 듣기 가능";
          state.audioEl = null;
          updateTtsUi();
        };
        audio.onerror = () => {
          if (state.audioEl !== audio) return;
          state.audioEl = null;
          speakWithBrowserTts(text, lang, rate);
        };
        await audio.play();
        return;
      } catch {
        // Fall back to Web Speech API
      }
    }
    speakWithBrowserTts(text, lang, rate);
  }

  function waitForSpeechVoices(timeoutMs = 400) {
    return new Promise((resolve) => {
      if (!("speechSynthesis" in window)) {
        resolve([]);
        return;
      }
      const existing = window.speechSynthesis.getVoices();
      if (existing && existing.length > 0) {
        resolve(existing);
        return;
      }
      let settled = false;
      const done = () => {
        if (settled) return;
        settled = true;
        window.speechSynthesis.removeEventListener("voiceschanged", onChange);
        clearTimeout(timer);
        resolve(window.speechSynthesis.getVoices() || []);
      };
      const onChange = () => done();
      const timer = setTimeout(done, timeoutMs);
      window.speechSynthesis.addEventListener("voiceschanged", onChange);
    });
  }

  async function speakWithBrowserTts(text, lang, rate = 1.0) {
    if (!("speechSynthesis" in window)) {
      state.ttsPhase = "idle";
      state.audioStatus = "이 브라우저는 음성 합성을 지원하지 않습니다.";
      updateTtsUi();
      return;
    }
    const cleanText = sanitizeTtsTextForLang(text, lang);
    if (!cleanText) {
      state.ttsPhase = "idle";
      state.audioStatus = "재생할 대상 언어 텍스트가 없습니다.";
      updateTtsUi();
      return;
    }
    try {
      const voices = await waitForSpeechVoices(400);
      const targetLang = String(lang || "ja-JP").toLowerCase();
      const langPrefix = targetLang.startsWith("en") ? "en" : targetLang.startsWith("ja") ? "ja" : targetLang.split("-")[0];
      const exactMatch = voices.find((v) => String(v.lang || "").toLowerCase().replace("_", "-") === targetLang);
      const prefixMatch = voices.find((v) => String(v.lang || "").toLowerCase().startsWith(langPrefix));
      const matchedVoice = exactMatch || prefixMatch || null;

      if (!matchedVoice) {
        const langLabel = langPrefix === "ja" ? "일본어" : langPrefix === "en" ? "영어" : lang;
        state.ttsPhase = "idle";
        state.audioStatus = `오프라인 상태이며 일치하는 ${langLabel} 브라우저 음성이 없어 재생을 중단했습니다.`;
        updateTtsUi();
        return;
      }

      window.speechSynthesis.cancel();
      const utter = new SpeechSynthesisUtterance(cleanText);
      utter.voice = matchedVoice;
      utter.lang = matchedVoice.lang || lang || "ja-JP";
      utter.rate = rate;
      utter.onstart = () => {
        state.ttsPhase = "playing";
        state.audioStatus = "음성 재생 중... (다시 누르면 중지)";
        updateTtsUi();
      };
      utter.onend = () => {
        state.ttsPhase = "idle";
        state.audioStatus = "재생 완료 · 다시 듣기 가능";
        updateTtsUi();
      };
      utter.onerror = () => {
        state.ttsPhase = "idle";
        state.audioStatus = "음성 재생 실패 (다시 시도해 주세요)";
        updateTtsUi();
      };
      window.speechSynthesis.speak(utter);
    } catch {
      state.ttsPhase = "idle";
      state.audioStatus = "음성 재생 실패";
      updateTtsUi();
    }
  }

  function startWebSpeechFallback(q, targetLang, notice = "") {
    const SpeechRec = window.SpeechRecognition || window.webkitSpeechRecognition;
    if (!SpeechRec) {
      state.errorMsg = notice || "이 브라우저는 음성 인식을 지원하지 않습니다. 아래 직접 입력칸을 이용해 주세요.";
      render();
      return;
    }

    stopPlaybackAndMic();
    state.errorMsg = notice;
    const rec = new SpeechRec();
    rec.lang = targetLang;
    rec.interimResults = true;
    rec.continuous = false;
    rec.maxAlternatives = 1;

    rec.onstart = () => {
      state.isRecording = true;
      render();
    };
    rec.onresult = (event) => {
      let transcript = "";
      for (let i = 0; i < event.results.length; i++) {
        transcript += event.results[i][0].transcript;
      }
      const cleaned = sanitizeTranscriptForLang(transcript, targetLang);
      state.recognizedText = cleaned;
      state.textDraft = cleaned;
      const tEl = state.shadow?.querySelector("#sg-transcript");
      if (tEl) tEl.textContent = cleaned || "음성을 듣고 있습니다...";
      const inputEl = state.shadow?.querySelector("#sg-text-input");
      if (inputEl) inputEl.value = state.textDraft;
      const submitBtn = state.shadow?.querySelector("#sg-submit-btn");
      if (submitBtn) submitBtn.disabled = !state.textDraft.trim();
    };
    rec.onerror = (event) => {
      state.isRecording = false;
      const reason = event?.error || "unknown";
      state.errorMsg = reason === "not-allowed"
        ? "마이크 권한이 차단되었습니다. 아래 직접 입력칸을 사용하거나 무음 모드를 켜세요."
        : `음성 인식 오류 (${reason}). 아래 직접 입력칸을 사용할 수 있습니다.`;
      render();
    };
    rec.onend = () => {
      state.isRecording = false;
      render();
    };

    state.recognition = rec;
    try {
      rec.start();
    } catch {
      state.isRecording = false;
      state.errorMsg = "마이크를 시작할 수 없습니다. 아래 직접 입력칸을 이용해 주세요.";
      render();
    }
  }

  async function toggleSpeechRecognition(q) {
    const targetLang = getStrictTargetLang(q);

    // Stop active MediaRecorder -> send audio to local Whisper STT
    if (state.isRecording && state.mediaRecorder) {
      try {
        state.mediaRecorder.stop();
      } catch {
        stopPlaybackAndMic();
        render();
      }
      return;
    }

    // Stop active fallback Web Speech recognition
    if (state.isRecording && state.recognition) {
      try {
        state.recognition.stop();
      } catch {
        // Ignore
      }
      state.isRecording = false;
      render();
      return;
    }

    // Primary path: getUserMedia + MediaRecorder -> backend faster-whisper small
    if (navigator.mediaDevices?.getUserMedia && typeof MediaRecorder !== "undefined") {
      stopPlaybackAndMic();
      state.errorMsg = "";
      try {
        const stream = await navigator.mediaDevices.getUserMedia({
          audio: {
            echoCancellation: true,
            noiseSuppression: true,
            autoGainControl: true
          }
        });
        const mimeType = MediaRecorder.isTypeSupported("audio/webm;codecs=opus")
          ? "audio/webm;codecs=opus"
          : MediaRecorder.isTypeSupported("audio/webm")
            ? "audio/webm"
            : "";
        const recorder = mimeType ? new MediaRecorder(stream, { mimeType }) : new MediaRecorder(stream);
        state.mediaStream = stream;
        state.mediaRecorder = recorder;
        state.audioChunks = [];
        state.isRecording = true;

        recorder.ondataavailable = (ev) => {
          if (ev.data && ev.data.size > 0) {
            state.audioChunks.push(ev.data);
          }
        };

        recorder.onstop = async () => {
          cleanupVad();
          const chunks = state.audioChunks;
          const recordedType = recorder.mimeType || "audio/webm";
          if (state.mediaStream) {
            try {
              state.mediaStream.getTracks().forEach((t) => t.stop());
            } catch {
              // Ignore
            }
            state.mediaStream = null;
          }
          state.mediaRecorder = null;
          state.audioChunks = [];
          state.isRecording = false;
          state.isTranscribing = true;
          render();

          try {
            const blob = new Blob(chunks, { type: recordedType });
            const audio_base64 = await blobToBase64(blob);
            const res = await sendMessage({
              type: "TRANSCRIBE_STT",
              audio_base64,
              filename: "mic.webm",
              lang: targetLang
            });
            state.isTranscribing = false;

            if (res && res.ok && typeof res.transcript === "string") {
              const cleaned = sanitizeTranscriptForLang(res.transcript, targetLang);
              state.recognizedText = cleaned;
              state.textDraft = cleaned;
              if (res.low_volume_warning) {
                state.errorMsg = "마이크 입력 볼륨이 작게 감지되었습니다. 조금 더 크게 말해 보세요.";
              }
              render();
              return;
            }
            // Backend STT offline/unavailable (e.g. HTTP 503 embedded server) -> graceful Web Speech fallback
            const fallbackNotice = "로컬 Whisper STT 미지원 환경 — 브라우저 음성 인식 또는 직접 입력으로 전환합니다.";
            if (window.SpeechRecognition || window.webkitSpeechRecognition) {
              startWebSpeechFallback(q, targetLang, fallbackNotice);
            } else {
              state.errorMsg = fallbackNotice;
              render();
            }
          } catch {
            state.isTranscribing = false;
            state.errorMsg = "음성 처리 중 오류가 발생했습니다. 직접 입력칸을 사용할 수 있습니다.";
            render();
          }
        };

        recorder.start();
        // Attach WebAudio 2s post-speech silence auto-stop VAD
        try {
          const AudioCtx = window.AudioContext || window.webkitAudioContext;
          if (AudioCtx) {
            const audioCtx = new AudioCtx();
            const source = audioCtx.createMediaStreamSource(stream);
            const analyser = audioCtx.createAnalyser();
            analyser.fftSize = 512;
            source.connect(analyser);
            state.audioCtx = audioCtx;

            const bufLen = analyser.fftSize;
            const timeData = new Float32Array(bufLen);
            const byteFallback = new Uint8Array(bufLen);
            const startedAt = performance.now();
            let lastSpeechAt = startedAt;
            let speechDetected = false;
            let speechMs = 0;
            let noiseHpRms = 0.002;
            let noiseRawRms = 0.006;

            state.vadTimer = setInterval(() => {
              if (!state.isRecording || recorder.state === "inactive") {
                cleanupVad();
                return;
              }
              if (typeof analyser.getFloatTimeDomainData === "function") {
                analyser.getFloatTimeDomainData(timeData);
              } else {
                analyser.getByteTimeDomainData(byteFallback);
                for (let i = 0; i < bufLen; i++) {
                  timeData[i] = (byteFallback[i] - 128) / 128.0;
                }
              }

              let sum = 0;
              for (let i = 0; i < bufLen; i++) sum += timeData[i];
              const mean = sum / bufLen;

              let rawSq = 0;
              let hpSq = 0;
              for (let i = 0; i < bufLen; i++) {
                const v = timeData[i] - mean;
                rawSq += v * v;
                if (i > 0) {
                  const d = timeData[i] - timeData[i - 1];
                  hpSq += d * d;
                }
              }
              const rawRms = Math.sqrt(rawSq / bufLen);
              const hpRms = Math.sqrt(hpSq / Math.max(1, bufLen - 1));

              const isVoice =
                hpRms > Math.max(0.004, noiseHpRms * 2.6) ||
                rawRms > Math.max(0.015, noiseRawRms * 2.8);

              const now = performance.now();
              if (isVoice) {
                lastSpeechAt = now;
                speechMs += 100;
                if (!speechDetected && speechMs >= 120) {
                  speechDetected = true;
                  const tEl = state.shadow?.querySelector("#sg-transcript");
                  if (tEl && !state.recognizedText) {
                    tEl.textContent = "음성 감지됨 · 말을 멈추고 2초 뒤 자동으로 변환해 입력합니다...";
                  }
                }
              } else if (!speechDetected) {
                noiseHpRms = Math.min(0.02, Math.max(0.0008, noiseHpRms * 0.85 + hpRms * 0.15));
                noiseRawRms = Math.min(0.035, Math.max(0.002, noiseRawRms * 0.85 + rawRms * 0.15));
              }

              const shouldStop =
                (speechDetected && now - lastSpeechAt >= 2000) ||
                (!speechDetected && now - startedAt >= 6000) ||
                now - startedAt >= 15000;

              if (shouldStop) {
                cleanupVad();
                try {
                  if (recorder.state !== "inactive") {
                    recorder.stop();
                  }
                } catch {
                  // Ignore
                }
              }
            }, 100);
          }
        } catch {
          cleanupVad();
        }
        render();
        return;
      } catch (err) {
        stopPlaybackAndMic();
        if (err && err.name === "NotAllowedError") {
          state.errorMsg = "마이크 권한이 차단되었습니다. 아래 직접 입력칸을 사용하거나 무음 모드를 켜세요.";
          render();
          return;
        }
        // Fallback to Web Speech API if MediaRecorder fails
      }
    }

    startWebSpeechFallback(q, targetLang);
  }

  async function submitAnswer({ user_answer = null, self_grade = null, spoken_transcript = null, dont_know = false }) {
    const q = currentQuestion();
    if (!q || state.isLoading) return;
    stopPlaybackAndMic();
    state.isLoading = true;
    state.errorMsg = "";
    render();

    const elapsed_ms = Math.max(0, Date.now() - (state.questionStartedAt || Date.now()));
    const res = await sendMessage({
      type: "SUBMIT_QUIZ",
      payload: {
        question_id: q.id,
        user_answer,
        self_grade,
        spoken_transcript,
        dont_know: Boolean(dont_know),
        elapsed_ms
      }
    });

    state.isLoading = false;
    if (!res || res.ok === false) {
      state.errorMsg = "채점 요청 중 오류가 발생했습니다. 다시 시도해 주세요.";
      render();
      return;
    }

    state.solvedIds.push(q.id);
    state.submitResult = res;
    state.phase = "result";
    render();
  }

  async function handleNextOrUnlock() {
    const required = state.gate?.required_questions || 1;
    if (state.currentIndex + 1 < required && state.currentIndex + 1 < state.questions.length) {
      state.currentIndex += 1;
      state.phase = "solving";
      state.submitResult = null;
      resetQuestionInputs(currentQuestion());
      render();
      return;
    }

    // Completed all required questions -> unlock!
    state.isLoading = true;
    render();
    const duration = state.gate?.unlock_duration_minutes || 15;
    const unlocked = await sendMessage({
      type: "UNLOCK_GATE",
      domain: state.gate?.target || state.domain,
      solved_question_ids: state.solvedIds,
      duration_minutes: duration
    });
    state.isLoading = false;
    state.gate = { ...(state.gate || {}), ...(unlocked || {}), unlocked: true };
    closeModalShell();
  }

  async function handleSkip() {
    if (state.isLoading) return;
    stopPlaybackAndMic();
    state.isLoading = true;
    render();
    const res = await sendMessage({
      type: "SKIP_GATE",
      domain: state.gate?.target || state.domain,
      reason: "user_skip"
    });
    state.isLoading = false;
    state.roastInfo = res || {
      roast_message: "건너뛰기 기록 완료! 15분 뒤에 더 매운 문제로 돌아옵니다.",
      today_skip_count: 1
    };
    state.phase = "roast";
    render();

    setTimeout(() => {
      state.gate = { ...(state.gate || {}), ...(res || {}), unlocked: true };
      closeModalShell();
    }, 2500);
  }

  async function swapAudioQuestionIfNeeded() {
    const q = currentQuestion();
    if (
      state.silentMode &&
      state.phase === "solving" &&
      q &&
      (q.question_type === "listening" || q.question_type === "speaking")
    ) {
      stopPlaybackAndMic();
      state.isLoading = true;
      render();
      const quizRes = await sendMessage({
        type: "GET_QUIZ",
        count: 1,
        category: state.gateCategory,
        subject: state.gateSubject,
        part: state.gatePart,
        silent_mode: true
      });
      state.isLoading = false;
      if (quizRes?.questions?.length > 0) {
        state.questions[state.currentIndex] = quizRes.questions[0];
        resetQuestionInputs(currentQuestion());
      }
    }
  }

  async function handleToggleSilentMode() {
    const nextEnabled = !state.silentMode;
    const silentRes = await sendMessage({
      type: "SET_SILENT_MODE",
      enabled: nextEnabled,
      duration_minutes: 60
    });
    state.silentMode = Boolean(silentRes?.active);
    await swapAudioQuestionIfNeeded();
    render();
  }

  function buildHeaderHtml() {
    const level = state.gate?.escalation_level || 1;
    const required = state.gate?.required_questions || state.questions.length || 1;
    const currentDisplay = Math.min(state.currentIndex + 1, required);
    const pct = state.phase === "result"
      ? Math.round((currentDisplay / required) * 100)
      : Math.round(((currentDisplay - 1) / required) * 100);
    const levelCls = level >= 3 ? "level-3" : level === 2 ? "level-2" : "level-1";

    return `
      <div class="sg-header">
        <div class="sg-title-group">
          <div class="sg-badges">
            <span class="sg-badge sg-badge-escalation ${levelCls}">
              ${escapeHtml(escalationLabel(level, required))}
            </span>
            <span class="sg-badge sg-badge-domain">${escapeHtml(state.gate?.target || state.domain)}</span>
            ${state.gate?.online === false ? `<span class="sg-badge sg-badge-offline">오프라인 캐시</span>` : ""}
          </div>
        </div>
        <div class="sg-progress-wrap">
          <span class="sg-progress-text">${currentDisplay} / ${required}</span>
          <div class="sg-progress-bar">
            <div class="sg-progress-fill" style="width:${pct}%"></div>
          </div>
        </div>
      </div>
    `;
  }

  function hasWordBlockReadings(q) {
    return Boolean(
      q &&
      q.word_block_readings &&
      typeof q.word_block_readings === "object" &&
      Object.keys(q.word_block_readings).length > 0
    );
  }

  function renderWordBlockLabel(token, q) {
    const reading = q?.word_block_readings?.[token];
    if (state.showFurigana && reading && reading !== token) {
      return `<ruby>${escapeHtml(token)}<rt>${escapeHtml(reading)}</rt></ruby>`;
    }
    return escapeHtml(token);
  }

  const LANGUAGE_PART_OPTIONS = [
    ["", "전체 골고루"],
    ["vocab", "단어·어휘"],
    ["idiom", "관용어·숙어"],
    ["proverb", "속담·격언"],
    ["grammar", "문법·구문"],
    ["particle", "조사·전치사"],
    ["conversation", "실전 회화·취미"]
  ];

  function languagePartLabel(part, subjectCode) {
    if (!part) return "";
    if (part === "particle") {
      if (subjectCode === "Japanese") return "조사";
      if (subjectCode === "English") return "전치사·접속사";
      return "조사·전치사";
    }
    const found = LANGUAGE_PART_OPTIONS.find(([k]) => k === part);
    return found ? found[1] : part;
  }

  function buildCategoryBarHtml() {
    const cat = state.gateCategory || "all";
    const subj = state.gateSubject || "";
    const part = state.gatePart || "";

    let subRowHtml = "";
    if (cat === "language") {
      const particleText = subj === "Japanese" ? "조사" : subj === "English" ? "전치사·접속사" : "조사·전치사";
      subRowHtml = `
        <div class="sg-cat-row">
          <button type="button" class="sg-cat-pill sub ${!subj ? "active" : ""}" data-gate-subj="">언어 전체</button>
          <button type="button" class="sg-cat-pill sub ${subj === "English" ? "active" : ""}" data-gate-subj="English">영어</button>
          <button type="button" class="sg-cat-pill sub ${subj === "Japanese" ? "active" : ""}" data-gate-subj="Japanese">일본어</button>
          <span class="sg-cat-divider" aria-hidden="true"></span>
          ${LANGUAGE_PART_OPTIONS.map(([k, lbl]) => {
            const text = k === "particle" ? particleText : lbl;
            return `<button type="button" class="sg-cat-pill part ${part === k ? "active" : ""}" data-gate-part="${k}">${escapeHtml(text)}</button>`;
          }).join("")}
        </div>
      `;
    } else if (cat === "major") {
      subRowHtml = `
        <div class="sg-cat-row">
          <button type="button" class="sg-cat-pill sub ${!subj ? "active" : ""}" data-gate-subj="">전공 전체</button>
          <button type="button" class="sg-cat-pill sub ${subj === "CS" ? "active" : ""}" data-gate-subj="CS">컴퓨터공학</button>
          <button type="button" class="sg-cat-pill sub ${subj === "Physics" ? "active" : ""}" data-gate-subj="Physics">물리학</button>
          <button type="button" class="sg-cat-pill sub ${subj === "Quantum" ? "active" : ""}" data-gate-subj="Quantum">양자컴퓨터</button>
        </div>
      `;
    }

    return `
      <div class="sg-cat-bar">
        <div class="sg-cat-row">
          <button type="button" class="sg-cat-pill ${cat === "all" ? "active" : ""}" data-gate-cat="all">전체</button>
          <button type="button" class="sg-cat-pill ${cat === "language" ? "active" : ""}" data-gate-cat="language">언어</button>
          <button type="button" class="sg-cat-pill ${cat === "major" ? "active" : ""}" data-gate-cat="major">전공</button>
        </div>
        ${subRowHtml}
      </div>
    `;
  }

  async function applyGateCategoryFilter({ category, subject, part }) {
    state.gateCategory = category;
    state.gateSubject = subject;
    state.gatePart = category === "language" ? part : "";

    await sendMessage({
      type: "SAVE_GATE_CATEGORY",
      gate_category: state.gateCategory,
      gate_subject: state.gateSubject,
      gate_part: state.gatePart
    });

    stopPlaybackAndMic();
    state.isLoading = true;
    state.phase = "loading";
    render();

    const required = Math.max(1, Number(state.gate?.required_questions || 1));
    const remaining = Math.max(1, required - state.currentIndex);
    const quizRes = await sendMessage({
      type: "GET_QUIZ",
      count: remaining,
      category: state.gateCategory,
      subject: state.gateSubject,
      part: state.gatePart,
      silent_mode: state.silentMode
    });
    const newQs = Array.isArray(quizRes?.questions) ? quizRes.questions : [];
    if (newQs.length > 0) {
      state.questions = [
        ...state.questions.slice(0, state.currentIndex),
        ...newQs
      ];
    }
    state.isLoading = false;
    state.phase = "solving";
    state.submitResult = null;
    resetQuestionInputs(currentQuestion());
    render();
  }

  function bindCategoryEvents(mount) {
    mount.querySelectorAll("[data-gate-cat]").forEach((btn) => {
      btn.addEventListener("click", () => {
        const nextCat = btn.getAttribute("data-gate-cat") || "all";
        applyGateCategoryFilter({ category: nextCat, subject: "", part: "" });
      });
    });
    mount.querySelectorAll("[data-gate-subj]").forEach((btn) => {
      btn.addEventListener("click", () => {
        const nextSubj = btn.getAttribute("data-gate-subj") || "";
        applyGateCategoryFilter({
          category: state.gateCategory,
          subject: nextSubj,
          part: state.gateCategory === "language" ? state.gatePart : ""
        });
      });
    });
    mount.querySelectorAll("[data-gate-part]").forEach((btn) => {
      btn.addEventListener("click", () => {
        const nextPart = btn.getAttribute("data-gate-part") || "";
        applyGateCategoryFilter({
          category: "language",
          subject: state.gateSubject,
          part: nextPart
        });
      });
    });
  }

  function buildToolbarHtml(q) {
    const typeLabel = QUESTION_TYPE_LABELS[q.question_type] || q.question_type;
    const partText = q.language_part ? languagePartLabel(q.language_part, q.subject_code) : "";
    const hasBlockRuby = hasWordBlockReadings(q);
    const hasReadingFurigana =
      Boolean(q.furigana_prompt) &&
      q.question_type !== "listening" &&
      q.question_type !== "word_blocks";
    const showFuriganaToggle = hasBlockRuby || hasReadingFurigana;
    const hasHint = Boolean(q.hint && String(q.hint).trim());
    const sourceCount = Number(q.independent_source_count || q.source_count || 0);
    const providers = Array.isArray(q.source_providers) ? q.source_providers.filter(Boolean) : [];
    const verifiedBadge = sourceCount >= 2 && providers.length > 0
      ? `<span class="sg-pill sg-pill-verified">✓ 교차 검증 · 독립 출처 ${sourceCount}곳 (${escapeHtml(providers.join(" · "))})</span>`
      : "";

    return `
      <div class="sg-toolbar">
        <div class="sg-meta-pills">
          <span class="sg-pill">${escapeHtml(q.subject_name || q.subject_code)}</span>
          ${partText ? `<span class="sg-pill sg-pill-part">${escapeHtml(partText)}</span>` : ""}
          <span class="sg-pill sg-pill-type">${escapeHtml(typeLabel)}</span>
          ${verifiedBadge}
        </div>
        <div class="sg-tool-actions">
          ${hasHint ? `
            <button type="button" id="sg-hint-btn" class="sg-chip-btn ${state.showHint ? "active" : ""}">
              ${state.showHint ? "힌트 숨기기" : "힌트 보기"}
            </button>
          ` : ""}
          ${showFuriganaToggle ? `
            <button type="button" id="sg-furigana-btn" class="sg-chip-btn ${state.showFurigana ? "active" : ""}">
              한자 후리가나 ${state.showFurigana ? "ON" : "OFF"}
            </button>
          ` : ""}
          <button type="button" id="sg-silent-btn" class="sg-chip-btn ${state.silentMode ? "active" : ""}">
            ${state.silentMode ? "🔇 무음 모드 켜짐 (1h)" : "지금은 말 못 해 (1시간 무음 모드)"}
          </button>
        </div>
      </div>
    `;
  }

  function buildInteractionHtml(q) {
    const type = q.question_type;

    if (type === "mcq") {
      const choices = Array.isArray(q.choices) ? q.choices : [];
      const order = state.choiceOrder.length === choices.length
        ? state.choiceOrder
        : choices.map((_, i) => i);
      return `
        <div class="sg-choices">
          ${order.map((origIdx, pos) => `
            <button type="button" class="sg-choice-btn" data-choice-idx="${origIdx}">
              <span class="sg-choice-key">${pos + 1}</span>
              <span>${escapeHtml(choices[origIdx])}</span>
            </button>
          `).join("")}
        </div>
      `;
    }

    if (type === "word_blocks") {
      const blocks = Array.isArray(q.word_blocks) ? q.word_blocks : [];
      const selectedTokens = state.selectedWordIndices.map((i) => blocks[i]);
      const availableIndices = state.wordBankOrder.filter((i) => !state.selectedWordIndices.includes(i));
      return `
        <div class="sg-wb-section">
          <div>
            <div class="sg-wb-label">조립한 문장 (탭해서 빼기)</div>
            <div class="sg-wb-answer" id="sg-wb-answer">
              ${selectedTokens.length === 0
                ? `<span class="sg-wb-placeholder">아래 단어 블록을 순서대로 눌러 문장을 완성하세요</span>`
                : state.selectedWordIndices.map((bankIdx) => `
                    <button type="button" class="sg-wb-chip in-answer" draggable="true" data-remove-idx="${bankIdx}">
                      ${renderWordBlockLabel(blocks[bankIdx], q)}
                    </button>
                  `).join("")}
            </div>
          </div>
          <div>
            <div class="sg-wb-label">단어 블록 (함정 블록 포함 · 탭하거나 끌어다 놓기)</div>
            <div class="sg-wb-bank" id="sg-wb-bank">
              ${availableIndices.map((bankIdx) => `
                <button type="button" class="sg-wb-chip" draggable="true" data-add-idx="${bankIdx}">
                  ${renderWordBlockLabel(blocks[bankIdx], q)}
                </button>
              `).join("")}
            </div>
          </div>
          <div class="sg-footer-right">
            <button type="button" id="sg-wb-clear" class="sg-btn-secondary">초기화</button>
            <button type="button" id="sg-submit-btn" class="sg-btn-primary" ${selectedTokens.length === 0 ? "disabled" : ""}>
              정답 제출
            </button>
          </div>
        </div>
      `;
    }

    if (type === "listening") {
      const hasChoices = Array.isArray(q.choices) && q.choices.length > 0;
      const hasBlocks = Array.isArray(q.word_blocks) && q.word_blocks.length > 0;
      let answerUi = "";
      if (hasChoices) {
        const order = state.choiceOrder.length === q.choices.length
          ? state.choiceOrder
          : q.choices.map((_, i) => i);
        answerUi = `
          <div class="sg-choices">
            ${order.map((origIdx, pos) => `
              <button type="button" class="sg-choice-btn" data-choice-idx="${origIdx}">
                <span class="sg-choice-key">${pos + 1}</span>
                <span>${escapeHtml(q.choices[origIdx])}</span>
              </button>
            `).join("")}
          </div>
        `;
      } else if (hasBlocks) {
        const blocks = q.word_blocks;
        const selectedTokens = state.selectedWordIndices.map((i) => blocks[i]);
        const availableIndices = state.wordBankOrder.filter((i) => !state.selectedWordIndices.includes(i));
        answerUi = `
          <div class="sg-wb-section">
            <div class="sg-wb-answer" id="sg-wb-answer">
              ${selectedTokens.length === 0
                ? `<span class="sg-wb-placeholder">들린 내용에 맞는 블록을 탭하거나 끌어다 놓으세요</span>`
                : state.selectedWordIndices.map((bankIdx) => `
                    <button type="button" class="sg-wb-chip in-answer" draggable="true" data-remove-idx="${bankIdx}">
                      ${renderWordBlockLabel(blocks[bankIdx], q)}
                    </button>
                  `).join("")}
            </div>
            <div class="sg-wb-bank" id="sg-wb-bank">
              ${availableIndices.map((bankIdx) => `
                <button type="button" class="sg-wb-chip" draggable="true" data-add-idx="${bankIdx}">
                  ${renderWordBlockLabel(blocks[bankIdx], q)}
                </button>
              `).join("")}
            </div>
            <div class="sg-footer-right">
              <button type="button" id="sg-wb-clear" class="sg-btn-secondary">초기화</button>
              <button type="button" id="sg-submit-btn" class="sg-btn-primary" ${selectedTokens.length === 0 ? "disabled" : ""}>
                정답 제출
              </button>
            </div>
          </div>
        `;
      } else {
        answerUi = `
          <div class="sg-input-row">
            <input type="text" id="sg-text-input" class="sg-text-input" placeholder="들린 문장이나 뜻을 입력하세요 (Enter 제출)" value="${escapeHtml(state.textDraft)}" autocomplete="off" />
            <div class="sg-footer-right">
              <button type="button" id="sg-submit-btn" class="sg-btn-primary" ${state.textDraft.trim() ? "" : "disabled"}>정답 제출</button>
            </div>
          </div>
        `;
      }

      const playBtnText = state.ttsPhase === "loading"
        ? "⏳ 음성 준비 중..."
        : state.ttsPhase === "playing"
          ? "⏹ 중지"
          : "🔊 듣기 / 다시 듣기";
      return `
        <div class="sg-audio-panel">
          <button type="button" id="sg-play-btn" class="sg-btn-primary">${playBtnText}</button>
          <button type="button" id="sg-slow-btn" class="sg-btn-secondary">🐢 0.8x 느리게</button>
          <span class="sg-audio-status" id="sg-audio-status">
            ${eqBarsHtml(state.ttsPhase)}
            <span id="sg-audio-status-text">${escapeHtml(state.audioStatus || "버튼을 눌러 음성을 재생하세요")}</span>
          </span>
        </div>
        ${answerUi}
      `;
    }

    if (type === "speaking") {
      const hasMediaRec = Boolean(navigator.mediaDevices?.getUserMedia && typeof MediaRecorder !== "undefined");
      const hasStt = hasMediaRec || Boolean(window.SpeechRecognition || window.webkitSpeechRecognition);
      const targetLang = getStrictTargetLang(q);
      const micLabel = state.isTranscribing
        ? "⏳ Whisper 인식 중..."
        : state.isRecording
          ? "⏹ 듣는 중... (2초 무음 시 자동 입력)"
          : `🎤 마이크로 말하기 (${targetLang === "en-US" ? "EN 고정" : "JA 고정"})`;
      const speakPlayText = state.ttsPhase === "loading"
        ? "⏳ 음성 준비 중..."
        : state.ttsPhase === "playing"
          ? "⏹ 중지"
          : "🔊 원어민 발음 듣기";
      return `
        <div class="sg-speaking-panel">
          <div class="sg-mic-row">
            <button type="button" id="sg-mic-btn" class="sg-mic-btn ${state.isRecording ? "recording" : ""}" ${state.isTranscribing ? "disabled" : ""}>
              ${micLabel}
            </button>
            <button type="button" id="sg-play-btn" class="sg-btn-secondary">${speakPlayText}</button>
            ${eqBarsHtml(state.ttsPhase)}
          </div>
          <div class="sg-transcript" id="sg-transcript">
            ${state.isTranscribing
              ? "로컬 Whisper 모델로 음성을 변환하고 있습니다..."
              : state.recognizedText
                ? escapeHtml(state.recognizedText)
                : hasStt
                  ? "인식된 음성이 여기에 표시됩니다."
                  : "현재 브라우저는 음성 인식을 지원하지 않습니다. 아래 직접 입력칸을 사용하세요."}
          </div>
          <div class="sg-input-row">
            <input type="text" id="sg-text-input" class="sg-text-input" placeholder="마이크 사용이 어려우면 직접 입력하세요 (Enter 제출)" value="${escapeHtml(state.textDraft)}" autocomplete="off" />
            <div class="sg-footer-right">
              <button type="button" id="sg-submit-btn" class="sg-btn-primary" ${state.textDraft.trim() ? "" : "disabled"}>
                제출하기
              </button>
            </div>
          </div>
        </div>
      `;
    }

    if (type === "self_grade") {
      if (!state.solutionRevealed) {
        return `
          <div class="sg-input-row">
            <button type="button" id="sg-reveal-btn" class="sg-btn-primary">풀이 / 정답 확인</button>
          </div>
        `;
      }
      return `
        <div class="sg-solution-box">${escapeHtml(q.self_grade_solution || "해설이 없습니다.")}</div>
        <div class="sg-grade-row">
          <button type="button" class="sg-grade-btn sg-grade-good" data-self-grade="good">맞음 (good)</button>
          <button type="button" class="sg-grade-btn sg-grade-hard" data-self-grade="hard">애매함 (hard)</button>
          <button type="button" class="sg-grade-btn sg-grade-again" data-self-grade="again">틀림 (again)</button>
        </div>
      `;
    }

    // Default: short_answer
    return `
      <div class="sg-input-row">
        <input type="text" id="sg-text-input" class="sg-text-input" placeholder="정답을 입력하세요 (Enter 제출)" value="${escapeHtml(state.textDraft)}" autocomplete="off" />
        <div class="sg-footer-right">
          <button type="button" id="sg-submit-btn" class="sg-btn-primary" ${state.textDraft.trim() ? "" : "disabled"}>정답 제출</button>
        </div>
      </div>
    `;
  }

  function buildResultHtml() {
    const r = state.submitResult || {};
    const q = currentQuestion() || {};
    const isCorrect = Boolean(r.is_correct);
    const isDontKnow = Boolean(r.is_dont_know);
    const bannerClass = isDontKnow ? "dont-know" : isCorrect ? "correct" : "wrong";
    const bannerText = isDontKnow
      ? "🤔 모르겠음 · 오답 집계 없이 복습장에 등록됨"
      : isCorrect
        ? "✅ 정답입니다!"
        : "❌ 아쉽습니다!";
    const required = state.gate?.required_questions || state.questions.length || 1;
    const isLast = state.currentIndex + 1 >= required || state.currentIndex + 1 >= state.questions.length;
    const duration = state.gate?.unlock_duration_minutes || 15;
    const simPct = typeof r.similarity_score === "number"
      ? `${Math.round(r.similarity_score * 100)}%`
      : null;
    const reminderMsg = r.history_reminder?.message || "기록이 저장되었습니다.";
    const refs = Array.isArray(r.references) ? r.references : [];
    const consensusNote = typeof r.consensus_note === "string" ? r.consensus_note.trim() : "";
    const sourcesHtml = (refs.length > 0 || consensusNote) ? `
      <div class="sg-sources-card">
        <div class="sg-sources-title">🔎 검증된 복수 출처 & 일치 근거${refs.length > 0 ? ` (${refs.length}곳)` : ""}</div>
        ${consensusNote ? `<div class="sg-consensus-note">${escapeHtml(consensusNote)}</div>` : ""}
        ${refs.length > 0 ? `
          <div class="sg-source-list">
            ${refs.map((ref) => {
              const safeUrl = safeHttpUrl(ref?.url);
              const titleHtml = safeUrl
                ? `<a class="sg-source-link" href="${escapeHtml(safeUrl)}" target="_blank" rel="noopener noreferrer">${escapeHtml(ref?.title || safeUrl)}</a>`
                : `<span>${escapeHtml(ref?.title || "")}</span>`;
              return `
                <div class="sg-source-item">
                  <div class="sg-source-head">
                    <span class="sg-source-provider">${escapeHtml(ref?.provider || "출처")}</span>
                    ${titleHtml}
                  </div>
                  ${ref?.snippet ? `<div class="sg-source-snippet">${escapeHtml(ref.snippet)}</div>` : ""}
                </div>
              `;
            }).join("")}
          </div>
        ` : ""}
      </div>
    ` : "";

    return `
      <div class="sg-result-box">
        <div class="sg-result-banner ${bannerClass}">
          <span>${bannerText}</span>
          ${simPct && !isDontKnow && (q.question_type === "speaking" || q.question_type === "short_answer")
            ? `<span style="font-size:13px;opacity:0.9;">유사도 ${simPct}</span>`
            : ""}
        </div>

        <div class="sg-history-banner">
          <span>📌</span>
          <span>${escapeHtml(reminderMsg)}</span>
        </div>

        <div class="sg-answer-detail">
          ${q.question_type === "listening" && q.tts_text ? `
            <div>
              <div class="sg-detail-label">원문 (제출 후 공개)</div>
              <div class="sg-detail-value">${escapeHtml(q.tts_text)}</div>
            </div>
          ` : ""}
          <div>
            <div class="sg-detail-label">정답</div>
            <div class="sg-detail-value">${escapeHtml(r.correct_answer || "")}</div>
          </div>
          ${r.explanation ? `
            <div>
              <div class="sg-detail-label">해설</div>
              <div class="sg-detail-exp">${escapeHtml(r.explanation)}</div>
            </div>
          ` : ""}
        </div>

        ${sourcesHtml}

        <div class="sg-footer">
          <button type="button" id="sg-skip-btn" class="sg-btn-skip">오늘은 무시하기 (건너뛰기)</button>
          <button type="button" id="sg-next-btn" class="sg-btn-primary">
            ${isLast ? `사이트 열기 (${duration}분)` : "다음 문제 →"}
          </button>
        </div>
      </div>
    `;
  }

  function render() {
    if (!state.shadow) return;
    const mount = state.shadow.querySelector("#sg-mount");
    if (!mount) return;

    if (state.phase === "roast") {
      const roastMsg = state.roastInfo?.roast_message || "건너뛰기가 기록되었습니다.";
      const skipCount = state.roastInfo?.today_skip_count;
      mount.innerHTML = `
        <div class="sg-backdrop">
          <div class="sg-card">
            <div class="sg-roast-view">
              <div class="sg-roast-emoji">😤</div>
              <h2 class="sg-roast-title">건너뛰기 기록됨${skipCount ? ` (오늘 ${skipCount}회째)` : ""}</h2>
              <p class="sg-roast-msg">${escapeHtml(roastMsg)}</p>
              <div class="sg-roast-sub">잠시 후 15분 동안 사이트가 열립니다...</div>
            </div>
          </div>
        </div>
      `;
      return;
    }

    if (state.isLoading || state.phase === "loading") {
      mount.innerHTML = `
        <div class="sg-backdrop">
          <div class="sg-card">
            <div class="sg-loading">문제를 준비하고 있습니다...</div>
          </div>
        </div>
      `;
      return;
    }

    const q = currentQuestion();
    if (!q) {
      mount.innerHTML = `
        <div class="sg-backdrop">
          <div class="sg-card">
            <div class="sg-loading">불러올 문제가 없습니다.</div>
            <div class="sg-footer">
              <button type="button" id="sg-skip-btn" class="sg-btn-skip">임시로 열기</button>
            </div>
          </div>
        </div>
      `;
      mount.querySelector("#sg-skip-btn")?.addEventListener("click", handleSkip);
      return;
    }

    if (state.phase === "result") {
      mount.innerHTML = `
        <div class="sg-backdrop">
          <div class="sg-card">
            ${buildHeaderHtml()}
            ${buildResultHtml()}
          </div>
        </div>
      `;
      mount.querySelector("#sg-next-btn")?.addEventListener("click", handleNextOrUnlock);
      mount.querySelector("#sg-skip-btn")?.addEventListener("click", handleSkip);
      return;
    }

    const showListeningHiddenNotice = q.question_type === "listening";
    const promptTrimmed = String(q.prompt || "").trim();
    const ttsTrimmed = String(q.tts_text || "").trim();
    const displayPrompt = showListeningHiddenNotice
      ? (promptTrimmed && promptTrimmed !== ttsTrimmed ? q.prompt : "음성을 듣고 알맞은 답을 선택하세요.")
      : q.prompt;
    mount.innerHTML = `
      <div class="sg-backdrop">
        <div class="sg-card">
          ${buildHeaderHtml()}
          ${buildCategoryBarHtml()}
          ${buildToolbarHtml(q)}
          <div class="sg-question-box">
            <div class="sg-prompt">${renderPromptWithCode(displayPrompt)}</div>
            ${showListeningHiddenNotice
              ? `<div class="sg-hidden-notice">원문 텍스트는 정답 제출 후 공개됩니다.</div>`
              : state.showFurigana && q.furigana_prompt && q.question_type !== "word_blocks"
                ? `<div class="sg-furigana">${escapeHtml(q.furigana_prompt)}</div>`
                : ""}
            ${state.showHint && q.hint
              ? `<div class="sg-hint-box"><span class="sg-hint-label">💡 힌트</span><span>${escapeHtml(q.hint)}</span></div>`
              : ""}
          </div>
          ${state.errorMsg ? `<div class="sg-error">${escapeHtml(state.errorMsg)}</div>` : ""}
          ${buildInteractionHtml(q)}
          <div class="sg-footer">
            <div style="display:flex;align-items:center;gap:8px;flex-wrap:wrap;">
              <button type="button" id="sg-skip-btn" class="sg-btn-skip">오늘은 무시하기 (건너뛰기)</button>
              <button type="button" id="sg-dont-know-btn" class="sg-btn-dont-know">🤔 모르겠습니다</button>
            </div>
            <div class="sg-footer-right">
              <span style="font-size:12px;color:#64748b;">정답 제출 후 해설 & 과거 이력 확인</span>
            </div>
          </div>
        </div>
      </div>
    `;

    bindSolvingEvents(mount, q);
  }

  function bindSolvingEvents(mount, q) {
    bindCategoryEvents(mount);
    mount.querySelector("#sg-hint-btn")?.addEventListener("click", () => {
      state.showHint = !state.showHint;
      render();
    });
    mount.querySelector("#sg-furigana-btn")?.addEventListener("click", () => {
      state.showFurigana = !state.showFurigana;
      render();
    });
    mount.querySelector("#sg-silent-btn")?.addEventListener("click", handleToggleSilentMode);
    mount.querySelector("#sg-skip-btn")?.addEventListener("click", handleSkip);
    mount.querySelector("#sg-dont-know-btn")?.addEventListener("click", () => {
      submitAnswer({ dont_know: true });
    });

    mount.querySelectorAll(".sg-choice-btn").forEach((btn) => {
      btn.addEventListener("click", () => {
        const idx = Number(btn.getAttribute("data-choice-idx"));
        const choice = (q.choices || [])[idx];
        if (choice !== undefined) {
          submitAnswer({ user_answer: choice });
        }
      });
    });

    mount.querySelectorAll("[data-add-idx]").forEach((btn) => {
      btn.addEventListener("click", () => {
        const idx = Number(btn.getAttribute("data-add-idx"));
        if (!state.selectedWordIndices.includes(idx)) {
          state.selectedWordIndices.push(idx);
          render();
        }
      });
    });

    mount.querySelectorAll("[data-remove-idx]").forEach((btn) => {
      btn.addEventListener("click", () => {
        const idx = Number(btn.getAttribute("data-remove-idx"));
        state.selectedWordIndices = state.selectedWordIndices.filter((i) => i !== idx);
        render();
      });
    });

    // HTML5 drag-and-drop alongside click-to-toggle for word blocks
    mount.querySelectorAll(".sg-wb-chip[draggable='true']").forEach((chip) => {
      chip.addEventListener("dragstart", (e) => {
        const addIdx = chip.getAttribute("data-add-idx");
        const removeIdx = chip.getAttribute("data-remove-idx");
        if (e.dataTransfer) {
          e.dataTransfer.effectAllowed = "move";
          if (addIdx !== null) {
            e.dataTransfer.setData("text/plain", `add:${addIdx}`);
          } else if (removeIdx !== null) {
            e.dataTransfer.setData("text/plain", `remove:${removeIdx}`);
          }
        }
      });
    });

    const answerZone = mount.querySelector("#sg-wb-answer");
    if (answerZone) {
      answerZone.addEventListener("dragover", (e) => {
        e.preventDefault();
        answerZone.classList.add("drag-over");
      });
      answerZone.addEventListener("dragleave", () => {
        answerZone.classList.remove("drag-over");
      });
      answerZone.addEventListener("drop", (e) => {
        e.preventDefault();
        answerZone.classList.remove("drag-over");
        const payload = e.dataTransfer?.getData("text/plain") || "";
        if (payload.startsWith("add:")) {
          const idx = Number(payload.slice(4));
          if (!Number.isNaN(idx) && !state.selectedWordIndices.includes(idx)) {
            state.selectedWordIndices.push(idx);
            render();
          }
        }
      });
    }

    const bankZone = mount.querySelector("#sg-wb-bank");
    if (bankZone) {
      bankZone.addEventListener("dragover", (e) => {
        e.preventDefault();
        bankZone.classList.add("drag-over");
      });
      bankZone.addEventListener("dragleave", () => {
        bankZone.classList.remove("drag-over");
      });
      bankZone.addEventListener("drop", (e) => {
        e.preventDefault();
        bankZone.classList.remove("drag-over");
        const payload = e.dataTransfer?.getData("text/plain") || "";
        if (payload.startsWith("remove:")) {
          const idx = Number(payload.slice(7));
          if (!Number.isNaN(idx)) {
            state.selectedWordIndices = state.selectedWordIndices.filter((i) => i !== idx);
            render();
          }
        }
      });
    }

    mount.querySelector("#sg-wb-clear")?.addEventListener("click", () => {
      state.selectedWordIndices = [];
      render();
    });

    const inputEl = mount.querySelector("#sg-text-input");
    const submitBtn = mount.querySelector("#sg-submit-btn");
    if (inputEl) {
      let lastCompositionEndAt = 0;
      inputEl.addEventListener("compositionend", () => {
        lastCompositionEndAt = Date.now();
      });
      inputEl.addEventListener("input", () => {
        state.textDraft = inputEl.value;
        if (submitBtn) submitBtn.disabled = !state.textDraft.trim();
      });
      inputEl.addEventListener("keydown", (e) => {
        e.stopPropagation();
        if (e.isComposing || e.keyCode === 229 || (Date.now() - lastCompositionEndAt < 100)) {
          return;
        }
        if (e.key === "Enter" && state.textDraft.trim()) {
          e.preventDefault();
          if (q.question_type === "speaking") {
            submitAnswer({
              spoken_transcript: state.recognizedText || state.textDraft.trim(),
              user_answer: state.textDraft.trim()
            });
          } else {
            submitAnswer({ user_answer: state.textDraft.trim() });
          }
        }
      });
      if (q.question_type === "short_answer") {
        setTimeout(() => inputEl.focus(), 30);
      }
    }

    submitBtn?.addEventListener("click", () => {
      if (q.question_type === "word_blocks" || (q.question_type === "listening" && Array.isArray(q.word_blocks) && q.word_blocks.length > 0)) {
        const tokens = state.selectedWordIndices.map((i) => q.word_blocks[i]);
        submitAnswer({ user_answer: joinWordBlocks(tokens) });
      } else if (q.question_type === "speaking") {
        submitAnswer({
          spoken_transcript: state.recognizedText || state.textDraft.trim(),
          user_answer: state.textDraft.trim()
        });
      } else {
        submitAnswer({ user_answer: state.textDraft.trim() });
      }
    });

    mount.querySelector("#sg-play-btn")?.addEventListener("click", () => playQuestionTts(q, 1.0));
    mount.querySelector("#sg-slow-btn")?.addEventListener("click", () => playQuestionTts(q, 0.8));
    mount.querySelector("#sg-mic-btn")?.addEventListener("click", () => toggleSpeechRecognition(q));

    mount.querySelector("#sg-reveal-btn")?.addEventListener("click", () => {
      state.solutionRevealed = true;
      render();
    });

    mount.querySelectorAll("[data-self-grade]").forEach((btn) => {
      btn.addEventListener("click", () => {
        const grade = btn.getAttribute("data-self-grade");
        submitAnswer({ self_grade: grade });
      });
    });
  }

  async function startGateFlow(gate) {
    state.gate = gate;
    state.solvedIds = [];
    state.currentIndex = 0;
    state.submitResult = null;
    state.roastInfo = null;
    state.phase = "loading";
    state.isLoading = true;

    await ensureShadowRoot();
    openModalShell();
    render();

    const settings = await sendMessage({ type: "GET_SETTINGS" });
    state.silentMode = Boolean(settings?.silent_mode?.active);
    const catPref = settings?.gate_category_pref || {};
    state.gateCategory = catPref.gate_category || "all";
    state.gateSubject = catPref.gate_subject || "";
    state.gatePart = catPref.gate_part || "";

    const required = Math.max(1, Number(gate.required_questions || 1));
    const quizRes = await sendMessage({
      type: "GET_QUIZ",
      count: required,
      category: state.gateCategory,
      subject: state.gateSubject,
      part: state.gatePart,
      silent_mode: state.silentMode
    });

    state.questions = Array.isArray(quizRes?.questions) ? quizRes.questions : [];
    state.isLoading = false;
    state.phase = "solving";
    resetQuestionInputs(currentQuestion());
    render();
  }

  async function checkAndEnforce() {
    const currentDomain = normalizeHost(window.location.hostname);
    if (!currentDomain) return;
    state.domain = currentDomain;

    const gate = await sendMessage({ type: "CHECK_GATE", domain: currentDomain });
    if (!gate || !gate.is_blocked_target) {
      if (state.isModalOpen) closeModalShell();
      return;
    }

    if (gate.unlocked) {
      state.gate = gate;
      if (state.isModalOpen && state.phase !== "roast") {
        closeModalShell();
      }
      return;
    }

    // Locked!
    if (!state.isModalOpen) {
      await startGateFlow(gate);
    } else {
      pauseAllMedia();
    }
  }

  function startPeriodicRecheck() {
    if (state.recheckTimer) clearInterval(state.recheckTimer);
    state.recheckTimer = setInterval(() => {
      if (!state.isModalOpen) {
        checkAndEnforce();
      }
    }, RECHECK_INTERVAL_MS);
  }

  // Handle silent mode updates broadcast from popup
  chrome.runtime.onMessage.addListener((msg) => {
    if (msg?.type === "SILENT_MODE_UPDATED") {
      state.silentMode = Boolean(msg.silent_mode?.active);
      if (state.isModalOpen && state.phase === "solving") {
        swapAudioQuestionIfNeeded().then(() => render());
      }
    }
  });

  // Keyboard shortcuts for MCQ (1-4) and isolating site shortcuts while modal open
  window.addEventListener(
    "keydown",
    (e) => {
      if (!state.isModalOpen) return;
      const target = e.target;
      const isTextInput = target && (target.tagName === "INPUT" || target.tagName === "TEXTAREA");
      const q = currentQuestion();
      if (state.phase === "solving" && q?.question_type === "mcq" && !isTextInput) {
        if (["1", "2", "3", "4"].includes(e.key)) {
          const visualPos = Number(e.key) - 1;
          const choices = Array.isArray(q.choices) ? q.choices : [];
          const order = state.choiceOrder.length === choices.length
            ? state.choiceOrder
            : choices.map((_, i) => i);
          const origIdx = order[visualPos];
          const choice = origIdx !== undefined ? choices[origIdx] : undefined;
          if (choice !== undefined) {
            e.preventDefault();
            e.stopPropagation();
            submitAnswer({ user_answer: choice });
          }
        }
      }
      if (!isTextInput && e.key === " ") {
        // Prevent YouTube spacebar play/pause leak
        e.stopPropagation();
      }
    },
    true
  );

  // SPA navigation detection (YouTube, Laftel, Netflix, etc.)
  window.addEventListener("popstate", () => {
    if (!state.isModalOpen) checkAndEnforce();
  });
  window.addEventListener("yt-navigate-finish", () => {
    if (!state.isModalOpen) checkAndEnforce();
  });

  checkAndEnforce();
  startPeriodicRecheck();
})();
