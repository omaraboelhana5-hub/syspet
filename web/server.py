#!/usr/bin/env python3

import http.server
import os
import json
import socketserver
import time

WEB_DIR = os.path.dirname(os.path.abspath(__file__))
DATA_DIR = os.environ.get("DATA_DIR", os.path.join(os.path.dirname(WEB_DIR), "data"))
PORT = int(os.environ.get("PORT", "8080"))
MOODS = ("happy", "tired", "hungry", "feverish", "scared", "worried", "sleeping", "haunted")
MOOD_FRESH_SEC = 10

class Handler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=WEB_DIR, **kwargs)

    def end_headers(self):
        if not self.path.startswith("/data/"):
            self.send_header("Cache-Control", "no-store")
        super().end_headers()

    def do_POST(self):
        if self.path.split("?")[0] != "/mood":
            self.send_error(404)
            return
        length = min(int(self.headers.get("Content-Length", "0") or 0), 64)
        mood = self.rfile.read(length).decode("utf-8", "replace").strip()
        if mood not in MOODS:
            self.send_error(400)
            return
        tmp = os.path.join(DATA_DIR, ".mood.tmp")
        with open(tmp, "w") as fh:
            json.dump({"mood": mood, "epoch": int(time.time())}, fh, separators=(",", ":"))
        os.replace(tmp, os.path.join(DATA_DIR, "mood.json"))
        self.send_response(204)
        self.end_headers()

    def do_GET(self):
        if self.path.split("?")[0] == "/data/mood.json":
            body = b'{"mood":"none","epoch":0}'
            try:
                path = os.path.join(DATA_DIR, "mood.json")
                if time.time() - os.path.getmtime(path) <= MOOD_FRESH_SEC:
                    with open(path, "rb") as fh:
                        body = fh.read()
            except OSError:
                pass
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.send_header("Cache-Control", "no-store")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
            return
        if self.path.startswith("/data/"):
            name = os.path.basename(self.path.split("?")[0])
            if name not in ("history.csv", "alerts.log", "prediction.json",
                            "security.json", "state.json"):
                self.send_error(404)
                return
            path = os.path.join(DATA_DIR, name)
            if not os.path.isfile(path):
                self.send_error(404)
                return
            try:
                with open(path, "rb") as fh:
                    body = fh.read()
            except OSError:
                self.send_error(500)
                return
            self.send_response(200)
            ctype = "application/json" if name.endswith(".json") else "text/plain"
            self.send_header("Content-Type", ctype)
            self.send_header("Cache-Control", "no-store")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
            return
        super().do_GET()

    def log_message(self, fmt, *args):
        pass

class Server(socketserver.ThreadingTCPServer):
    allow_reuse_address = True
    daemon_threads = True

if __name__ == "__main__":
    with Server(("0.0.0.0", PORT), Handler) as httpd:
        print(f"SysPet web on http://localhost:{PORT}  (data: {DATA_DIR})  Ctrl+C to stop")
        httpd.serve_forever()
