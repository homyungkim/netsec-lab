#!/usr/bin/env python3
"""외부망 모의 서버 (203.0.113.20:80)
GET 은 이 폴더의 파일을 돌려주고, POST 는 본문 크기만 기록한 뒤 200을 돌려준다.
9장에서는 C2·반출 서버, 10장에서는 피싱 서버 역할을 한다. 받은 내용은 저장하지 않는다.
"""
import http.server, os, sys

ROOT = os.path.dirname(os.path.abspath(__file__))

class H(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *a, **kw):
        super().__init__(*a, directory=ROOT, **kw)

    def do_POST(self):
        n = int(self.headers.get("Content-Length", 0))
        self.rfile.read(n)
        print(f"[extsvc] POST {self.path} {n}바이트 from {self.client_address[0]}", flush=True)
        body = b'{"status":"ok"}\n'
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

http.server.ThreadingHTTPServer(("0.0.0.0", int(sys.argv[1]) if len(sys.argv) > 1 else 80), H).serve_forever()
