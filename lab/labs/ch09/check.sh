#!/usr/bin/env bash
# 실습 9 확인: 시나리오 재생 → Zeek 분석 → 다섯 단계가 로그에 모두 나타나는지
cd "$(dirname "$0")/../.." && . checks/lib.sh
lab_base
bash labs/ch09/intrusion.sh
rm -rf captures/ch09/zeek captures/ch09/zeek-pc; mkdir -p captures/ch09/zeek captures/ch09/zeek-pc
Z() { docker run --rm -v "$PWD/captures:/captures" -v "$PWD/labs/ch09:/lab-ch09:ro" --entrypoint sh zeek/zeek:8.0 -c "$1"; }
Z 'cd /captures/ch09/zeek && zeek -C -r ../intrusion.pcap local >/dev/null 2>&1; sh /lab-ch09/timeline.sh' > /tmp/ch09-mon.txt
Z 'cd /captures/ch09/zeek-pc && zeek -C -r ../pc-eth0.pcap local >/dev/null 2>&1; sh /lab-ch09/timeline.sh' > /tmp/ch09-pc.txt
sed 's/^/    /' /tmp/ch09-mon.txt | head -30
grep -q 'scan  203.0.113.10 -> 198.51.100' /tmp/ch09-mon.txt && ok "1단계 스캔이 미러 캡처에 보임" || ng "1단계 없음"
grep -q 'GET update-check.evil.test/update.sh' /tmp/ch09-mon.txt && ok "2단계 악성 파일 내려받기" || ng "2단계 없음"
[ "$(grep -c 'TXT' /tmp/ch09-mon.txt)" -ge 6 ] && ok "3단계 DNS TXT 비콘" || ng "3단계 없음"
grep -q 'ssh   10.20.30.10 -> 10.20.30.20' /tmp/ch09-mon.txt && ng "4단계가 미러에 보임(사각지대 설계와 다름)" || ok "4단계 SSH는 미러에 안 보임(관측 사각지대)"
grep -q 'ssh   10.20.30.10 -> 10.20.30.20' /tmp/ch09-pc.txt && ok "4단계 SSH는 PC 쪽 캡처에서 확인" || ng "PC 캡처에 SSH 없음"
grep -q 'POST 203.0.113.20/upload' /tmp/ch09-mon.txt && ok "5단계 반출 POST" || ng "5단계 없음"
summary
