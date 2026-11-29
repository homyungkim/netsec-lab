#!/bin/sh
# 실습 4 추가: HTTP는 HTTPS로 넘기고 HSTS를 보내는 사이트. (secure.hanbit.test, 198.51.100.13)
# :80  평문 - 로그인 요청을 HTTPS로 301 넘기고 Strict-Transport-Security 헤더를 보낸다
# :443 TLS  - 로그인 폼을 보여 주고 POST된 비밀번호를 받는다
set -e
mkdir -p /tmp/site && cd /tmp/site
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -days 7 \
  -subj "/CN=secure.hanbit.test" -addext "subjectAltName=DNS:secure.hanbit.test" \
  -keyout key.pem -out cert.pem 2>/dev/null
exec python3 - <<'PY'
import http.server, ssl, threading
FORM=b'<!doctype html><meta charset="utf-8"><title>\xed\x95\x9c\xeb\xb9\x9b\xec\x9d\x80\xed\x96\x89'\
     b'</title><form method="post" action="/login"><input name="id">'\
     b'<input name="pw" type="password"><button>login</button></form>'
class Secure(http.server.BaseHTTPRequestHandler):
    def _page(self):
        self.send_response(200)
        self.send_header("Content-Type","text/html; charset=utf-8")
        self.send_header("Strict-Transport-Security","max-age=31536000")
        self.end_headers(); self.wfile.write(FORM)
    do_GET=_page
    def do_POST(self):
        n=int(self.headers.get("Content-Length",0)); self.rfile.read(n); self._page()
    def log_message(self,*a): pass
class Plain(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(301)
        self.send_header("Location","https://secure.hanbit.test"+self.path)
        self.send_header("Strict-Transport-Security","max-age=31536000")
        self.end_headers()
    do_POST=do_GET
    def log_message(self,*a): pass
ctx=ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER); ctx.load_cert_chain("cert.pem","key.pem")
s443=http.server.HTTPServer(("0.0.0.0",443),Secure); s443.socket=ctx.wrap_socket(s443.socket,server_side=True)
threading.Thread(target=s443.serve_forever,daemon=True).start()
http.server.HTTPServer(("0.0.0.0",80),Plain).serve_forever()
PY
