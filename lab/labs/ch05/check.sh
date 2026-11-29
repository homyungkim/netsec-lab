#!/usr/bin/env bash
# 실습 5 확인: 모범 답안 규칙을 캡처 파일에 다시 돌려 세 경보가 모두 나오는지, Zeek로 비콘 간격을 찾는지
cd "$(dirname "$0")/../.." && . checks/lib.sh
lab_base
bash labs/ch05/traffic.sh
rm -rf captures/ch05/suri captures/ch05/zeek; mkdir -p captures/ch05/suri captures/ch05/zeek
docker run --rm -v "$PWD/captures:/captures" -v "$PWD/instructor/ch05:/rules:ro" --entrypoint suricata jasonish/suricata:8.0 \
  -r /captures/ch05/ch05.pcap -k none -S /rules/solution.rules -l /captures/ch05/suri \
  --set vars.address-groups.HOME_NET=[198.51.100.0/24,10.20.30.0/24] >/dev/null 2>&1
for sid in 1005001 1005002 1005003; do
  c=$(grep -c "\"signature_id\":$sid" captures/ch05/suri/eve.json 2>/dev/null)
  [ "${c:-0}" -gt 0 ] && ok "sid $sid 경보 ${c}건" || ng "sid $sid 경보 없음"
done
c=$(grep -c '"signature_id":1005002' captures/ch05/suri/eve.json)
[ "$c" -le 2 ] && ok "threshold 덕분에 SYN 플러드 경보가 ${c}건으로 요약됨" || ng "SYN 경보가 ${c}건으로 너무 많음"
docker run --rm -v "$PWD/captures:/captures" -v "$PWD/labs/ch05:/lab-ch05:ro" -w /captures/ch05/zeek --entrypoint sh zeek/zeek:8.0 -c \
  'zeek -C -r /captures/ch05/ch05.pcap local >/dev/null 2>&1; zeek-cut server_name < ssl.log | sort | uniq -c; sh /lab-ch05/beacon_interval.sh conn.log' > /tmp/ch05-zeek.txt
sed 's/^/    /' /tmp/ch05-zeek.txt
grep -q 'update-check.evil.test' /tmp/ch05-zeek.txt && ok "Zeek ssl.log에 SNI 기록" || ng "ssl.log SNI 없음"
grep -q '203.0.113.20:443.*평균 3' /tmp/ch05-zeek.txt && ok "conn.log 간격 분석으로 약 3초 주기 비콘 확인" || ng "비콘 주기 분석 실패"
summary
