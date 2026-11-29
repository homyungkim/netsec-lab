#!/bin/sh
# 자체 서명 인증서를 만들고 TLS 1.3 전용 서버를 연다.
# -groups 순서가 서버의 선호 순서다. 하이브리드 PQ를 먼저, 고전 X25519를 다음에 둔다.
set -e
mkdir -p /tmp/tls && cd /tmp/tls
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -days 7 \
  -subj "/CN=www.hanbit.test" -addext "subjectAltName=DNS:www.hanbit.test" \
  -keyout key.pem -out cert.pem 2>/dev/null
exec openssl s_server -accept 443 -tls1_3 -groups X25519MLKEM768:X25519 \
  -cert cert.pem -key key.pem -www -quiet
