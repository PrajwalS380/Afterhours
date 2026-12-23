#!/usr/bin/env python3
"""A stand-in for the brain in tests: answers over HTTP with its recorded replies (tests/fixtures/kv_brain.json).
Usage: kv_brain_stub.py <port> <key> <token for the island>. Prints every question it was asked, never a ticket."""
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
        if what == "hub_blocks":
            answer = {"users": [], "pairs": []}
        beat = what == "server_heartbeat" and ask.get("state") == "night" and ask.get("port") and "CERTIFICATE" in ask.get("cert", "")
        if beat:
            answer = {"token": sys.argv[3]}
        ok = parse_qs(url.query).get("http_key") == [key] and answer and (beat or what == "hub_blocks" or str(ask.get("ticket", "")).endswith(".sig"))
        body = json.dumps(answer if ok else {"message": "no"}).encode()
        self.send_response(200 if ok else 400)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)
        if not beat:
            print("BRAIN", what, "ok" if ok else "refused", flush=True)

    def log_message(self, *_):
        pass


HTTPServer(("127.0.0.1", port), Brain).serve_forever()
