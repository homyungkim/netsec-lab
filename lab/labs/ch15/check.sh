#!/usr/bin/env bash
# 실습 15 확인: 훈련 재생 → 증거 보전 → 트리아지 → 피벗 → 상관 분석 → 봉쇄와 효과 확인
cd "$(dirname "$0")/../.." && . checks/lib.sh
lab_base
# 이전 실습의 추가 규칙을 지운다. 센서는 라우터의 네트워크 네임스페이스에 붙어 있으므로
# 라우터를 먼저 다시 띄운 뒤 센서를 다시 띄워야 새 mon0을 본다.
docker compose restart router >/dev/null 2>&1; docker compose restart suricata zeek >/dev/null 2>&1; sleep 6
bash labs/ch15/drill.sh
sleep 40   # 비콘이 끝나고 Zeek가 연결 기록을 닫을 때까지 기다린다
out=$(x router sh /lab/labs/ch15/triage.sh)
echo "$out" | sed 's/^/    /' | head -20
kinds=$(echo "$out" | sed -n '/규칙별/,/출발지/p' | grep -cE '^ +[0-9]+ +[0-9]+')
[ "$kinds" -ge 3 ] && ok "트리아지: 서로 다른 규칙 경보 ${kinds}종" || ng "경보 종류 부족 ($kinds)"
echo "$out" | sed -n '/의심 도메인/,$p' | grep -q '10.20.30.10' && ok "의심 도메인을 물어본 내부 호스트 특정 (10.20.30.10)" || ng "감염 호스트 특정 실패"
x router sh /lab/labs/ch15/evidence.sh check >/dev/null
x router sh -c 'cd /captures/ch15/evidence && sha256sum -c --quiet MANIFEST.sha256' && ok "증거 사본 7개와 SHA-256 목록 일치" || ng "증거 사본 해시 불일치"
p=$(x router sh /lab/labs/ch15/pivot.sh 10.20.30.10)
echo "$p" | sed 's/^/    /' | sed -n '/나간 연결/,/TLS/p'
echo "$p" | grep '203.0.113.20:443' | grep -qE '간격 중앙값 [34]\.[0-9]s' && ok "피벗: 203.0.113.20:443 으로 4초 안팎 간격의 비콘 확인" || ng "비콘 간격을 찾지 못함"
c=$(bash labs/ch15/correlate.sh 2>/dev/null)
echo "$c" | head -3 | sed 's/^/    /'
echo "$c" | grep -qE '경보 ([0-9]+)건 가운데 .* ([1-9][0-9]*)건' && [ "$(echo "$c" | head -1 | grep -oE '[0-9]+' | sort -u | wc -l)" -eq 1 ] \
  && ok "상관 분석: 모든 Suricata 경보가 Community ID로 Zeek 연결에 이어짐" || ng "Community ID 연결 누락"
x pc sh /lab/labs/ch05/beacon.sh 1 0 >/dev/null 2>&1
x pc curl -s --noproxy '*' -m 4 -o /dev/null http://203.0.113.20/ && ok "봉쇄 전: PC -> C2 통신 가능" || ng "봉쇄 전인데 C2 통신 불가"
x router sh /lab/instructor/ch15/contain.sh >/dev/null
x pc curl -s --noproxy '*' -m 4 -o /dev/null http://203.0.113.20/ && ng "봉쇄 후에도 C2 통신 가능" || ok "봉쇄 후: PC -> C2 차단"
( x pc sh /lab/labs/ch05/beacon.sh 3 2 >/dev/null 2>&1 ); sleep 4
n=$(x router nft list chain inet lab forward | grep CONTAIN | grep -o 'packets [0-9]*' | awk '{s+=$2} END{print s+0}')
[ "$n" -gt 0 ] && ok "봉쇄 규칙이 실제로 패킷 ${n}개를 막음 (비콘 재시도 포함)" || ng "봉쇄 규칙 카운터 0"
x router tshark -r /captures/router/fw-drops.pcap -Y 'nflog.prefix contains "CONTAIN"' 2>/dev/null | grep -q . && ok "차단 기록이 captures/router/fw-drops.pcap 에 남음" || ng "fw-drops.pcap 에 차단 기록 없음"
summary
