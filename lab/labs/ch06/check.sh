#!/usr/bin/env bash
# 실습 6 확인 (초안). 1·2는 어디서나, 3~6은 Docker로 5G 코어를 띄운 뒤에 돈다.
# 2026-11-27: 1·2만 클라우드에서 확인. 3~6은 노트북 Docker Desktop 검증 전이다.
cd "$(dirname "$0")/../.."
P=0; F=0; ok(){ echo "[통과] $1"; P=$((P+1)); }; ng(){ echo "[실패] $1"; F=$((F+1)); }
ML="docker run --rm -v $PWD:/lab:ro --entrypoint python3 netsec-lab/labtools:2027.1"
python3 labs/ch06/suci.py --selftest >/dev/null 2>&1 || $ML /lab/labs/ch06/suci.py --selftest >/dev/null 2>&1 && ok "1 SUCI 계산이 TS 33.501 C.4.3 시험 값과 맞다" || ng "1 SUCI 시험 값"
python3 labs/ch06/aka.py --selftest >/dev/null 2>&1 || $ML /lab/labs/ch06/aka.py --selftest >/dev/null 2>&1 && ok "2 MILENAGE가 TS 35.208 시험 세트 1과 맞다" || ng "2 MILENAGE 시험 값"
C="docker compose -f compose.yaml -f labs/ch06/compose.yaml"
$C logs ue 2>/dev/null | grep -q "Initial Registration is successful" && ok "3 단말 등록 성공" || ng "3 단말 등록"
$C exec -T ue ip -4 addr show uesimtun0 2>/dev/null | grep -q "10.45." && ok "4 PDU 세션 터널(uesimtun0)에 10.45.x 주소" || ng "4 PDU 세션 터널"
$C exec -T ue ping -c 2 -W 2 -I uesimtun0 10.45.0.1 >/dev/null 2>&1 && ok "5 터널로 UPF(10.45.0.1)까지 ping" || ng "5 터널 ping"
[ -s captures/ch06/reg.pcap ] && $C exec -T gnb-net tshark -r /captures/ch06/reg.pcap -Y ngap 2>/dev/null | grep -q NGAP && ok "6 reg.pcap에 NGAP 메시지" || ng "6 reg.pcap의 NGAP"
echo "통과 $P / $((P+F))"; [ $F -eq 0 ]
