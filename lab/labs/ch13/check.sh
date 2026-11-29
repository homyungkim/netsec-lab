#!/usr/bin/env bash
# 실습 13 확인: ADS-B 해독·위조(파일), MAVLink v2 서명 전후 비교
cd "$(dirname "$0")/../.." && . checks/lib.sh
lab_base
C="-f compose.yaml -f labs/ch13/compose.yaml"
d() { docker compose $C exec -T "$@"; }
docker compose $C up -d gcs drone rogue >/dev/null 2>&1; sleep 2
out=$(d gcs python3 /lab/labs/ch13/adsb_decode.py /lab/labs/ch13/adsb-sample.txt)
echo "$out" | grep -q 'KLM1023' && echo "$out" | grep -q '위도 52.2572[0-9] 경도 3.9193[0-9]' && ok "ADS-B 편명·위치 해독 (KLM1023, 52.2572N 3.9194E)" || ng "ADS-B 해독 실패"
d gcs python3 /lab/labs/ch13/adsb_forge.py >/dev/null
out=$(d gcs python3 /lab/labs/ch13/adsb_decode.py /captures/ch13/adsb-forged.txt)
echo "$out" | grep -q 'CRC 불일치' && echo "$out" | grep -q 'GHOST01' && ok "비트 변조는 CRC로 걸러지지만, CRC를 다시 계산한 위조 편명(GHOST01)은 통과" || ng "ADS-B 위조 실습 실패"

run_drone() { d drone pkill -f drone.py >/dev/null 2>&1; ( docker compose $C exec -T drone python3 /lab/labs/ch13/drone.py $1 > /tmp/ch13-drone.log 2>&1 & ); sleep 3; }
run_drone ""
d rogue python3 /lab/labs/ch13/send_arm.py --as rogue | grep -q 수락됨 && ok "서명 없음: 공격자의 시동 명령이 수락됨" || ng "서명 없음 상태에서 공격 명령 실패"
run_drone "--signed"
d rogue python3 /lab/labs/ch13/send_arm.py --as rogue | grep -q '응답 없음' && ok "서명 필수: 서명 없는 공격자 명령은 버려짐" || ng "서명 필수인데 공격 명령이 수락됨"
d gcs python3 /lab/labs/ch13/send_arm.py --as gcs --signed | grep -q 수락됨 && ok "서명 필수: 정상 지상국의 서명된 명령은 수락됨" || ng "정상 지상국 명령 실패"
sleep 1
d rogue python3 /lab/labs/ch13/send_arm.py --as rogue --replay /captures/ch13/gcs-arm.bin >/dev/null; sleep 2
n=$(grep -c '시동 명령 수락' /tmp/ch13-drone.log)
[ "$n" -eq 1 ] && ok "캡처한 서명 패킷을 재전송해도 거부됨 (타임스탬프 재전송 방어)" || ng "재전송 공격 결과 확인 필요 (수락 ${n}회)"
d drone pkill -f drone.py >/dev/null 2>&1
# --- 3부: 위치 검증 (움직임 검사와 다변측량) ---
rt=$(d gcs python3 -c "
import sys; sys.path.insert(0,'/lab/labs/ch13'); import adsblib as L, pyModeS as p
d=p.decode(L.position('7C0A01',35.0,128.7,12000,0),reference=(35.18,128.94)); v=p.decode(L.velocity('7C0A01',280,45))
print(round(d['latitude'],4), round(d['longitude'],4), d['altitude'], v['groundspeed'], round(v['track']))")
[ "$rt" = "35.0 128.7 12000 280 45" ] && ok "인코더 왕복: 만든 위치·속도 메시지를 pyModeS가 같은 값으로 해독 ($rt)" || ng "인코더 왕복 결과가 다름 ($rt)"
out=$(d gcs python3 /lab/labs/ch13/adsb_check.py /lab/labs/ch13/adsb-mlat.txt --no-mlat)
echo "$out" | grep -q '7C0A02 움직임 경보' && echo "$out" | grep -q '7C0AFF 정상' && ok "움직임 검사: 40해리 순간 이동(7C0A02)은 잡지만, 일관되게 움직이는 유령(7C0AFF)은 통과" || ng "움직임 검사 결과가 다름"
out=$(d gcs python3 /lab/labs/ch13/adsb_check.py /lab/labs/ch13/adsb-mlat.txt)
echo "$out" | grep -q '7C0A01 정상' && echo "$out" | grep -q '7C0AFF MLAT 30건' && echo "$out" | grep -q '7C0A02 움직임 1건/MLAT 10건' && ok "다변측량 검사: 유령 30건·변조 10건을 모두 잡고 정상 항공기(7C0A01)는 경보 없음" || ng "다변측량 결과가 다름"

summary
