#!/usr/bin/env bash
# 실습 14 확인: CAN 끼워 넣기 탐지와 SecOC 흉내, 브리지 LAN의 AIS 위조와 ECDIS 검사
cd "$(dirname "$0")/../.." && . checks/lib.sh
lab_base
C="-f compose.yaml -f labs/ch14/compose.yaml"
d() { docker compose $C exec -T "$@"; }
docker compose $C up -d ais ecdis rogue >/dev/null 2>&1; sleep 2
d ecdis python3 /lab/labs/ch14/can_gen.py >/dev/null && d ecdis python3 /lab/labs/ch14/can_gen.py --inject >/dev/null
out=$(d ecdis python3 /lab/labs/ch14/can_detect.py /captures/ch14/can-normal.log /captures/ch14/can-attack.log)
echo "$out" | grep -q '경보 창 20개, 처음 5.0초 마지막 6.9초' && ok "CAN: 속도 프레임 끼워 넣기를 간격으로 탐지 (5.0~6.9초, 창 20개)" || ng "CAN 탐지 결과가 다름"
out=$(d ecdis python3 /lab/labs/ch14/secoc.py)
echo "$out" | grep -q '임의 MAC: 거부' && echo "$out" | grep -q '재전송: 거부' && ok "SecOC 흉내: 키 없는 위조와 재전송을 거부" || ng "SecOC 흉내 실패"
ais_round() {  # $1 = ecdis 옵션
  ( docker compose $C exec -T ecdis python3 /lab/labs/ch14/ecdis.py --secs 14 $1 > /tmp/ch14-ecdis.log 2>&1 & ); sleep 1
  ( docker compose $C exec -T ais python3 /lab/labs/ch14/ais_feed.py --secs 10 >/dev/null 2>&1 & ); sleep 3
  d rogue python3 /lab/labs/ch14/ais_spoof.py >/dev/null; sleep 12
}
ais_round ""
grep -q '440999066' /tmp/ch14-ecdis.log && grep -q '화면의 선박 4척, 경보 0건' /tmp/ch14-ecdis.log && ok "검사 없음: 유령선이 화면에 뜨고 경보 없음" || ng "검사 없는 ECDIS 결과가 다름"
ais_round "--check"
grep -q '허용되지 않은 송신 장비 10.70.0.66' /tmp/ch14-ecdis.log && grep -q '화면의 선박 3척' /tmp/ch14-ecdis.log && ok "검사 켬: rogue(10.70.0.66)의 문장을 모두 걸러 냄" || ng "검사 켠 ECDIS 결과가 다름"
# --- 3부: AIS 페이로드 비트 풀기와 CAN 버스 오프 계산 ---
L=$(d ais python3 -c "from pyais.encode import encode_dict; print(encode_dict({'type':1,'mmsi':440123001,'lat':35.05,'lon':129.1,'speed':12.0,'course':45.0,'status':0},radio_channel='A',talker_id='AIVDM')[0])")
out=$(d ais python3 /lab/labs/ch14/ais_bits.py "$L")
echo "$out" | grep -q 'MMSI       440123001' && echo "$out" | grep -q '모두 같음' && echo "$out" | grep -q '체크섬 1B (계산 1B)' && ok "AIS 비트 풀기: 손으로 푼 MMSI·위치·속력·침로가 pyais와 같음" || ng "AIS 비트 풀기 결과가 다름"
out=$(d ais python3 /lab/labs/ch14/can_busoff.py)
echo "$out" | grep -q '재전송 16번 만에 피해자 TEC 128' && echo "$out" | grep -q 'TEC 127, error-active로 복귀 / 피해자 TEC 135' && echo "$out" | grep -q '주기 18번 만에 TEC 262' && ok "버스 오프 계산: 1단계 16번, 2단계 18주기 만에 피해자 bus-off" || ng "버스 오프 계산 결과가 다름"

summary
