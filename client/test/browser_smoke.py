"""Run the WASM binding in Chrome with a new isolated browser profile."""

import os
import queue
import shutil
import subprocess
import sys
import tempfile
import threading
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path


def run(wasm, go_root):
    chrome = os.environ.get("CHROME_BIN") or shutil.which("google-chrome")
    if not chrome:
        raise RuntimeError("set CHROME_BIN to the Chrome executable")
    results = queue.Queue()
    with tempfile.TemporaryDirectory() as tmp:
        site = Path(tmp, "site")
        site.mkdir()
        shutil.copyfile(wasm, site / "airim.wasm")
        shutil.copyfile(Path(go_root, "lib/wasm/wasm_exec.js"), site / "wasm_exec.js")
        shutil.copyfile(Path(__file__).with_name("browser_smoke.html"), site / "index.html")

        class Handler(SimpleHTTPRequestHandler):
            extensions_map = {**SimpleHTTPRequestHandler.extensions_map, ".wasm": "application/wasm"}

            def __init__(self, *args, **kwargs):
                super().__init__(*args, directory=site, **kwargs)

            def do_POST(self):
                if self.path != "/result":
                    self.send_error(404)
                    return
                result = self.rfile.read(int(self.headers["Content-Length"])).decode()
                self.send_response(204)
                self.end_headers()
                results.put(result)

        with ThreadingHTTPServer(("127.0.0.1", 0), Handler) as http:
            worker = threading.Thread(target=http.serve_forever, daemon=True)
            worker.start()
            browser = subprocess.Popen([
                chrome, "--headless=new", "--disable-gpu", "--no-first-run",
                "--user-data-dir=" + str(Path(tmp, "chrome")),
                f"http://127.0.0.1:{http.server_port}/",
            ], stderr=subprocess.DEVNULL, stdout=subprocess.DEVNULL)
            try:
                result = results.get(timeout=45)
                if result != "pass":
                    raise RuntimeError(result)
            finally:
                browser.terminate()
                browser.wait(timeout=10)
                http.shutdown()
                worker.join()


if __name__ == "__main__":
    run(*sys.argv[1:])
