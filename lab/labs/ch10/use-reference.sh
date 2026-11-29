#!/usr/bin/env bash
# 실습 10: 원고를 쓸 때 측정한 기준 캡처(labs/ch10/reference)를 captures/ch10-ref에 푼다.
# 분석 스크립트가 데이터 폴더에 result_*.txt를 쓰므로, 읽기 전용으로 마운트되는 실습 폴더가 아닌 captures 아래에 둔다.
#   bash labs/ch10/use-reference.sh
#   $ML /lab/labs/ch10/anomaly.py /captures/ch10-ref C D --model knn
cd "$(dirname "$0")/../.."
src=labs/ch10/reference; dst=captures/ch10-ref
rm -rf "$dst"; mkdir -p "$dst"
for p in A B C D; do
  cp "$src/$p.pcap" "$dst/"
  mkdir -p "$dst/$p"; cp "$src/$p/conn.log" "$dst/$p/"
done
echo "기준 캡처를 captures/ch10-ref에 풀었습니다"
