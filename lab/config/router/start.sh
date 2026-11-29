#!/bin/sh
# 경계 라우터 시작 스크립트
#  1) 방화벽 정책을 올린다.
#  2) 세 인터페이스로 들어오는 패킷을 mon0 하나로 복사한다(트래픽 미러링).
#     관측 센서(Suricata·Zeek)는 라우터와 네트워크 네임스페이스를 공유하며 mon0만 본다.
#     들어오는 쪽(ingress)만 복사하므로 라우터를 지나는 패킷은 센서에 한 번씩만 찍힌다.
set -e

for ifc in ext0 dmz0 int0; do
    ip link show "$ifc" >/dev/null 2>&1 || { echo "[router] $ifc 인터페이스가 없습니다. Docker Engine 28.1 이상인지 확인하세요." >&2; exit 1; }
done
# 장별 구성이 망을 더 붙이면(예: 11장 ot0) 그 인터페이스도 함께 미러링한다.
IFACES=$(ls /sys/class/net | grep -Ev '^(lo|mon0|mon0-sink)$')

# Docker가 넣어 둔 기본 경로를 지운다. 라우터는 실습실 세 망만 알면 된다.
ip route del default 2>/dev/null || true

nft -f /lab/config/router/nftables.conf
# 장별 추가 규칙 (예: 11장 OT 컨듀잇). 기본 정책 위에 insert 규칙으로 얹는다.
if [ -n "${LAB_NFT_EXTRA:-}" ]; then nft -f "$LAB_NFT_EXTRA"; echo "[router] 추가 규칙: $LAB_NFT_EXTRA"; fi
echo "[router] nftables 정책 적용 완료"

# mon0은 가상 이더넷 쌍의 한쪽 끝이다. dummy 장치가 없는 커널에서도 동작하게 veth를 쓴다.
ip link show mon0 >/dev/null 2>&1 || ip link add mon0 type veth peer name mon0-sink
ip link set mon0 up
ip link set mon0-sink up
for ifc in $IFACES; do
    tc qdisc replace dev "$ifc" ingress
    tc filter replace dev "$ifc" parent ffff: protocol all prio 1 u32 match u32 0 0 \
        action mirred egress mirror dev mon0
done
echo "[router] $(echo $IFACES) -> mon0 미러링 설정 완료"

# 방화벽이 막은 패킷은 nflog 그룹 1로 넘어온다. 이를 PCAP으로 저장해
# 호스트의 captures/router 폴더에서 Wireshark로 바로 열어 볼 수 있게 한다.
mkdir -p /captures/router
tcpdump -i nflog:1 -U -w /captures/router/fw-drops.pcap >/dev/null 2>&1 &

echo "[router] 준비 완료"
exec sleep infinity
