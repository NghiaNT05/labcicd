#!/usr/bin/env python3
"""Minimal zero-dependency demo web app for the labcicd CI/CD demo.

Runs on stock Ubuntu (only needs python3 — no pip install). Reads PORT and
APP_VERSION from the environment so the CI/CD pipeline can stamp each deploy.
"""
import os
import socket
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

APP_VERSION = os.environ.get("APP_VERSION", "dev")
PORT = int(os.environ.get("PORT", "8000"))


def render_index(version, hostname):
    """Return the HTML for the landing page."""
    return (
        "<!doctype html>"
        "<html><head><meta charset='utf-8'><title>labcicd demo</title></head>"
        "<body style='font-family:sans-serif;text-align:center;margin-top:4rem'>"
        "<h1>Hello from labcicd 🚀</h1>"
        f"<p>Version: <strong>{version}</strong></p>"
        f"<p>Served by: <code>{hostname}</code></p>"
        "</body></html>"
    )


class Handler(BaseHTTPRequestHandler):
    def _send(self, status, body, content_type="text/html; charset=utf-8"):
        encoded = body.encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(encoded)))
        self.end_headers()
        self.wfile.write(encoded)

    def do_GET(self):
        if self.path == "/health":
            self._send(200, "ok", "text/plain; charset=utf-8")
        else:
            self._send(200, render_index(APP_VERSION, socket.gethostname()))

    def log_message(self, *args):
        pass  # keep the journal quiet


def main():
    server = ThreadingHTTPServer(("0.0.0.0", PORT), Handler)
    print(f"labcicd demo app listening on :{PORT} (version={APP_VERSION})")
    server.serve_forever()


if __name__ == "__main__":
    main()
