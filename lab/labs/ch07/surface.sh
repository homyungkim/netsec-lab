#!/usr/bin/env bash
# 실습 7: 지금 구성에서 공격 표면을 잰다. 사용법: surface.sh [이름표]
#   (1) remote가 내부망에서 찾는 호스트  (2) 외부(attacker)에서 보이는 게이트웨이 포트
#   (3) DMZ에서 내부망으로 들어온 새 연결 수(경계 라우터 카운터)
. "$(dirname "$0")/lib.sh"
echo "== ${1:-현재 구성} =="
H=$(run remote "nmap -sn -n -T4 -PS22,80,443,8080 10.20.30.0/24 -oG - | awk '/Up\$/{print \$2}'")
echo "remote가 찾은 내부 호스트: $(echo $H | wc -w)개 ${H:+($(echo $H))}"
echo "remote에서 연 파일 서버 포트: $(run remote "nmap -n -Pn -sT -p 22,8080 --open 10.20.30.20 -oG -" | grep -o "[0-9]*/open" | tr "\n" " ")"
echo "attacker에서 본 게이트웨이:"
run attacker "nmap -n -Pn -sU -p 51820 198.51.100.20 | grep 51820; nmap -n -Pn -sT -p 1280,3022 198.51.100.30 | grep -E '^(1280|3022)'"
V=$(run attacker "curl -sk --max-time 3 https://ziti.netsec.test:1280/version" | grep -o '"version":"[^"]*"' | head -1)
echo "인증 없이 받은 컨트롤러 응답: ${V:-없음}"
N=$(run router "nft list ruleset" | grep 'vpn-to-int' | grep -o 'packets [0-9]*' | awk '{print $2}')
echo "DMZ -> 내부망 새 연결(누적): ${N:-0}"
