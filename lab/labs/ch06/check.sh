#!/usr/bin/env bash
# 실습 6 확인. 1·2는 계산 시험이라 어디서나 돈다. 3~6은 5G 코어·기지국·단말을 띄운 뒤에 본다.
# 구성이 안 올라와 있거나 reg.pcap이 없으면 스스로 올리고 등록 과정을 캡처한다(따라 하기 1·2단계와 같다).
# 2026-11-29 netsec-lab WSL 배포판에서 6/6 확인.
export MSYS_NO_PATHCONV=1   # Git Bash가 /captures/... 를 Windows 경로로 바꾸지 않게 한다
cd "$(dirname "$0")/../.."
P=0; F=0; ok(){ echo "[통과] $1"; P=$((P+1)); }; ng(){ echo "[실패] $1"; F=$((F+1)); }

# 1·2: 노트북 파이썬 → 공통 이미지(labtools) → 공통 이미지에 cryptography를 pip로 설치해서, 차례로 시도한다.
py() {
  python3 -c "import cryptography" >/dev/null 2>&1 && { python3 "$@"; return; }
  local ML="docker run --rm -v $PWD:/lab:ro --entrypoint sh netsec-lab/labtools:2027.1 -c"
  local args="${*/#labs\//\/lab\/labs\/}"
  $ML "python3 -c 'import cryptography' 2>/dev/null || pip install -q --break-system-packages cryptography >/dev/null 2>&1; python3 $args"
}
py labs/ch06/suci.py --selftest 2>/dev/null | grep -q 일치 && ok "1 SUCI 계산이 TS 33.501 C.4.3 시험 값과 맞다" || ng "1 SUCI 시험 값"
py labs/ch06/aka.py --selftest >/dev/null 2>&1 && ok "2 MILENAGE가 TS 35.208 시험 세트 1과 맞다" || ng "2 MILENAGE 시험 값"

C="docker compose -f compose.yaml -f labs/ch06/compose.yaml"
running() { [ "$($C ps --format '{{.State}}' "$1" 2>/dev/null)" = running ]; }
ngready() { $C logs gnb 2>/dev/null | grep -q "NG Setup procedure is successful"; }
tunup() { $C logs ue 2>/dev/null | grep -q "TUN interface\[uesimtun0"; }
# 컨테이너가 running이어도 기지국이 코어와 NG Setup을 마치지 않았으면 기다린다(설치 직후 첫 실행은 코어가 늦게 뜬다).
if ! running open5gs || ! running gnb || ! ngready; then
  echo "(코어와 기지국을 올린다. 30초~2분 걸린다)"
  $C up -d mongo open5gs gnb-net gnb >/dev/null 2>&1
  for i in $(seq 1 60); do ngready && break; sleep 2; done
fi
if [ ! -s captures/ch06/reg.pcap ] || ! running ue || ! tunup; then
  echo "(등록 과정을 캡처하며 단말을 다시 올린다)"
  mkdir -p captures/ch06
  $C exec -T gnb-net pkill tcpdump >/dev/null 2>&1
  $C exec -d gnb-net tcpdump -i eth0 -w /captures/ch06/reg.pcap sctp or udp port 2152
  sleep 2; $C up -d --force-recreate ue >/dev/null 2>&1
  for i in $(seq 1 20); do tunup && break; sleep 1; done
  if ! tunup; then
    echo "(단말 등록이 아직 안 돼 한 번 더 올린다)"
    $C up -d --force-recreate ue >/dev/null 2>&1
    for i in $(seq 1 30); do tunup && break; sleep 1; done
  fi
  $C exec -T ue ping -c 2 -W 2 -I uesimtun0 10.45.0.1 >/dev/null 2>&1   # GTP-U 패킷도 캡처에 남긴다
  sleep 1; $C exec -T gnb-net pkill tcpdump >/dev/null 2>&1; sleep 1
fi
$C logs ue 2>/dev/null | grep -q "Initial Registration is successful" && ok "3 단말 등록 성공" || ng "3 단말 등록"
$C exec -T ue ip -4 addr show uesimtun0 2>/dev/null | grep -q "10.45." && ok "4 PDU 세션 터널(uesimtun0)에 10.45.x 주소" || ng "4 PDU 세션 터널"
$C exec -T ue ping -c 2 -W 2 -I uesimtun0 10.45.0.1 >/dev/null 2>&1 && ok "5 터널로 UPF(10.45.0.1)까지 ping" || ng "5 터널 ping"
[ -s captures/ch06/reg.pcap ] && $C exec -T gnb-net tshark -r /captures/ch06/reg.pcap -Y ngap 2>/dev/null | grep -q NGAP && ok "6 reg.pcap에 NGAP 메시지" || ng "6 reg.pcap의 NGAP"
echo "통과 $P / $((P+F))"; [ $F -eq 0 ]
