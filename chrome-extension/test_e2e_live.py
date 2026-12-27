import os
import shutil
import sys
import tempfile
import time
from urllib.request import urlopen
import json

from playwright.sync_api import sync_playwright

EXT_DIR = r"d:\project\hard_study_working\chrome-extension"
SCREENSHOT_PATH = r"C:\Users\BYC-Laptop\.gemini\antigravity\brain\27efe877-2db4-40e9-a4e4-3dada14b5dc1\chrome_gatekeeper_live.png"
HEALTH_URL = "http://127.0.0.1:8765/api/health"

DUMMY_LAFTEL_HTML = """<!doctype html>
<html lang="ko">
<head>
  <meta charset="UTF-8" />
  <title>Laftel - Demo Gated Page</title>
  <style>
    body { margin: 0; background: #141414; color: #fff; font-family: sans-serif; display: flex; align-items: center; justify-content: center; height: 100vh; }
    .player { width: 80%; max-width: 900px; text-align: center; }
    video { width: 100%; border-radius: 12px; background: #000; }
  </style>
</head>
<body>
  <div class="player">
    <h1>Laftel Video Player (Demo)</h1>
    <video id="demo-video" controls muted>
      <source src="about:blank" type="video/mp4" />
    </video>
    <p>이 페이지는 Study Gatekeeper 확장 프로그램 E2E 테스트용 데모 페이지입니다.</p>
  </div>
</body>
</html>
"""


def wait_for_backend(timeout_s: int = 25) -> dict:
    deadline = time.time() + timeout_s
    last_err = None
    while time.time() < deadline:
        try:
            with urlopen(HEALTH_URL, timeout=2) as resp:
                data = json.loads(resp.read().decode("utf-8"))
                if data.get("status") == "ok":
                    return data
        except Exception as exc:
            last_err = exc
        time.sleep(1)
    raise RuntimeError(f"Backend not reachable at {HEALTH_URL}: {last_err}")


def answer_current_question(page) -> str:
    """Interacts with whichever of the 6 question types is currently rendered inside Shadow DOM."""
    return page.evaluate(
        """() => {
          const host = document.querySelector('#study-gatekeeper-root');
          if (!host || !host.shadowRoot) return 'no-host';
          const root = host.shadowRoot;

          // 1) MCQ or listening with choices
          const choice = root.querySelector('.sg-choice-btn');
          if (choice) {
            choice.click();
            return 'clicked-mcq';
          }

          // 2) self_grade
          const reveal = root.querySelector('#sg-reveal-btn');
          if (reveal) {
            reveal.click();
            return 'clicked-reveal';
          }
          const gradeGood = root.querySelector('[data-self-grade="good"]');
          if (gradeGood) {
            gradeGood.click();
            return 'clicked-self-grade';
          }

          // 3) word_blocks
          const chips = root.querySelectorAll('[data-add-idx]');
          if (chips.length > 0) {
            chips[0].click();
            return 'added-word-block';
          }

          // 4) short_answer / speaking / listening text input
          const input = root.querySelector('#sg-text-input');
          if (input) {
            input.value = 'test answer';
            input.dispatchEvent(new Event('input', { bubbles: true }));
            const submit = root.querySelector('#sg-submit-btn');
            if (submit && !submit.disabled) {
              submit.click();
              return 'submitted-text';
            }
          }

          // 5) submit button (e.g. after adding word block)
          const submit = root.querySelector('#sg-submit-btn');
          if (submit && !submit.disabled) {
            submit.click();
            return 'clicked-submit';
          }

          return 'unknown-ui';
        }"""
    )


