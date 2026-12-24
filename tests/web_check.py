#!/usr/bin/env python3
"""Opens the web build in Chrome from a plain local server and plays it by
touch. Prints one PASS or FAIL line. Usage: python3 tests/web_check.py <folder>"""
import functools, gzip, http.server, os, sys, threading, time
from playwright.sync_api import sync_playwright

FOLDER = sys.argv[1] if len(sys.argv) > 1 else "release/web"
LIMIT_MB = 20.0


class Quiet(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *_):
        pass


def browser_path():
    for p in ("/usr/bin/google-chrome", "/opt/pw-browsers/chromium"):
        if os.path.exists(p):
            return p
    return None


def main():
    problems, facts = [], []
    size = 0
    for name in sorted(os.listdir(FOLDER)):
        with open(os.path.join(FOLDER, name), "rb") as f:
            size += len(gzip.compress(f.read(), 9))
    size /= 1024 * 1024
    facts.append("%.1f MB gzipped" % size)
    if size >= LIMIT_MB:
        problems.append("too large")

    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(Quiet, directory=FOLDER))
    threading.Thread(target=server.serve_forever, daemon=True).start()
    errors = []
    with sync_playwright() as p:
        chrome = p.chromium.launch(executable_path=browser_path(), headless=True, args=[
            "--no-sandbox", "--use-angle=swiftshader", "--enable-unsafe-swiftshader"])
        context = chrome.new_context(viewport={"width": 800, "height": 360}, has_touch=True, is_mobile=True)
        page = context.new_page()
        page.on("console", lambda m: errors.append(m.text) if m.type == "error" else None)
        page.on("pageerror", lambda e: errors.append(str(e)))
        page.on("requestfailed", lambda r: errors.append("failed " + r.url))
        start = time.time()
        page.goto("http://127.0.0.1:%d/index.html?test=1" % server.server_port)
        state = lambda: page.evaluate("window.tharDrift || {screen: 'none', distance: 0}")

        def wait(what, seconds):
            end = time.time() + seconds
            while time.time() < end:
                if what(state()):
                    return True
                page.wait_for_timeout(100)
            return False

        os.makedirs("build", exist_ok=True)
        if not wait(lambda s: s["screen"] == "title", 90):
            problems.append("title not reached, at " + str(state()))
        else:
            facts.append("title after %.1f s" % (time.time() - start))
            page.wait_for_timeout(1500)
            page.screenshot(path="build/web_title.png")
            page.touchscreen.tap(400, 180)
            if not wait(lambda s: s["screen"] in ("run", "results") and s["distance"] > 60, 60):
                problems.append("no distance after a touch, at " + str(state()))
            facts.append("rode %d m" % state()["distance"])
            page.screenshot(path="build/web_run.png")
            # Held upright, the friendly page appears and the ride waits.
            page.set_viewport_size({"width": 360, "height": 800})
            page.wait_for_timeout(1200)
            if not page.locator("#turn").is_visible():
                problems.append("no turn-your-phone page")
            if state()["screen"] == "run":
                problems.append("the ride does not wait in portrait")
            page.screenshot(path="build/web_portrait.png")
        chrome.close()
    server.shutdown()
    facts.append("%d console errors" % len(errors))
    if errors:
        problems.append(" / ".join(errors[:3]))
    print("%s web | %s%s" % ("FAIL" if problems else "PASS", ", ".join(facts), "".join("; " + x for x in problems)))
    sys.exit(1 if problems else 0)


main()
