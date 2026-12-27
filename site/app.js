(function () {
  "use strict";

  const SLIDES = [
    {
      id: "cs",
      group: "subjects",
      groupLabel: "과목별 특화 UI",
      label: "컴퓨터공학",
      title: "컴퓨터공학 (CS) — 코드 & 아키텍처 워크벤치",
      caption:
        "구문 강조 C/Python 코드 블록, TLB/페이지 테이블 SVG 다이어그램, 복잡도 표기 4지선다와 스포일러 방지 힌트를 제공합니다.",
      badge: "✓ 교차 검증 · 독립 출처 3곳+",
      src: "./assets/screenshots/sample_1_cs.png",
      alt: "컴퓨터공학 특화 문제 UI 스크린샷",
    },
    {
      id: "physics",
      group: "subjects",
      groupLabel: "과목별 특화 UI",
      label: "물리학·양자컴퓨팅",
      title: "물리학 · 양자컴퓨팅 — 회로 & 유도 워크벤치",
      caption:
        "Bell 상태(|Φ⁺⟩) 양자 회로 SVG, 측정 확률 분포, Dirac 브라-켓 수식·행렬, 블로흐 구면 미니 다이어그램과 자기 채점 유도 과정을 지원합니다.",
      badge: "✓ Qiskit · OpenStax · Wikipedia",
      src: "./assets/screenshots/sample_2_physics_quantum.png",
      alt: "물리학 및 양자컴퓨팅 특화 문제 UI 스크린샷",
    },
    {
      id: "english",
      group: "subjects",
      groupLabel: "과목별 특화 UI",
      label: "영어",
      title: "영어 (English) — 4스킬 듣기·스피킹·문맥 UI",
      caption:
        "실전 PR 리뷰/서브컬처 대화 카드, 오디오 파형 플레이어(0.8x~1.2x), 단어별 IPA 발음 교정 및 '지금은 말 못 해(1시간 무음)' 모드를 지원합니다.",
      badge: "✓ 교차 검증 · 독립 출처 3곳+",
      src: "./assets/screenshots/sample_3_english.png",
      alt: "영어 4스킬 특화 문제 UI 스크린샷",
    },
    {
      id: "japanese",
      group: "subjects",
      groupLabel: "과목별 특화 UI",
      label: "일본어",
      title: "일본어 (Japanese) — 한자 루비·문장 조립·한자 해부",
      caption:
        "단어 블록 조립과 한자 위 후리가나(<ruby>) 토글, 우측 한자 해부 인스펙터(음독·훈독·JLPT·서브컬처 예문)로 자연스럽게 한자를 익힙니다.",
      badge: "✓ Jisho · Tatoeba · Wiktionary",
      src: "./assets/screenshots/sample_4_japanese.png",
      alt: "일본어 특화 문제 UI 스크린샷",
    },
    {
      id: "materials",
      group: "screens",
      groupLabel: "핵심 기능 화면",
      label: "교재·AI 3중 검증",
      title: "교재 라이브러리 & 로컬 AI 3중 출처 검증 스튜디오",
      caption:
        "내 교재를 등록하고 로컬 Ollama(gemma4:e4b, keep_alive=0)로 문제를 생성합니다. 독립 출처 3곳 미만 후보는 자동 폐기됩니다.",
      badge: "✓ 할루시네이션 차단 게이트",
      src: "./assets/screenshots/sample_5_materials.png",
      alt: "교재 및 AI 3중 출처 검증 스튜디오 스크린샷",
    },
    {
      id: "wrong-notes",
      group: "screens",
      groupLabel: "핵심 기능 화면",
      label: "오답 복습장",
      title: "오답 복습장 — SM-2 간격 반복 & 근거 비교",
      caption:
        "틀린 문제를 마스터-디테일 구조로 모아 내 답안 vs 정답 비교, 과거 풀이 타임라인, 검증된 출처 3곳 근거를 한눈에 복습합니다.",
      badge: "✓ SM-2 복습 스케줄 연동",
      src: "./assets/screenshots/sample_6_wrong_notes.png",
      alt: "오답 복습장 스크린샷",
    },
    {
      id: "stats",
      group: "screens",
      groupLabel: "핵심 기능 화면",
      label: "팩폭 통계",
      title: "팩폭 통계 — 주간 스택 바 & 시간대별 히트맵",
      caption:
        "방어 성공, 귀찮아서 스킵, 게임 실행 확인 결과를 요일별·시간대별 차트로 시각화하고 직설적인 팩폭 리포트로 회고합니다.",
      badge: "✓ 실시간 SQLite 로그 집계",
      src: "./assets/screenshots/sample_7_stats.png",
      alt: "팩폭 통계 화면 스크린샷",
    },
    {
      id: "settings",
      group: "screens",
      groupLabel: "핵심 기능 화면",
      label: "집 Wi-Fi 설정",
      title: "설정 — 집 Wi-Fi · Chrome · Windows 게이트키퍼",
      caption:
        "차단 도메인, Windows 감시 .exe, Android 집 Wi-Fi SSID(Home_5G) 및 <1MB 오프라인 퀴즈 팩 동기화 상태를 통합 관리합니다.",
      badge: "✓ 멀티 디바이스 동기화",
      src: "./assets/screenshots/sample_8_settings.png",
      alt: "집 Wi-Fi 및 게이트키퍼 설정 화면 스크린샷",
    },
  ];

  let activeGroup = "all";
  let activeId = SLIDES[0].id;

  const tabsEl = document.getElementById("galleryTabs");
  const groupBtns = Array.from(document.querySelectorAll(".group-btn"));
  const viewerTag = document.getElementById("viewerTag");
  const viewerTitle = document.getElementById("viewerTitle");
  const viewerCaption = document.getElementById("viewerCaption");
  const viewerBadge = document.getElementById("viewerBadge");
  const viewerImg = document.getElementById("viewerImg");
  const slideCounter = document.getElementById("slideCounter");
  const prevBtn = document.getElementById("prevSlideBtn");
  const nextBtn = document.getElementById("nextSlideBtn");

  const lightbox = document.getElementById("lightbox");
  const lightboxTag = document.getElementById("lightboxTag");
  const lightboxTitle = document.getElementById("lightboxTitle");
  const lightboxImg = document.getElementById("lightboxImg");
  const openLightboxBtn = document.getElementById("openLightboxBtn");
  const viewerImgBtn = document.getElementById("viewerImgBtn");
  const closeLightboxBtn = document.getElementById("closeLightboxBtn");
  const lightboxBackdrop = document.getElementById("lightboxBackdrop");

  function getFilteredSlides() {
    if (activeGroup === "all") return SLIDES;
    return SLIDES.filter((s) => s.group === activeGroup);
  }

  function renderTabs() {
    const items = getFilteredSlides();
    tabsEl.innerHTML = "";
    items.forEach((slide, idx) => {
      const btn = document.createElement("button");
      btn.type = "button";
      btn.className = "tab-btn" + (slide.id === activeId ? " is-active" : "");
      btn.setAttribute("role", "tab");
      btn.setAttribute("aria-selected", slide.id === activeId ? "true" : "false");
      btn.innerHTML = `<span class="tab-idx">${String(idx + 1).padStart(2, "0")}</span>${slide.label}`;
      btn.addEventListener("click", () => {
        activeId = slide.id;
        render();
      });
      tabsEl.appendChild(btn);
    });
  }

  function renderViewer() {
    const items = getFilteredSlides();
    let idx = items.findIndex((s) => s.id === activeId);
    if (idx === -1) {
      idx = 0;
      activeId = items[0].id;
    }
    const slide = items[idx];

    viewerTag.textContent = slide.groupLabel;
    viewerTitle.textContent = slide.title;
    viewerCaption.textContent = slide.caption;
    viewerBadge.textContent = slide.badge;
    viewerImg.src = slide.src;
    viewerImg.alt = slide.alt;
    slideCounter.textContent = `${idx + 1} / ${items.length}`;
  }

  function render() {
    groupBtns.forEach((btn) => {
      const isMatch = btn.dataset.group === activeGroup;
      btn.classList.toggle("is-active", isMatch);
      btn.setAttribute("aria-selected", isMatch ? "true" : "false");
    });
    renderTabs();
    renderViewer();
  }

  function stepSlide(delta) {
    const items = getFilteredSlides();
    const cur = items.findIndex((s) => s.id === activeId);
    const next = (cur + delta + items.length) % items.length;
    activeId = items[next].id;
    render();
  }

  function openLightbox() {
    const slide = SLIDES.find((s) => s.id === activeId) || SLIDES[0];
    lightboxTag.textContent = slide.groupLabel;
    lightboxTitle.textContent = slide.title;
    lightboxImg.src = slide.src;
    lightboxImg.alt = slide.alt;
    lightbox.hidden = false;
    document.body.style.overflow = "hidden";
  }

  function closeLightbox() {
    lightbox.hidden = true;
    document.body.style.overflow = "";
  }

  groupBtns.forEach((btn) => {
    btn.addEventListener("click", () => {
      activeGroup = btn.dataset.group;
      const items = getFilteredSlides();
      if (!items.some((s) => s.id === activeId)) {
        activeId = items[0].id;
      }
      render();
    });
  });

  prevBtn.addEventListener("click", () => stepSlide(-1));
  nextBtn.addEventListener("click", () => stepSlide(1));
  openLightboxBtn.addEventListener("click", openLightbox);
  viewerImgBtn.addEventListener("click", openLightbox);
  closeLightboxBtn.addEventListener("click", closeLightbox);
  lightboxBackdrop.addEventListener("click", closeLightbox);

  document.addEventListener("keydown", (e) => {
    if (e.key === "Escape" && !lightbox.hidden) {
      closeLightbox();
    } else if (lightbox.hidden && e.key === "ArrowLeft") {
      stepSlide(-1);
    } else if (lightbox.hidden && e.key === "ArrowRight") {
      stepSlide(1);
    }
  });

  render();
})();
