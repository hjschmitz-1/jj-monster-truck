"""Static file server that tells the browser never to cache, so a fresh
export always shows up on reload. Used by serve.ps1.

Usage: python no_cache_server.py <port> <directory>
"""
import functools
import http.server
import sys


class NoCacheHandler(http.server.SimpleHTTPRequestHandler):
    def end_headers(self):
        self.send_header("Cache-Control", "no-store, must-revalidate")
        self.send_header("Expires", "0")
        super().end_headers()


port = int(sys.argv[1])
directory = sys.argv[2]
handler = functools.partial(NoCacheHandler, directory=directory)
http.server.ThreadingHTTPServer(("127.0.0.1", port), handler).serve_forever()
