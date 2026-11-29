#!/usr/bin/env bash
# 실습 1 확인: 기본 실습실 점검 + 캡처 파일에 HTTP·DNS가 들어 있는지
cd "$(dirname "$0")/../.." && . checks/lib.sh
lab_base

bash checks/base.sh >/tmp/ch01-base.txt 2>&1 && ok "기본 실습실 점검(checks/base.sh) 전 항목 통과" || ng "기본 실습실 점검 실패: 결과는 /tmp/ch01-base.txt"
( x router sh /lab/labs/ch01/capture.sh >/dev/null 2>&1 & )
sleep 3
x attacker curl -s --noproxy '*' -o /dev/null http://198.51.100.10/
x attacker dig +short @198.51.100.11 www.hanbit.test >/dev/null
sleep 19
x router tshark -r /captures/ch01/first.pcap -Y http.request 2>/dev/null | grep -q GET && ok "캡처에 HTTP 요청이 있음" || ng "캡처에 HTTP 요청 없음"
x router tshark -r /captures/ch01/first.pcap -Y 'dns.qry.name == "www.hanbit.test"' 2>/dev/null | grep -q hanbit && ok "캡처에 DNS 질의가 있음" || ng "캡처에 DNS 질의 없음"
summary
