#!/usr/bin/env python3
"""A stand-in for the brain in tests: answers over HTTP with its recorded replies (tests/fixtures/kv_brain.json).
Usage: kv_brain_stub.py <port> <key>. Prints every question it was asked, never a ticket."""
import json, sys
from http.server import BaseHTTPRequestHandler, HTTPServer
from urllib.parse import parse_qs, urlparse

port, key = int(sys.argv[1]), sys.argv[2]
said = json.load(open("tests/fixtures/kv_brain.json", encoding="utf-8"))


class Brain(BaseHTTPRequestHandler):
    def do_POST(self):
        url = urlparse(self.path)
        what = url.path.rsplit("/", 1)[-1]
        ask = json.loads(self.rfile.read(int(self.headers.get("Content-Length", 0))) or b"{}")
        answer = {"kv_case": said["view"], "kv_case_places": said["places"], "kv_case_find": said["finds"].get(ask.get("clue_id"))}.get(what)
        ok = parse_qs(url.query).get("http_key") == [key] and str(ask.get("ticket", "")).endswith(".sig") and answer
        body = json.dumps(answer if ok else {"message": "no"}).encode()
        self.send_response(200 if ok else 400)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)
        print("BRAIN", what, "ok" if ok else "refused", flush=True)

    def log_message(self, *_):
        pass


HTTPServer(("127.0.0.1", port), Brain).serve_forever()
