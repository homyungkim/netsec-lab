#!/usr/bin/env bash
# 실습 7 확인: VPN과 ZTNA를 차례로 올리며 6항목을 본다(약 2분). 끝나면 ZTNA만 켜진 상태로 남는다.
. "$(dirname "$0")/lib.sh"
P=0; F=0; ok(){ echo "[통과] $1"; P=$((P+1)); }; ng(){ echo "[실패] $1"; F=$((F+1)); }
D=labs/ch07
hosts(){ run remote "nmap -sn -n -T4 -PS22,80,443,8080 10.20.30.0/24 -oG - | grep -c 'Up\$'"; }
cnt(){ run router "nft list ruleset" | grep 'vpn-to-int' | grep -o 'packets [0-9]*' | awk '{print $2+0}'; }
fetch(){ run remote "curl -s --max-time 5 http://127.0.0.1:18080/budget-2027.txt" | grep -q .; }

bash $D/ziti-setup.sh down >/dev/null 2>&1; bash $D/wg-setup.sh up >/dev/null 2>&1
run remote "wg show wg0 latest-handshakes" | awk '$2>0{f=1} END{exit !f}' && ok "1 VPN: remote와 vpn-gw의 WireGuard 핸드셰이크" || ng "1 VPN 핸드셰이크"
n=$(hosts); [ "${n:-0}" -ge 3 ] && ok "2 VPN: remote가 내부망 호스트 ${n}개를 찾는다" || ng "2 VPN 내부망 탐색(${n:-0}개)"
bash $D/wg-setup.sh down >/dev/null 2>&1
n=$(hosts); [ "${n:-0}" -eq 0 ] && ok "3 VPN을 내리면 remote에서 내부망 호스트가 하나도 안 보인다" || ng "3 VPN 없이 보이는 호스트 ${n}개"
c0=$(cnt); bash $D/ziti-setup.sh up >/dev/null 2>&1
fetch && ok "4 ZTNA: remote가 files 서비스로 budget-2027.txt를 받는다" || ng "4 ZTNA 파일 받기"
c1=$(cnt); run ziti-host "ss -tnH state established dst 198.51.100.30" | grep -q ':3022' && [ "${c0:-0}" = "${c1:-0}" ] \
  && ok "5 ZTNA: 내부 터널러가 바깥(3022)으로만 연결, DMZ->내부 새 연결 0건" || ng "5 ZTNA 연결 방향(카운터 ${c0}->${c1})"
bash $D/ziti-setup.sh revoke >/dev/null 2>&1; sleep 5
if ! fetch; then bash $D/ziti-setup.sh grant >/dev/null 2>&1; fetch && ok "6 ZTNA: 속성을 빼면 거부, 되돌리면 다시 허용" || ng "6 권한 복원 후 접근"; else bash $D/ziti-setup.sh grant >/dev/null 2>&1; ng "6 권한을 빼도 접근됨"; fi
echo "통과 $P / $((P+F))"; [ $F -eq 0 ]
