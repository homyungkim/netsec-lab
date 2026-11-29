#!/bin/sh
# 실습 1: 라우터 미러 포트(mon0)에서 20초 동안 패킷을 잡아 captures/ch01/first.pcap 으로 저장한다.
# 라우터 컨테이너 안에서 실행:  docker compose exec router sh /lab/labs/ch01/capture.sh
mkdir -p /captures/ch01
echo "[ch01] 20초 동안 mon0을 캡처합니다. 다른 터미널에서 웹·DNS 요청을 보내 보세요."
timeout 20 tcpdump -U -ni mon0 -w /captures/ch01/first.pcap 2>/dev/null
echo "[ch01] 저장 완료: captures/ch01/first.pcap  (노트북의 Wireshark로 여세요)"
tshark -r /captures/ch01/first.pcap -q -z io,phs 2>/dev/null | head -30
