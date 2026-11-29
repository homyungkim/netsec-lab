#!/usr/bin/env bash
# 실습 11-1 확인 (Modbus): 컨듀잇 차단, HMI 경유 위조 성공, Suricata Modbus 규칙 탐지
cd "$(dirname "$0")/../.." && . checks/lib.sh
C="-f compose.yaml -f labs/ch11/compose.yaml"
d() { docker compose $C exec -T "$@"; }
docker compose $C up -d >/dev/null 2>&1; sleep 8
docker compose $C logs hmi 2>/dev/null | grep -q '온도' && ok "HMI가 PLC 값을 읽음 (컨듀잇 허용)" || ng "HMI 폴링 실패"
( d router sh -c 'mkdir -p /captures/ch11; timeout 25 tcpdump -U -ni mon0 -w /captures/ch11/modbus.pcap tcp port 502' >/dev/null 2>&1 & )
sleep 2
d pc sh -c 'PATH=/usr/bin:$PATH; timeout 8 python3 -c "import socket;s=socket.create_connection((\"10.40.0.10\",502),timeout=4)"' >/dev/null 2>&1 \
  && ng "내부 PC가 PLC에 직접 닿음" || ok "내부 PC -> PLC 차단 (컨듀잇 밖)"
d hmi python3 /lab/labs/ch11/forge_write.py 950 | grep -q 95.0 && ok "HMI에서 보낸 위조 쓰기 명령이 PLC에 들어감" || ng "위조 쓰기 실패"
sleep 3
docker compose $C logs plc 2>/dev/null | grep -q '안전 한계 초과' && ok "PLC가 위험 설정값으로 동작 (경고 출력)" || ng "PLC 경고 없음"
d hmi python3 /lab/labs/ch11/forge_write.py 600 >/dev/null
sleep 22
rm -rf captures/ch11/suri; mkdir -p captures/ch11/suri
# 학생 규칙(captures/ch11/my.rules, 9단계)을 쓴다. 없고 교수자 자료가 있으면 모범 답안을 쓴다.
R=captures/ch11/my.rules; { [ "${NETSEC_ANSWERS:-0}" = 1 ] || [ ! -f "$R" ]; } && [ -f instructor/ch11/modbus.rules ] && R=instructor/ch11/modbus.rules
if [ -f "$R" ]; then echo "    규칙 파일: $R"; else echo "    captures/ch11/my.rules가 없습니다. 따라 하기 9단계에서 규칙을 쓴 뒤 다시 실행하세요."; R=captures/empty.rules; : > "$R"; fi
docker run --rm -v "$PWD/captures:/captures" -v "$PWD/$(dirname "$R"):/rules:ro" --entrypoint suricata jasonish/suricata:8.0 \
  -r /captures/ch11/modbus.pcap -k none -S "/rules/$(basename "$R")" -l /captures/ch11/suri \
  --set app-layer.protocols.modbus.enabled=yes --set stream.midstream=true >/dev/null 2>&1
c=$(grep -c '"signature_id":1011001' captures/ch11/suri/eve.json 2>/dev/null)
[ "${c:-0}" -ge 1 ] && ok "Suricata Modbus 규칙이 위조 쓰기(FC6)를 탐지 (${c}건)" || ng "Modbus 쓰기 탐지 실패"
r=$(d router tshark -r /captures/ch11/modbus.pcap -Y 'mbtcp && modbus.func_code == 3 && tcp.dstport == 502' 2>/dev/null | wc -l)
w=$(d router tshark -r /captures/ch11/modbus.pcap -Y 'modbus.func_code == 6 && tcp.dstport == 502' 2>/dev/null | wc -l)
[ "${r:-0}" -ge 10 ] && [ "${w:-0}" -ge 1 ] && ok "tshark: 평상시 읽기(FC3) ${r}건 사이에 쓰기(FC6) ${w}건이 끼어 있음" || ng "tshark Modbus 분석 실패 (읽기 $r, 쓰기 $w)"
# --- 3부: 정찰(FC 43)과 허용 목록 감시 ---
( d router sh -c 'timeout 14 tcpdump -U -ni mon0 -w /captures/ch11/recon.pcap tcp port 502' >/dev/null 2>&1 & ); sleep 2
out=$(d hmi python3 /lab/labs/ch11/modbus_recon.py)
echo "$out" | grep -q '모델: TC-100' && echo "$out" | grep -q '값이 있는 칸: \[0, 1\]' && ok "정찰: 인증 없이 장치 식별(제조사·모델·펌웨어)과 쓰는 레지스터(0, 1)를 알아냄" || ng "정찰 결과가 다름"
d hmi python3 /lab/labs/ch11/forge_write.py 950 >/dev/null; sleep 13
out=$(d hmi python3 /lab/labs/ch11/modbus_watch.py /captures/ch11/recon.pcap)
echo "$out" | grep -q '기능 코드 43' && echo "$out" | grep -q '기능 코드 6(레지스터 하나 쓰기) 레지스터 1 1건' && echo "$out" | grep -q '레지스터 0~9 1건' && ok "허용 목록 감시: 같은 HMI 주소에서 온 정찰·범위 밖 읽기·쓰기를 모두 경보" || ng "허용 목록 감시 결과가 다름"
d hmi python3 /lab/labs/ch11/forge_write.py 600 >/dev/null

summary
