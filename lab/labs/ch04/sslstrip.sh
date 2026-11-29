#!/usr/bin/env bash
# 실습 4 추가: SSL 스트리핑과 HSTS. netsec-lab 폴더에서 실행한다.
#   bash labs/ch04/sslstrip.sh
# pc(피해자)의 웹 트래픽이 mitm(10.20.30.66)으로 가는 상황(2장 ARP 스푸핑)을 --resolve로 재현한다.
set -e
cd "$(dirname "$0")/../.."
C="-f compose.yaml -f labs/ch04/compose.yaml"
dc() { docker compose $C "$@"; }
dc up -d httpsite mitm >/dev/null 2>&1; docker compose restart dns >/dev/null 2>&1; sleep 3
dc exec -T mitm pkill -f strip.py 2>/dev/null || true
dc exec -d mitm sh -c ': > /captures/ch04-mitm.log; python3 /lab/labs/ch04/strip.py >> /captures/ch04-mitm.log 2>&1'
sleep 2
echo "[1] 안전한 접속: pc가 http로 가도 사이트가 https로 301 올려 보낸다"
dc exec -T pc sh -c 'curl -sm6 -o /dev/null -w "   http->%{redirect_url}\n" http://secure.hanbit.test/login'
echo "[2] 공격: pc의 평문 트래픽이 스트리퍼로 가면, 폼이 http로 뜨고 비밀번호가 샌다"
dc exec -T pc sh -c 'curl -sm8 --resolve secure.hanbit.test:80:10.20.30.66 -d "id=kim&pw=Spring2027!" -o /dev/null http://secure.hanbit.test/login'
sleep 1; echo -n "   스트리퍼가 가로챈 것: "; dc exec -T mitm cat /captures/ch04-mitm.log
echo "[3] 방어(HSTS): 한 번 https로 방문해 HSTS를 기억하면, 다음부터 http도 https로 올려 보낸다"
dc exec -T mitm sh -c ': > /captures/ch04-mitm.log'
dc exec -T pc sh -c '
rm -f /tmp/hsts; curl -skm6 --hsts /tmp/hsts -o /dev/null https://secure.hanbit.test/
curl -skm8 --hsts /tmp/hsts --resolve secure.hanbit.test:80:10.20.30.66 --resolve secure.hanbit.test:443:198.51.100.13 \
  -d "id=kim&pw=Spring2027!" -o /dev/null -w "   HSTS 적용 접속 스킴: %{scheme}\n" http://secure.hanbit.test/login' || true
sleep 1
if dc exec -T mitm sh -c '[ -s /captures/ch04-mitm.log ]'; then echo "   스트리퍼가 또 가로챘다(방어 실패)"; else echo "   스트리퍼가 아무것도 못 봤다 — HSTS 방어 성공"; fi
