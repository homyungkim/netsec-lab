#!/bin/sh
# 실습 15: 증거 보전. 분석을 시작하기 전에 원본 로그와 PCAP을 복사하고 SHA-256 목록과 수집 기록을 남긴다.
# 라우터 컨테이너 안에서:  sh /lab/labs/ch15/evidence.sh 수집자이름
who=${1:-student}
d=/captures/ch15/evidence
mkdir -p "$d"
for f in /captures/suricata/eve.json /captures/zeek/conn.log /captures/zeek/dns.log \
         /captures/zeek/ssl.log /captures/zeek/http.log \
         /captures/ch09/intrusion.pcap /captures/ch09/pc-eth0.pcap; do
  [ -f "$f" ] && cp -p "$f" "$d/"
done
cd "$d" && sha256sum eve.json *.log *.pcap > MANIFEST.sha256
{
  echo "수집자: $who"
  echo "수집 시각(UTC): $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "수집 위치: router 컨테이너 /captures (원본은 그대로 둔다)"
  echo "방법: cp -p 로 복사한 뒤 sha256sum. 분석은 이 폴더의 사본으로만 한다."
} > CUSTODY.txt
cat CUSTODY.txt; echo; cat MANIFEST.sha256
