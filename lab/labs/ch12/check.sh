#!/usr/bin/env bash
# 실습 12 확인: GOOSE 트립 위조와 HMAC 태그, PACS 조회의 AE 이름·주소 검사
cd "$(dirname "$0")/../.." && . checks/lib.sh
lab_base
C="-f compose.yaml -f labs/ch12/compose.yaml"
d() { docker compose $C exec -T "$@"; }
docker compose $C up -d ied1 brk pacs ct rogue >/dev/null 2>&1; sleep 2
goose_round() {  # $1 = 인증 옵션
  ( docker compose $C exec -T brk python3 /lab/labs/ch12/breaker.py --secs 10 $1 > /tmp/ch12-brk.log 2>&1 & ); sleep 1
  ( docker compose $C exec -T ied1 python3 /lab/labs/ch12/goose_pub.py --secs 8 $1 >/dev/null 2>&1 & ); sleep 3
  d rogue python3 /lab/labs/ch12/goose_spoof.py >/dev/null; sleep 8
}
goose_round ""
grep -q '트립=True → 차단기 열림' /tmp/ch12-brk.log && grep -q '차단기 열림$' /tmp/ch12-brk.log && ok "GOOSE 인증 없음: rogue의 트립 프레임으로 차단기가 열림" || ng "인증 없는 GOOSE 결과가 다름"
goose_round "--auth"
grep -q '인증 실패 5개, 차단기 닫힘' /tmp/ch12-brk.log && ok "GOOSE 인증 태그: 키 없는 트립 프레임 5개를 버리고 차단기 닫힘 유지" || ng "인증 GOOSE 결과가 다름"
pacs_round() {  # $1 = pacs 옵션
  ( docker compose $C exec -T pacs python3 /lab/labs/ch12/pacs.py --secs 12 $1 > /tmp/ch12-pacs.log 2>&1 & ); sleep 3
  d ct python3 /lab/labs/ch12/query.py --aet CT01 > /tmp/ch12-q1.log 2>&1
  d rogue python3 /lab/labs/ch12/query.py --aet ANYONE > /tmp/ch12-q2.log 2>&1
  d rogue python3 /lab/labs/ch12/query.py --aet CT01 > /tmp/ch12-q3.log 2>&1; sleep 10
}
pacs_round ""
grep -q '받은 검사 5건' /tmp/ch12-q2.log && ok "PACS 검사 없음: 같은 망의 누구나 환자 검사 목록 5건을 받음" || ng "검사 없는 PACS 결과가 다름"
pacs_round "--check"
grep -q '받은 검사 5건' /tmp/ch12-q1.log && grep -q '모르는 AE 이름' /tmp/ch12-pacs.log && grep -q 'AE 이름과 주소가 맞지 않음' /tmp/ch12-pacs.log && ok "PACS 검사 켬: CT01(10.81.0.30)만 응답, rogue는 AE 이름을 가장해도 거부" || ng "검사 켠 PACS 결과가 다름"
# --- 따라 하기 5·6단계: 학생이 빈칸을 채운 HMAC 검증과 탐지 감시기 ---
# 학생 파일(labs/ch12)을 쓴다. NETSEC_ANSWERS=1이고 교수자 자료가 있으면 모범 답안으로 돌린다.
V=labs/ch12; [ "${NETSEC_ANSWERS:-0}" = 1 ] && [ -f instructor/ch12/verify_tag.py ] && V=instructor/ch12
d brk python3 /lab/$V/verify_tag.py --selftest >/dev/null 2>&1 && ok "HMAC 검증: 정상 키는 통과, 틀린 키와 키 없는 위조는 거부" || ng "HMAC 검증 실패 ($V/verify_tag.py의 빈칸을 5단계대로 채운다)"
( docker compose $C exec -T brk python3 /lab/$V/goose_monitor.py --secs 10 > /tmp/ch12-mon.log 2>&1 & ); sleep 1
( docker compose $C exec -T ied1 python3 /lab/labs/ch12/goose_pub.py --secs 8 >/dev/null 2>&1 & ); sleep 3
d rogue python3 /lab/labs/ch12/goose_spoof.py >/dev/null; sleep 8
grep -q 'stNum 비정상 도약' /tmp/ch12-mon.log && ok "탐지 감시기: 위조 트립의 stNum 비정상 도약을 경보" || ng "감시기가 도약을 못 잡음 ($V/goose_monitor.py의 빈칸을 6단계대로 채운다)"