def main() -> int:
    health = wait_for_backend(25)
    print("Backend health:", health)

    os.makedirs(os.path.dirname(SCREENSHOT_PATH), exist_ok=True)
    tmp_profile = tempfile.mkdtemp(prefix="sg_e2e_profile_")

    try:
        with sync_playwright() as p:
            context = p.chromium.launch_persistent_context(
                user_data_dir=tmp_profile,
                headless=False,
                viewport={"width": 1280, "height": 820},
                args=[
                    f"--disable-extensions-except={EXT_DIR}",
                    f"--load-extension={EXT_DIR}",
                    "--no-first-run",
                    "--no-default-browser-check",
                ],
            )

            # Serve deterministic HTML on real https://laftel.net/ origin
            def route_laftel(route):
                route.fulfill(status=200, content_type="text/html; charset=utf-8", body=DUMMY_LAFTEL_HTML)

            context.route("https://laftel.net/**", route_laftel)

            page = context.pages[0] if context.pages else context.new_page()
            page.goto("https://laftel.net/", wait_until="domcontentloaded")

            # Wait for Shadow DOM gatekeeper modal and real question card to appear
            page.wait_for_function(
                """() => {
                  const host = document.querySelector('#study-gatekeeper-root');
                  if (!host || !host.shadowRoot) return false;
                  return Boolean(host.shadowRoot.querySelector('.sg-prompt'));
                }""",
                timeout=15000,
            )

            # Verify NOT running in offline cache mode
            modal_info = page.evaluate(
                """() => {
                  const sr = document.querySelector('#study-gatekeeper-root').shadowRoot;
                  return {
                    prompt: sr.querySelector('.sg-prompt')?.textContent?.trim() || '',
                    badge: sr.querySelector('.sg-badge-escalation')?.textContent?.trim() || '',
                    progress: sr.querySelector('.sg-progress-text')?.textContent?.trim() || '',
                    offlineBadge: Boolean(sr.querySelector('.sg-badge-offline')),
                    hasSkipBtn: Boolean(sr.querySelector('#sg-skip-btn')),
                    hasSilentBtn: Boolean(sr.querySelector('#sg-silent-btn')),
                  };
                }"""
            )
            print("Modal loaded:", json.dumps(modal_info, ensure_ascii=False))
            assert modal_info["prompt"], "Quiz prompt is empty!"
            assert not modal_info["offlineBadge"], "Modal unexpectedly fell back to offline cache!"
            assert modal_info["hasSkipBtn"], "Missing skip button!"
            assert modal_info["hasSilentBtn"], "Missing silent mode toggle button!"

            # Save live screenshot of the solving state
            page.screenshot(path=SCREENSHOT_PATH, full_page=False)
            print("Screenshot saved:", SCREENSHOT_PATH)

            # Interact until result view (with history_reminder banner) appears
            steps = []
            for _ in range(8):
                has_result = page.evaluate(
                    """() => {
                      const host = document.querySelector('#study-gatekeeper-root');
                      return Boolean(host && host.shadowRoot && host.shadowRoot.querySelector('.sg-history-banner'));
                    }"""
                )
                if has_result:
                    break
                action = answer_current_question(page)
                steps.append(action)
                page.wait_for_timeout(400)

            page.wait_for_function(
                """() => {
                  const host = document.querySelector('#study-gatekeeper-root');
                  return Boolean(host && host.shadowRoot && host.shadowRoot.querySelector('.sg-history-banner'));
                }""",
                timeout=10000,
            )

            result_info = page.evaluate(
                """() => {
                  const sr = document.querySelector('#study-gatekeeper-root').shadowRoot;
                  return {
                    banner: sr.querySelector('.sg-result-banner')?.textContent?.trim() || '',
                    historyReminder: sr.querySelector('.sg-history-banner')?.textContent?.trim() || '',
                    nextBtn: sr.querySelector('#sg-next-btn')?.textContent?.trim() || '',
                    skipBtn: sr.querySelector('#sg-skip-btn')?.textContent?.trim() || '',
                  };
                }"""
            )
            print("Steps taken:", steps)
            print("Result view:", json.dumps(result_info, ensure_ascii=False))
            assert result_info["historyReminder"], "history_reminder banner is empty!"

            # Test skip -> roast view -> auto unlock (or next->unlock if 1 question)
            page.evaluate(
                """() => {
                  const sr = document.querySelector('#study-gatekeeper-root').shadowRoot;
                  sr.querySelector('#sg-skip-btn').click();
                }"""
            )
            page.wait_for_function(
                """() => {
                  const host = document.querySelector('#study-gatekeeper-root');
                  return Boolean(host && host.shadowRoot && host.shadowRoot.querySelector('.sg-roast-msg'));
                }""",
                timeout=8000,
            )
            roast_text = page.evaluate(
                """() => {
                  const sr = document.querySelector('#study-gatekeeper-root').shadowRoot;
                  return sr.querySelector('.sg-roast-msg')?.textContent?.trim() || '';
                }"""
            )
            print("Roast message shown:", roast_text)
            assert roast_text, "Roast message missing!"

            # Wait for 2.5s roast auto-unlock to close the modal
            page.wait_for_function(
                """() => !document.querySelector('#study-gatekeeper-root')""",
                timeout=6000,
            )
            print("Modal cleanly closed after skip + 2.5s roast!")

            context.close()
    finally:
        shutil.rmtree(tmp_profile, ignore_errors=True)

    print("E2E_LIVE_PASSED")
    return 0


if __name__ == "__main__":
    sys.exit(main())
