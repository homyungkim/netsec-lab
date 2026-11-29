#!/usr/bin/env bash
# 실습 7 (가): remote <-> vpn-gw WireGuard 터널. 사용법: wg-setup.sh up | down | show
#   터널 주소 10.99.0.1(vpn-gw) / 10.99.0.2(remote). remote는 내부망 10.20.30.0/24 전체를 터널로 보낸다.
#   vpn-gw는 터널에서 나온 패킷의 출발지를 자기 주소(198.51.100.20)로 바꿔 내부망에 넘긴다(masquerade).
. "$(dirname "$0")/lib.sh"
mkwg='ip link add wg0 type wireguard 2>/dev/null || wireguard-go wg0'
case "${1:-up}" in
up)
  GW_PUB=$(run vpn-gw "umask 077; wg genkey | tee /tmp/wg.key | wg pubkey")
  RM_PUB=$(run remote "umask 077; wg genkey | tee /tmp/wg.key | wg pubkey")
  run vpn-gw "$mkwg; wg set wg0 listen-port 51820 private-key /tmp/wg.key peer $RM_PUB allowed-ips 10.99.0.2/32
    ip addr replace 10.99.0.1/24 dev wg0; ip link set wg0 up
    nft add table ip vpn; nft 'add chain ip vpn post { type nat hook postrouting priority srcnat; }'
    nft flush chain ip vpn post; nft add rule ip vpn post ip saddr 10.99.0.0/24 oifname eth0 masquerade"
  run remote "$mkwg; wg set wg0 private-key /tmp/wg.key peer $GW_PUB endpoint 198.51.100.20:51820 allowed-ips 10.99.0.0/24,10.20.30.0/24 persistent-keepalive 15
    ip addr replace 10.99.0.2/24 dev wg0; ip link set wg0 up; ip route replace 10.20.30.0/24 dev wg0"
  run remote "ping -c 2 -W 2 10.99.0.1 >/dev/null" && echo "[wg] 터널 연결됨: remote 10.99.0.2 -> vpn-gw 10.99.0.1" || { echo "[wg] 터널 연결 실패"; exit 1; } ;;
down)
  for n in remote vpn-gw; do run $n "ip link del wg0 2>/dev/null; pkill -f '^wireguard-go wg0' 2>/dev/null; true"; done
  run vpn-gw "nft delete table ip vpn 2>/dev/null; true"; echo "[wg] 터널 내림" ;;
show) run remote "wg show wg0" ;;
esac
