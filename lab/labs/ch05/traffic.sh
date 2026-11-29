#!/usr/bin/env bash
# 실습 5용 트래픽 만들기: 라우터에서 40초 캡처하는 동안 세 가지 사건을 일으킨다.
#   bash labs/ch05/traffic.sh     (실습실 폴더에서)
cd "$(dirname "$0")/../.."
C="-f compose.yaml -f labs/ch05/compose.yaml"
docker compose $C up -d extsvc-tls >/dev/null 2>&1; sleep 2
( docker compose exec -T router sh -c 'mkdir -p /captures/ch05; timeout 40 tcpdump -U -ni mon0 -w /captures/ch05/ch05.pcap' >/dev/null 2>&1 & )
sleep 2
echo "1) 외부에서 로그인 폼에 평문 비밀번호 전송"
docker compose exec -T attacker curl -s --noproxy '*' -o /dev/null -d 'id=kim&pw=Spring2027!' http://198.51.100.10/login
echo "2) 외부에서 2초간 SYN 플러드"
docker compose exec -T attacker timeout 2 hping3 -S -p 80 -i u5000 198.51.100.10 >/dev/null 2>&1
echo "3) 내부 PC의 TLS 비콘 8회 (3초 간격)"
docker compose exec -T pc sh /lab/labs/ch05/beacon.sh 8 3
sleep 12
echo "저장: captures/ch05/ch05.pcap"