# --- 3부: BACnet/IP 우선순위 배열과 주소 허용 목록 ---
docker compose $C up -d bms ahu >/dev/null 2>&1; sleep 1
T=/lab/labs/ch12/bacnet_tool.py
ahu_round() {  # $1 = ahu 옵션, $2 = 실행 초
  d ahu pkill -f ahu.py >/dev/null 2>&1; sleep 1
  ( docker compose $C exec -T ahu python3 /lab/labs/ch12/ahu.py --secs ${2:-8} $1 > /tmp/ch12-ahu.log 2>&1 & ); sleep 2
}
ahu_round "" 10
d rogue python3 $T whois | grep -q '장치 1201' && ok "BACnet Who-Is: 같은 망의 rogue가 브로드캐스트로 공조기(장치 1201)를 찾음" || ng "Who-Is 응답 없음"
d bms python3 $T write 24 --prio 8 >/dev/null
d rogue python3 $T write 35 >/dev/null
d rogue python3 $T read | grep -q '24.0' && ok "우선순위 16번 쓰기(35°C)는 8번 칸(24°C)에 밀려 현재 값이 그대로" || ng "우선순위 16번 결과가 다름"
d rogue python3 $T write 35 --prio 1 >/dev/null; d bms python3 $T write 23 --prio 8 >/dev/null
d bms python3 $T read --prop priority-array | grep -q '1:35.0 .* 8:23.0' && d bms python3 $T read | grep -q '35.0' && ok "우선순위 1번 위조(35°C)가 운영자의 8번 쓰기(23°C)를 덮음" || ng "우선순위 1번 결과가 다름"
d bms python3 $T write null --prio 1 >/dev/null
d bms python3 $T read | grep -q '23.0' && ok "1번 칸을 NULL로 해제하자 8번 칸 값(23°C)으로 돌아옴" || ng "해제 결과가 다름"
sleep 4
ahu_round "--allow 10.82.0.10 --min-prio 8" 10
d rogue python3 $T write 35 --prio 8 | grep -q '거부' && d bms python3 $T write 35 --prio 1 | grep -q '거부' && d bms python3 $T write 24 --prio 8 | grep -q '수락' \
  && ok "허용 목록·우선순위 제한: rogue 쓰기와 1번 칸 쓰기는 거부, bms의 8번 쓰기만 수락" || ng "허용 목록 결과가 다름"
( docker compose $C exec -T ahu sh -c 'timeout 5 tcpdump -U -eni eth0 -w /captures/ch12/bacnet-spoof.pcap udp port 47808' >/dev/null 2>&1 & ); sleep 1
d rogue python3 $T write 35 --prio 8 --spoof 10.82.0.10 >/dev/null 2>&1; sleep 6
grep -q '쓰기 수락: 10.82.0.10 우선순위 8번에 35.0' /tmp/ch12-ahu.log && ok "주소 위조: rogue가 보낸 주소를 bms로 바꾸자 허용 목록을 통과" || ng "주소 위조 결과가 다름"
rm=$(d rogue sh -c 'cat /sys/class/net/$(ip -o -4 addr show | awk "/10.82.0.66/{print \$2}")/address')
src=$(d ahu tshark -r /captures/ch12/bacnet-spoof.pcap -Y 'ip.src==10.82.0.10 && bacapp.confirmed_service==15' -T fields -e eth.src 2>/dev/null | head -1)
bm=$(d bms cat /sys/class/net/eth0/address)
[ -n "$src" ] && [ "$src" != "$bm" ] && echo "$rm" | grep -q "$src" && ok "캡처: 보낸 주소는 bms인데 이더넷 출발지 MAC은 rogue($src)" || ng "MAC 대조 실패 ($src / bms $bm)"

summary
