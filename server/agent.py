#!/usr/bin/env python3
"""
LAN agent: GET /status and POST /shutdown, both requiring the X-Token header.

Version: 1.1
"""

import hmac
import os
import subprocess
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

TOKEN = os.environ["TOKEN"]
PORT = int(os.environ.get("PORT", "8765"))


class Handler(BaseHTTPRequestHandler):
    timeout = 5

    def authorised(self):
        if hmac.compare_digest(self.headers.get("X-Token", "").encode(), TOKEN.encode()):
            return True

        time.sleep(1)  # Slows down guessing
        self.reply(401)
        return False

    def reply(self, code):
        self.send_response(code)
        self.send_header("Content-Length", "0")
        self.end_headers()

    def do_GET(self):
        if self.authorised():
            self.reply(200 if self.path == "/status" else 404)

    def do_POST(self):
        if not self.authorised():
            return
        if self.path != "/shutdown":
            return self.reply(404)
        self.reply(200)
        subprocess.Popen(["systemctl", "poweroff"])

    def log_request(self, code: int | str = "-", size: int | str = "-"):
        pass  # Don't log every poll


ThreadingHTTPServer(("0.0.0.0", PORT), Handler).serve_forever()
