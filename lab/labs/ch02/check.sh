#!/usr/bin/env bash
# 실습 2 확인: ARP 스푸핑·중간자, ARP 감시, SYN 플러드(같은 출발지·위조 출발지)와 SYN 쿠키
cd "$(dirname "$0")/../.." && . checks/lib.sh
lab_base
C="-f compose.yaml -f labs/ch02/compose.yaml"
docker compose $C up -d insider >/dev/null 2>&1; sleep 2
rm -f captures/ch02/arp-alerts.jsonl 2>/dev/null
( docker compose $C exec -T router python3 /lab/labs/ch02/arp_watch.py --seconds 25 >/dev/null 2>&1 & )
sleep 2
# 감시를 켠 뒤 라우터가 PC의 진짜 MAC을 한 번 배우게 한다.
x router sh -c 'ip neigh flush dev int0' ; x pc ping -c1 -W1 10.20.30.254 >/dev/null; x insider ping -c1 -W1 10.20.30.10 >/dev/null
sleep 1
( docker compose $C exec -T insider python3 /lab/labs/ch02/arp_spoof.py --seconds 15 >/dev/null 2>&1 & )
sleep 8
IMAC=$(docker compose $C exec -T insider cat /sys/class/net/eth0/address)
x pc ip neigh show 10.20.30.254 | grep -q "$IMAC" && ok "PC의 ARP 테이블에서 라우터 MAC이 insider MAC($IMAC)으로 바뀜" || ng "ARP 스푸핑 실패"
x pc traceroute -n -m 2 -w 1 -q 1 203.0.113.20 | grep -q " 1  10.20.30.66" && ok "PC의 첫 홉이 insider(10.20.30.66)로 바뀜(중간자)" || ng "중간자 경로가 보이지 않음"
sleep 16
grep -q "\"now\": \"$IMAC\"" captures/ch02/arp-alerts.jsonl 2>/dev/null && ok "arp_watch가 변조(PC IP에 insider MAC)를 탐지" || ng "arp_watch 경보 없음"
x pc ip neigh show 10.20.30.254 | grep -q "$IMAC" && ng "정리 후에도 ARP가 변조된 상태" || ok "실습 후 ARP 테이블 복구"
# SYN 플러드 ① 공격자 자기 주소로 1500개: Suricata가 출발지 기준 임계치로 잡는다
before=$(grep -c '"signature_id":1000002' captures/suricata/eve.json 2>/dev/null)
x attacker python3 /lab/labs/ch02/syn_flood.py --count 1500 >/dev/null 2>&1
sleep 4
after=$(grep -c '"signature_id":1000002' captures/suricata/eve.json 2>/dev/null)
[ "${after:-0}" -gt "${before:-0}" ] && ok "Suricata가 같은 출발지 SYN 플러드를 탐지(sid 1000002, $((after-before))건)" || ng "SYN 플러드 경보 없음"
# SYN 플러드 ② 위조 출발지 1500개: 대기열이 차고 SYN 쿠키가 나가며, 출발지 기준 규칙은 조용하다
c0=$(bash labs/ch02/synstat.sh | sed -n 's/.*쿠키 보냄 \([0-9]*\).*/\1/p')
x attacker python3 /lab/labs/ch02/syn_flood.py --count 1500 --spoof >/dev/null 2>&1
st=$(bash labs/ch02/synstat.sh); q=$(echo "$st" | sed -n 's/.*SYN_RECV \([0-9]*\)개.*/\1/p'); c1=$(echo "$st" | sed -n 's/.*쿠키 보냄 \([0-9]*\).*/\1/p')
[ "${q:-0}" -ge 500 ] && [ "${c1:-0}" -gt "${c0:-0}" ] && ok "위조 출발지 플러드로 web 대기열이 참(SYN_RECV $q)·SYN 쿠키 $((c1-c0))개" || ng "대기열·SYN 쿠키 변화 없음 ($st)"
code=$(x pc curl -s --noproxy '*' -m 3 -o /dev/null -w '%{http_code}' http://198.51.100.10/)
[ "$code" = "200" ] && ok "플러드 중에도 pc의 정상 접속 성공(HTTP 200)" || ng "플러드 중 정상 접속 실패($code)"
sleep 4
after2=$(grep -c '"signature_id":1000002' captures/suricata/eve.json 2>/dev/null)
[ "${after2:-0}" -eq "${after:-0}" ] && ok "위조 출발지 플러드에는 sid 1000002 경보가 늘지 않음(출발지 기준 임계치의 한계)" || ng "위조 출발지인데 경보가 $((after2-after))건 늘었음"
docker compose $C rm -sf insider >/dev/null 2>&1
summary
