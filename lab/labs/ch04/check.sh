#!/usr/bin/env bash
# 실습 4 확인: TLS 1.3 협상, X25519MLKEM768 사용, 키 공유 크기 비교, 키 로그로 복호화
cd "$(dirname "$0")/../.." && . checks/lib.sh
lab_base
C="-f compose.yaml -f labs/ch04/compose.yaml"
docker compose $C up -d tls13 >/dev/null 2>&1; sleep 3
rm -f captures/ch04/keys.log captures/ch04/hs.pcap
( x router sh -c 'mkdir -p /captures/ch04; timeout 12 tcpdump -U -ni mon0 -w /captures/ch04/hs.pcap tcp port 443' >/dev/null 2>&1 & )
sleep 2
out=$(x attacker sh /lab/labs/ch04/handshake.sh)
echo "$out" | sed 's/^/    /'
echo "$out" | grep -q '\[X25519MLKEM768\].*X25519MLKEM768' && ok "하이브리드 PQ 그룹 X25519MLKEM768로 협상" || ng "PQ 그룹 협상 실패"
echo "$out" | grep -q 'TLSv1.3' && ok "TLS 1.3 사용" || ng "TLS 1.3 아님"
sleep 12
lens=$(x router tshark -r /captures/ch04/hs.pcap -Y 'tls.handshake.type==1' -T fields -e tls.handshake.extensions_key_share_key_exchange_length 2>/dev/null | tr '\n' ' ')
echo "    ClientHello 키 공유 길이(바이트): $lens"
echo "$lens" | grep -q 1216 && echo "$lens" | grep -qw 32 && ok "키 공유 크기: X25519 32바이트, X25519MLKEM768 1216바이트" || ng "키 공유 크기 비교 실패"
x router tshark -r /captures/ch04/hs.pcap -o tls.keylog_file:/captures/ch04/keys.log -Y http.request 2>/dev/null | grep -q 'GET /' \
  && ok "키 로그로 암호화된 HTTP 요청 복호화" || ng "복호화 실패"
# --- 추천 실습: SSL 스트리핑과 HSTS ---
dd() { docker compose $C exec -T "$@"; }
docker compose $C up -d httpsite mitm >/dev/null 2>&1; docker compose restart dns >/dev/null 2>&1; sleep 3
dd pc sh -c 'curl -sm6 -o /dev/null -w "%{redirect_url}" http://secure.hanbit.test/login' | grep -q '^https://' && ok "사이트가 http를 https로 301 올려 보냄(HSTS)" || ng "http->https 리다이렉트 실패"
dd mitm pkill -f strip.py 2>/dev/null || true
docker compose $C exec -d mitm sh -c ': > /captures/ch04-mitm.log; python3 /lab/labs/ch04/strip.py >> /captures/ch04-mitm.log 2>&1'; sleep 2
dd pc sh -c 'curl -sm8 --resolve secure.hanbit.test:80:10.20.30.66 -d "id=kim&pw=Spring2027!" -o /dev/null http://secure.hanbit.test/login' >/dev/null 2>&1; sleep 1
dd mitm sh -c 'grep -q "pw=Spring2027" /captures/ch04-mitm.log' && ok "SSL 스트리핑: 평문 비밀번호가 공격자에게 노출됨" || ng "스트리핑으로 비밀번호가 노출되지 않음"
dd mitm sh -c ': > /captures/ch04-mitm.log'
dd pc sh -c 'rm -f /tmp/hsts; curl -skm6 --hsts /tmp/hsts -o /dev/null https://secure.hanbit.test/; curl -skm8 --hsts /tmp/hsts --resolve secure.hanbit.test:80:10.20.30.66 --resolve secure.hanbit.test:443:198.51.100.13 -d "id=kim&pw=Spring2027!" -o /dev/null http://secure.hanbit.test/login' >/dev/null 2>&1; sleep 1
if dd mitm sh -c '[ -s /captures/ch04-mitm.log ]'; then ng "HSTS 적용 후에도 비밀번호가 샜다"; else ok "HSTS 적용 후: 스트리퍼가 비밀번호를 보지 못함"; fi

summary
