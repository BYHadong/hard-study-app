import os
import time
from playwright.sync_api import sync_playwright

EXT_DIR = r"d:\project\hard_study_working\chrome-extension"
LIVE_PROFILE = os.path.join(EXT_DIR, ".live-profile")

DUMMY_HTML = """<!doctype html>
<html lang="ko">
<head>
  <meta charset="UTF-8" />
  <title>Laftel - Study Gatekeeper Live</title>
  <style>
    body { margin: 0; background: #0f172a; color: #e2e8f0; font-family: "Segoe UI", sans-serif; display: flex; align-items: center; justify-content: center; height: 100vh; }
    .box { text-align: center; padding: 32px; background: #1e293b; border-radius: 16px; }
  </style>
</head>
<body>
  <div class="box">
    <h1>Study Gatekeeper 라이브 테스트 탭</h1>
    <p>확장 프로그램이 로드된 Chromium 창입니다. 유튜브/라프텔/넷플릭스 등에서 통행세 모달이 동작합니다.</p>
  </div>
</body>
</html>
"""


def main():
    os.makedirs(LIVE_PROFILE, exist_ok=True)
    with sync_playwright() as p:
        context = p.chromium.launch_persistent_context(
            user_data_dir=LIVE_PROFILE,
            headless=False,
            viewport={"width": 1280, "height": 840},
            args=[
                f"--disable-extensions-except={EXT_DIR}",
                f"--load-extension={EXT_DIR}",
                "--no-first-run",
                "--no-default-browser-check",
            ],
        )

        # Keep a gated demo route available while allowing normal browsing elsewhere
        context.route(
            "https://laftel.net/",
            lambda route: route.fulfill(status=200, content_type="text/html; charset=utf-8", body=DUMMY_HTML),
        )

        page = context.pages[0] if context.pages else context.new_page()
        page.goto("https://laftel.net/", wait_until="domcontentloaded")
        print("LIVE_BROWSER_READY", flush=True)

        try:
            while len(context.pages) > 0:
                time.sleep(1)
        except KeyboardInterrupt:
            pass
        finally:
            try:
                context.close()
            except Exception:
                pass


if __name__ == "__main__":
    main()
