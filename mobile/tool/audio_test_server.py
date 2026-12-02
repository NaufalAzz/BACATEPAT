"""Serve Flutter-style asset URLs for real-browser audio transport tests."""
from http.server import HTTPServer, SimpleHTTPRequestHandler
from pathlib import Path


class Assets(SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=str(Path(__file__).resolve().parents[1]), **kwargs)

    def do_GET(self):
        if self.path.startswith('/assets/assets/'):
            self.path = self.path.removeprefix('/assets')
        super().do_GET()

    def end_headers(self):
        self.send_header('Access-Control-Allow-Origin', '*')
        super().end_headers()


if __name__ == '__main__':
    HTTPServer(('127.0.0.1', 8767), Assets).serve_forever()
